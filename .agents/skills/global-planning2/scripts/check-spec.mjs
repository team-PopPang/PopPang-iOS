#!/usr/bin/env node
// tech-spec.md가 references/테크-스펙.md의 규칙을 지키는지 기계적으로 검사한다.
// 통과하면 종료 코드 0, 하나라도 어기면 1, 인자가 잘못되면 2다.
//
// 사용: node <skill-dir>/scripts/check-spec.mjs <폴더>/tech-spec.md [--base <기준 커밋> | --files <diff 결과 파일>]
//   --base: 테크 스펙이 있는 git 저장소에서 `git diff --name-status <기준>`과 추적하지 않는 파일을 직접 모은다.
//           테크 스펙 폴더와 지침 파일(AGENTS.md, CLAUDE.md, CLAUDE.local.md)은 뺀다.
//           근거로 적은 커밋 해시가 저장소에 있는지도 본다.
//   --files: `git diff --name-status` 형식의 파일을 직접 넘긴다.
//   둘 중 하나를 주면 그 경로가 `### 구현 기록`에 모두 있는지 본다.
//
// 보는 것
// - 머리: `# 제목`, 머리 목록의 `상태:` 줄
// - 한눈에 보기: 첫 `##` 절, `### ①~④` 카드 최소 4개, 카드마다 SVG와 ```text 블록,
//   카드 SVG의 viewBox가 0 0 520 330이고 색이 var(--ov-…)(흰색 제외)뿐임.
//   `### 그림: …`은 카드 번호에서 빼고 가로 그림 규칙으로 본다
// - 가로 그림(`wide-*.svg`): 같은 이름의 .json, 바로 뒤 ```text 블록, 그 뒤 부연 설명(문단이나 목록)
// - 코드로 보는 개념: 개념 표에서 "아래 코드"라고 적은 행과 `### 코드로 보는 개념`의 `#### <개념>`이 이름으로 하나씩 맞고,
//   `####`마다 코드 블록과 그 뒤 부연 설명(문단이나 목록)이 있음
// - 문장 끝: 문단 · 목록 항목이 해요체로 끝남(`~한다.` · `~합니다.` · `~함.` 없음). 표 · 코드 · 인용 · 따옴표 안은 보지 않는다
// - 필수 절이 순서대로 있음, 요약에 `### 확인 못 한 것`, 개념 정리에 표
// - 구현 설계에 `*-arch-plan.svg`와 같은 이름의 `.json`
// - 개발 체크리스트: `검증 명령:` 줄, 단계마다 `대상:` · `건드리지 않을 것:` · `완료 조건:`,
//   `[x]` 항목의 `확인:`에 종료 코드나 눈 확인, `검사 먼저` `[x]` 항목에 실패 기록
// - 요구사항 `R` 번호가 모두 체크리스트에 나옴, 본문의 `D-n` · `Qn`이 결정과 질문 표에 있음
// - 이전 커밋의 tech-spec.md에 있던 R · D · Q 번호가 지금도 있음(git으로 추적될 때)
// - `기존:` · `→ 바뀜` 같은 비교 문구가 `진행과 이력` · `근거` 밖에 없음
// - 구현을 시작했으면 `### 구현 기록`에 `*-arch.svg`와 `.json`
// - 문서가 가리키는 그림 파일이 모두 있음, tech-spec.html이 지금 md로 만든 결과와 같음

import { readFileSync, existsSync, writeFileSync, mkdtempSync, realpathSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import os from 'node:os';
import path from 'node:path';
import { parseBlocks, render, htmlPathFor, WIDE_PREFIX, CONCEPT_CODE_HEADING, CONCEPT_CODE_MARK, conceptName } from './build-html.mjs';

const args = process.argv.slice(2);
const opt = (name) => (args.includes(name) ? args[args.indexOf(name) + 1] : null);
const basePath = opt('--base');
let filesPath = opt('--files');
const mdPath = args.find((a, n) => !a.startsWith('--') && !['--files', '--base'].includes(args[n - 1]));
const usage = () => {
  console.error('사용: node <skill-dir>/scripts/check-spec.mjs <폴더>/tech-spec.md [--base <기준 커밋> | --files <diff 결과 파일>]');
  process.exit(2);
};
if (!mdPath || !existsSync(mdPath)) usage();
if (args.includes('--files') && (!filesPath || !existsSync(filesPath))) usage();
if (args.includes('--base') && !basePath) usage();

// macOS의 /var → /private/var처럼 링크가 낀 경로도 저장소 기준 상대 경로가 맞게 실제 경로를 쓴다
const dir = realpathSync(path.dirname(path.resolve(mdPath)));
const mdReal = path.join(dir, path.basename(mdPath));
const md = readFileSync(mdPath, 'utf8').replace(/\r\n/g, '\n');
const lines = md.split('\n');
const errors = [];
const fail = (msg) => errors.push(msg);
const git = (...a) => spawnSync('git', ['-C', dir, ...a], { encoding: 'utf8' });
const repoRoot = git('rev-parse', '--show-toplevel').stdout.trim() || null;

// ---------- 절 나누기 ----------

function splitSections(text) {
  const out = [];
  let fence = false;
  let cur = { heading: null, lines: [] };
  for (const line of text.split('\n')) {
    if (/^\s*(`{3,}|~{3,})/.test(line)) fence = !fence;
    if (!fence && /^##\s+/.test(line)) {
      out.push(cur);
      cur = { heading: line.replace(/^##\s+/, '').trim(), lines: [] };
      continue;
    }
    cur.lines.push(line);
  }
  out.push(cur);
  const head = out.shift();
  for (const s of out) {
    s.text = s.lines.join('\n');
    s.blocks = parseBlocks(s.lines);
  }
  return { head, sections: out };
}
const { head, sections } = splitSections(md);
const find = (prefix, list = sections) => list.find((s) => s.heading.startsWith(prefix));
const outsideFences = (text) => text.replace(/^\s*(`{3,}|~{3,})[\s\S]*?^\s*\1\s*$/gm, '');

// 절 안의 `###` 소절을 원문 줄로 나눈다
function subsections(section) {
  const out = [];
  let fence = false;
  let cur = null;
  for (const line of section?.lines ?? []) {
    if (/^\s*(`{3,}|~{3,})/.test(line)) fence = !fence;
    if (!fence && /^###\s+/.test(line)) {
      cur = { title: line.replace(/^###\s+/, '').trim(), lines: [] };
      out.push(cur);
      continue;
    }
    if (cur) cur.lines.push(line);
  }
  for (const s of out) {
    s.text = s.lines.join('\n');
    s.blocks = parseBlocks(s.lines);
  }
  return out;
}

// ---------- 머리 ----------

const headBlocks = parseBlocks(head.lines);
if (!headBlocks.some((b) => b.type === 'heading' && b.level === 1)) fail('머리: `# 제목`이 없어요.');
const metaList = headBlocks.find((b) => b.type === 'list');
if (!metaList || !metaList.items.some((it) => /^상태:\s*\S/.test(it.text))) fail('머리: 머리 목록에 `- 상태:` 줄이 없어요.');
const status = metaList?.items.find((it) => /^상태:/.test(it.text))?.text ?? '';

// ---------- 필수 절 순서 ----------

const REQUIRED = ['한눈에 보기', '요약', '개념 정리', '요구사항과 동작', '구현 설계', '결정과 질문', '개발 체크리스트', '진행과 이력'];
if (!sections[0]?.heading.startsWith('한눈에 보기')) fail('한눈에 보기: 머리 바로 다음 첫 `##` 절이어야 해요.');
let last = -1;
for (const name of REQUIRED) {
  const idx = sections.findIndex((s) => s.heading.startsWith(name));
  if (idx < 0) { fail(`절 없음: \`## ${name}\``); continue; }
  if (idx < last) fail(`절 순서: \`## ${name}\`이 앞 절보다 먼저 나와요. 순서는 ${REQUIRED.join(' → ')}예요.`);
  last = Math.max(last, idx);
}

// ---------- 그림 파일 ----------

const imageRefs = [];
let fence = false;
lines.forEach((line, n) => {
  if (/^\s*(`{3,}|~{3,})/.test(line)) fence = !fence;
  if (fence) return;
  for (const m of line.matchAll(/!\[[^\]]*\]\(([^)\s]+)/g)) imageRefs.push({ src: m[1], line: n + 1 });
});
for (const ref of imageRefs) {
  if (/^[a-z]+:/i.test(ref.src)) continue;
  if (!existsSync(path.resolve(dir, decodeURIComponent(ref.src)))) fail(`그림 파일 없음: ${ref.src} (${ref.line}줄)`);
}

// ---------- 한눈에 보기 ----------

const overview = find('한눈에 보기');
if (overview) {
  const cards = subsections(overview).filter((c) => !WIDE_PREFIX.test(c.title));
  if (cards.length < 4) fail(`한눈에 보기: 카드(\`###\`)가 ${cards.length}개예요. 4개 이상이어야 해요.`);
  cards.forEach((c, n) => {
    const mark = n < 20 ? String.fromCodePoint(0x2460 + n) : `${n + 1}.`;
    if (!c.title.startsWith(mark)) fail(`한눈에 보기: ${n + 1}번째 카드 제목이 \`${mark}\`로 시작하지 않아요: ${c.title}`);
    const img = c.blocks.find((b) => b.type === 'image' && /\.svg$/i.test(b.src));
    if (!img) fail(`한눈에 보기: 카드 "${c.title}"에 SVG 그림이 없어요.`);
    if (!c.blocks.some((b) => b.type === 'code' && b.lang === 'text')) fail(`한눈에 보기: 카드 "${c.title}"에 \`\`\`text 텍스트 그림이 없어요.`);
    const file = img && path.resolve(dir, decodeURIComponent(img.src));
    if (file && existsSync(file)) {
      const svg = readFileSync(file, 'utf8').replace(/<!--[\s\S]*?-->/g, '');
      if (!/viewBox="0 0 520 330"/.test(svg)) fail(`한눈에 보기: ${img.src}의 viewBox가 "0 0 520 330"이 아니에요.`);
      const bare = svg.replace(/var\([^)]*\)/g, '');
      const colors = [...bare.matchAll(/(?:fill|stroke|color)\s*[:=]\s*"?\s*(#[0-9a-f]{3,8}|rgba?\([^)]*\))/gi)]
        .map((m) => m[1].toLowerCase())
        .filter((c) => !['#fff', '#ffffff'].includes(c));
      if (colors.length) fail(`한눈에 보기: ${img.src}에 var(--ov-…) 밖의 색이 있어요(${[...new Set(colors)].join(', ')}). 테마를 따라가지 않아요.`);
    }
  });
}

// ---------- 가로 그림 ----------

// `wide-*.svg`는 그림 → ```text → 부연 설명 순서로 둔다. 설명이 없으면 그림만 보고 조건을 놓친다.
{
  let inFence = false;
  lines.forEach((line, n) => {
    if (/^\s*(`{3,}|~{3,})/.test(line)) inFence = !inFence;
    if (inFence) return;
    const m = line.match(/!\[[^\]]*\]\(([^)\s]*wide-[^)\s]*\.svg)\)/);
    if (!m) return;
    const where = `${m[1]} (${n + 1}줄)`;
    const json = path.resolve(dir, decodeURIComponent(m[1])).replace(/\.svg$/, '.json');
    if (!existsSync(json)) fail(`가로 그림: ${where}과 같은 이름의 .json이 없어요. wide-diagram.mjs 입력을 함께 둬요.`);
    let k = n + 1;
    while (k < lines.length && !lines[k].trim()) k++;
    if (!/^\s*```text\s*$/.test(lines[k] ?? '')) { fail(`가로 그림: ${where} 바로 뒤에 \`\`\`text 텍스트 그림이 없어요.`); return; }
    k++;
    while (k < lines.length && !/^\s*```\s*$/.test(lines[k])) k++;
    k++;
    while (k < lines.length && !lines[k].trim()) k++;
    const next = lines[k] ?? '';
    if (!next || /^\s*(#|!\[|\||```|<|>)/.test(next)) fail(`가로 그림: ${where}의 텍스트 그림 뒤에 부연 설명(문단이나 목록)이 없어요.`);
  });
}
const overviewSection = find('한눈에 보기');
for (const wide of subsections(overviewSection).filter((c) => WIDE_PREFIX.test(c.title))) {
  if (!wide.blocks.some((b) => b.type === 'image' && /wide-[^/]*\.svg$/i.test(b.src))) fail(`한눈에 보기: "${wide.title}"에 \`images/wide-*.svg\` 그림이 없어요.`);
}

// ---------- 문장 끝 ----------

// 팝팡체(해요체)로 쓴다. 표 칸 · 제목 · 코드 · 인용(>) · 따옴표 안 원문은 그대로 두므로 보지 않는다.
{
  const PLAIN = /(?:[가-힣]다[.!](?=\s|$)|[가-힣]다\s*$|[가-힣](?:함|됨)\.(?=\s|$))/;
  let inFence = false;
  lines.forEach((line, n) => {
    if (/^\s*(`{3,}|~{3,})/.test(line)) { inFence = !inFence; return; }
    if (inFence || !line.trim() || /^\s*(#|\||>|<|!\[)/.test(line)) return;
    const body = line
      .replace(/`[^`]*`/g, '')
      .replace(/"[^"]*"|“[^”]*”|「[^」]*」|'[^']*'|‘[^’]*’/g, '')
      .replace(/\[[^\]]*\]\([^)]*\)/g, '');
    const m = body.match(PLAIN);
    if (m) fail(`문장 끝: ${n + 1}줄이 해요체가 아니에요("${line.trim().slice(0, 40)}"). references/문장.md대로 고쳐요.`);
  });
}

// ---------- 요약 · 개념 정리 ----------

const summary = find('요약');
if (summary && !subsections(summary).some((s) => s.title.startsWith('확인 못 한 것'))) fail('요약: `### 확인 못 한 것`이 없어요. 없으면 그 아래에 "없음"이라고 써요.');
const concepts = find('개념 정리');
if (concepts && !concepts.blocks.some((b) => b.type === 'table' && b.rows.length)) fail('개념 정리: 개념 표(`| 개념 | 한 줄 뜻 | …`)가 없어요.');
if (concepts) {
  const codeSection = subsections(concepts).find((s) => conceptName(s.title) === CONCEPT_CODE_HEADING);
  const table = concepts.blocks.find((b) => b.type === 'table');
  const marked = (table?.rows ?? []).filter((row) => (row.at(-1) ?? '').includes(CONCEPT_CODE_MARK)).map((row) => conceptName(row[0] ?? ''));
  const items = [];
  for (const b of codeSection?.blocks ?? []) {
    if (b.type === 'heading' && b.level === 4) items.push({ name: conceptName(b.text), blocks: [] });
    else if (items.length) items[items.length - 1].blocks.push(b);
  }
  if (marked.length && !codeSection) fail(`개념 정리: 표에 "${CONCEPT_CODE_MARK}"라고 적은 개념이 있는데 \`### ${CONCEPT_CODE_HEADING}\`이 없어요.`);
  if (codeSection && !items.length) fail(`개념 정리: \`### ${CONCEPT_CODE_HEADING}\`에 \`#### <개념 이름>\`이 없어요.`);
  for (const name of marked) {
    if (codeSection && !items.some((it) => it.name === name)) fail(`개념 정리: 표의 "${name}" 행이 "${CONCEPT_CODE_MARK}"를 가리키는데 같은 이름의 \`#### ${name}\`이 없어요.`);
  }
  for (const it of items) {
    if (!marked.includes(it.name)) fail(`개념 정리: \`#### ${it.name}\`을 가리키는 표 행이 없어요. 표에서 그 개념의 "자세한 곳" 칸에 "${CONCEPT_CODE_MARK}"를 적어요.`);
    const lastCode = it.blocks.map((b) => b.type).lastIndexOf('code');
    if (lastCode < 0) { fail(`개념 정리: \`#### ${it.name}\`에 코드 상자가 없어요. 뜻만 있는 개념은 표에만 둬요.`); continue; }
    if (!it.blocks.slice(lastCode + 1).some((b) => b.type === 'para' || b.type === 'list')) fail(`개념 정리: \`#### ${it.name}\`의 코드 상자 뒤에 부연 설명(문단이나 목록)이 없어요.`);
  }
}

// ---------- 비교 문구 ----------

for (const s of sections) {
  if (/^(진행과 이력|근거)/.test(s.heading)) continue;
  const m = outsideFences(s.text).match(/(기존\s*:|→\s*바뀜)/);
  if (m) fail(`비교 문구: \`## ${s.heading.split(':')[0]}\`에 "${m[1]}"이 있어요. 본문은 지금 상태만 쓰고 바뀐 이력은 진행과 이력에 둬요.`);
}

// ---------- 코드 블록 언어 ----------

{
  let open = null;
  lines.forEach((line, n) => {
    const m = line.match(/^\s*(`{3,}|~{3,})\s*(\S*)/);
    if (!m) return;
    if (open) { if (m[1][0] === open[0] && m[1].length >= open.length && !m[2]) open = null; return; }
    open = m[1];
    if (!m[2]) fail(`코드 블록 언어: ${n + 1}줄의 코드 블록에 언어가 없어요. 코드는 \`\`\`swift처럼 언어를 적어 색을 넣고, 텍스트 그림은 \`\`\`text로 써요.`);
  });
}

// ---------- 구현 설계 ----------

const archPair = (blocks, suffix, where) => {
  const img = blocks.find((b) => b.type === 'image' && b.src.endsWith(suffix));
  if (!img) { fail(`${where}: \`images/<slug>${suffix}\` 그림이 없어요.`); return; }
  const json = img.src.replace(/\.svg$/, '.json');
  if (!existsSync(path.resolve(dir, json))) fail(`${where}: 그림 명세 \`${json}\`이 없어요. 다음 최신화 때 고쳐 다시 만들 수 있게 그림 옆에 둬요.`);
};
const design = find('구현 설계');
if (design) archPair(design.blocks, '-arch-plan.svg', '구현 설계');

// ---------- 번호 ----------

function definedIds(text) {
  const { sections: secs } = splitSections(text);
  const ids = new Set();
  for (const name of ['결정과 질문', '요구사항과 동작']) {
    for (const b of find(name, secs)?.blocks ?? []) {
      if (b.type !== 'table') continue;
      for (const r of b.rows) {
        const id = (r[0] ?? '').replace(/[`*]/g, '').trim();
        if (/^(D-\d+|Q\d+|R\d+)$/.test(id)) ids.add(id);
      }
    }
  }
  return ids;
}
const defined = definedIds(md);
const refs = new Map();
fence = false;
lines.forEach((line, n) => {
  if (/^\s*(`{3,}|~{3,})/.test(line)) fence = !fence;
  if (fence) return;
  for (const m of line.matchAll(/(?<![A-Za-z0-9_-])(D-\d+|Q\d+)(?![0-9])/g)) if (!refs.has(m[1])) refs.set(m[1], n + 1);
});
for (const [id, line] of refs) if (!defined.has(id)) fail(`번호 정의 없음: ${id} (${line}줄). 결정과 질문 표의 첫 칸에 있어야 해요.`);

if (repoRoot) {
  const rel = path.relative(realpathSync(repoRoot), mdReal);
  const prev = git('show', `HEAD:${rel}`);
  if (prev.status === 0) {
    const gone = [...definedIds(prev.stdout)].filter((id) => !defined.has(id));
    if (gone.length) fail(`번호 지움: 마지막 커밋의 테크 스펙에 있던 ${gone.join(', ')}가 없어요. 번호는 지우지 않고 "대체됨"으로 둬요.`);
  }
}

// ---------- 개발 체크리스트 ----------

const checklist = find('개발 체크리스트');
let checkedCount = 0;
let stepsDone = 0;
let stepsTotal = 0;
const checkedTexts = [];
if (checklist) {
  const intro = checklist.text.split(/^###\s/m)[0];
  if (!/^검증 명령:\s*\S/m.test(intro)) fail('개발 체크리스트: 첫 단계 앞에 `검증 명령:` 줄이 없어요. 명령이 없으면 "없음(이유)"라고 써요.');

  const tasks = [];
  const walk = (blocks) => {
    for (const b of blocks) {
      if (b.type !== 'list') continue;
      for (const it of b.items) {
        if (it.checked !== null) tasks.push(it);
        walk(it.blocks);
      }
    }
  };
  walk(checklist.blocks);
  if (!tasks.length) fail('개발 체크리스트: `- [ ]` 항목이 없어요.');
  for (const t of tasks.filter((t) => t.checked)) {
    checkedCount += 1;
    checkedTexts.push(t.text);
    const short = t.text.slice(0, 50);
    if (!/확인:/.test(t.text)) { fail(`개발 체크리스트: \`[x]\` 항목에 \`확인:\` 근거가 없어요: ${short}`); continue; }
    if (!/종료 코드\s*\d|눈 확인/.test(t.text)) fail(`개발 체크리스트: \`[x]\` 항목의 확인에 종료 코드나 눈 확인이 없어요: ${short}`);
    if (/^검사 먼저/.test(t.text) && !/실패/.test(t.text)) fail(`개발 체크리스트: \`검사 먼저\` 항목에 실패 기록이 없어요. 못 봤으면 "실패 먼저 확인 안 함"이라고 써요: ${short}`);
  }

  const steps = subsections(checklist);
  stepsTotal = steps.length;
  stepsDone = steps.filter((s) => /- \[x\]/.test(s.text) && !/- \[ \]/.test(s.text)).length;
  if (!steps.length) fail('개발 체크리스트: 단계(`### 1. …`)가 없어요.');
  for (const s of steps) {
    for (const key of ['대상', '건드리지 않을 것', '완료 조건']) {
      if (!new RegExp(`^${key}:\\s*\\S`, 'm').test(s.text)) fail(`개발 체크리스트: 단계 "${s.title}"에 \`${key}:\` 줄이 없어요.`);
    }
  }

  const rIds = [...defined].filter((id) => id.startsWith('R'));
  if (find('요구사항과 동작') && !rIds.length) fail('요구사항과 동작: 표 첫 칸에 `R1` 같은 번호가 없어요.');
  const covered = new Set();
  for (const m of checklist.text.matchAll(/(?<![A-Za-z])R(\d+)(?:\s*[~–-]\s*R?(\d+))?/g)) {
    const from = Number(m[1]);
    const to = m[2] ? Number(m[2]) : from;
    for (let n = from; n <= to; n++) covered.add(`R${n}`);
  }
  for (const id of rIds) if (!covered.has(id)) fail(`개발 체크리스트: 요구사항 ${id}를 다루는 단계가 없어요. 단계 제목 괄호에 번호를 적어요.`);
}

// ---------- 진행과 이력 ----------

const history = find('진행과 이력');
const record = subsections(history).find((s) => s.title.startsWith('구현 기록'));
const started = checkedCount > 0 || /^(구현|완료|배포)/.test(status.replace(/^상태:\s*/, ''));
if (history && started) {
  if (!record) fail('진행과 이력: 구현을 시작했는데 `### 구현 기록`이 없어요.');
  else archPair(record.blocks, '-arch.svg', '구현 기록');
}

if (basePath) {
  if (!repoRoot) usage();
  const specRel = path.relative(realpathSync(repoRoot), dir) + '/';
  const diff = git('diff', '--name-status', basePath);
  if (diff.status !== 0) { console.error(diff.stderr.trim()); process.exit(2); }
  const untracked = git('ls-files', '--others', '--exclude-standard', '--full-name', ':/').stdout
    .split('\n').filter(Boolean).map((p) => `A\t${p}`);
  const skip = (p) => p.startsWith(specRel) || /(^|\/)(AGENTS|CLAUDE|CLAUDE\.local)\.md$/.test(p);
  const list = [...diff.stdout.split('\n').filter(Boolean), ...untracked]
    .filter((l) => !l.split('\t').slice(1).every(skip));
  filesPath = path.join(mkdtempSync(path.join(os.tmpdir(), 'gp-check-')), 'diff.txt');
  writeFileSync(filesPath, list.join('\n') + '\n');

  const hashes = new Set(checkedTexts.flatMap((t) => [...t.matchAll(/`([0-9a-f]{7,40})`/g)].map((m) => m[1])));
  for (const h of hashes) {
    if (git('cat-file', '-e', `${h}^{commit}`).status !== 0) fail(`개발 체크리스트: 확인에 적은 커밋 \`${h}\`이 저장소에 없어요.`);
  }
}

if (filesPath) {
  const text = record?.text ?? '';
  if (!record) fail('구현 기록: diff를 받았는데 `### 구현 기록`이 없어요.');
  const paths = readFileSync(filesPath, 'utf8')
    .split('\n')
    .map((l) => l.trim())
    .filter(Boolean)
    .flatMap((l) => {
      const cols = l.split('\t');
      return cols.length > 1 ? cols.slice(1) : [l.replace(/^\S+\s+/, '')];
    })
    .filter((p) => !p.endsWith('/'));
  for (const p of new Set(paths)) if (record && !text.includes(p)) fail(`구현 기록: diff의 파일이 \`### 구현 기록\`에 없어요: ${p}`);
}

// ---------- HTML ----------

const htmlPath = htmlPathFor(mdPath);
if (!existsSync(htmlPath)) fail(`HTML 없음: ${path.basename(htmlPath)}. build-html.mjs로 만들어요.`);
else if (readFileSync(htmlPath, 'utf8') !== render(mdPath).html) fail(`HTML이 md와 달라요: ${path.basename(htmlPath)}. build-html.mjs로 다시 만들어요(손으로 고치지 않아요).`);

if (errors.length) {
  console.log(`검사 실패 ${errors.length}건: ${mdPath}`);
  for (const e of errors) console.log(`- ${e}`);
  process.exit(1);
}
console.log(`검사 통과: ${mdPath} (단계 ${stepsDone}/${stepsTotal} 완료, 항목 ${checkedCount}개 완료)`);
