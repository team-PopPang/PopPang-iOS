#!/usr/bin/env node
// tech-spec.md에서 같은 폴더의 tech-spec.html을 만든다. HTML은 이 스크립트로만 만들고 손으로 고치지 않는다.
//
// 사용: node <skill-dir>/scripts/build-html.mjs <폴더>/tech-spec.md [--out <경로>]
//
// - `## 한눈에 보기`의 카드는 두 열의 격자로 놓고, 그림과 설명을 같은 카드에 놓는다.
//   `### 그림: …`은 격자를 끊고 본문 폭의 가로 그림과 부연 설명으로 놓는다.
// - `## 개념 정리`의 `### 코드로 보는 개념` 아래 `#### <개념>`은 코드 상자 묶음으로 놓고, 개념 표의 "아래 코드"를 그 묶음 링크로 바꾼다.
// - 로컬 SVG는 HTML 안에 그대로 넣는다(id는 그림마다 앞에 붙여 겹치지 않게). PNG · JPG 등은 data URI로 넣는다.
//   그래서 HTML 파일 하나만 옮겨도 그림이 보인다.
// - SVG 바로 뒤의 ```text 블록(아키텍처 텍스트 그림)은 "텍스트로 보기"로 접어 둔다.
// - ```<언어> 코드 블록은 highlight.mjs로 색을 넣는다(```text는 그대로).
// - 기본 테마는 다크이고 오른쪽 위 버튼으로 바꾼다. 같은 입력이면 같은 출력이 나온다(날짜 등을 넣지 않는다).

import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { highlight, HIGHLIGHT_LIGHT, HIGHLIGHT_DARK, HIGHLIGHT_CSS } from './highlight.mjs';

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const escAttr = (s) => esc(s).replace(/"/g, '&quot;');
const indentOf = (line) => line.match(/^ */)[0].length;
const LIST_RE = /^(\s*)([-*]|\d+\.)\s+(.*)$/;
const isBlank = (line) => line.trim() === '';
const isTableSep = (line) => /^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$/.test(line ?? '');

const isHtmlBlock = (line) => /^\s*<\/?(details|summary|div|br|p|sup|sub|kbd)\b[^>]*>/i.test(line);

// ---------- 블록 파싱 ----------

export function parseBlocks(lines) {
  const blocks = [];
  let i = 0;
  while (i < lines.length) {
    const line = lines[i];
    if (isBlank(line)) { i++; continue; }

    const fence = line.match(/^(\s*)(`{3,}|~{3,})\s*([\w-]*)/);
    if (fence) {
      const marker = fence[2];
      const body = [];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith(marker)) body.push(lines[i++]);
      i++;
      blocks.push({ type: 'code', lang: fence[3] || '', text: body.join('\n') });
      continue;
    }

    const heading = line.match(/^(#{1,6})\s+(.*?)\s*#*\s*$/);
    if (heading) {
      blocks.push({ type: 'heading', level: heading[1].length, text: heading[2] });
      i++;
      continue;
    }

    if (/^\s*([-*_])(\s*\1){2,}\s*$/.test(line)) {
      blocks.push({ type: 'hr' });
      i++;
      continue;
    }

    if (line.trim().startsWith('|') && isTableSep(lines[i + 1])) {
      const header = splitRow(line);
      const align = splitRow(lines[i + 1]).map((c) => (c.endsWith(':') ? (c.startsWith(':') ? 'center' : 'right') : ''));
      i += 2;
      const rows = [];
      while (i < lines.length && lines[i].trim().startsWith('|')) rows.push(splitRow(lines[i++]));
      blocks.push({ type: 'table', header, align, rows });
      continue;
    }

    const image = line.match(/^\s*!\[([^\]]*)\]\(([^)\s]+)(?:\s+"[^"]*")?\)\s*$/);
    if (image) {
      blocks.push({ type: 'image', alt: image[1], src: image[2] });
      i++;
      continue;
    }

    if (/^\s*>/.test(line)) {
      const body = [];
      while (i < lines.length && /^\s*>/.test(lines[i])) body.push(lines[i++].replace(/^\s*>\s?/, ''));
      blocks.push({ type: 'quote', blocks: parseBlocks(body) });
      continue;
    }

    if (isHtmlBlock(line)) {
      blocks.push({ type: 'html', text: line.trim() });
      i++;
      continue;
    }

    if (LIST_RE.test(line)) {
      const [list, next] = parseList(lines, i);
      blocks.push(list);
      i = next;
      continue;
    }

    const para = [];
    while (i < lines.length && !isBlank(lines[i]) && !startsBlock(lines, i)) para.push(lines[i++].trim());
    if (!para.length) para.push(lines[i++].trim());
    blocks.push({ type: 'para', text: para.join(' ') });
  }
  return blocks;
}

function startsBlock(lines, i) {
  const line = lines[i];
  return (
    /^(\s*)(`{3,}|~{3,})/.test(line) ||
    /^#{1,6}\s/.test(line) ||
    (line.trim().startsWith('|') && isTableSep(lines[i + 1])) ||
    /^\s*!\[[^\]]*\]\([^)]+\)\s*$/.test(line) ||
    /^\s*>/.test(line) ||
    isHtmlBlock(line) ||
    LIST_RE.test(line)
  );
}

function splitRow(line) {
  let s = line.trim();
  if (s.startsWith('|')) s = s.slice(1);
  if (s.endsWith('|') && !s.endsWith('\\|')) s = s.slice(0, -1);
  const cells = [];
  let cur = '';
  let inCode = false;
  for (let k = 0; k < s.length; k++) {
    const ch = s[k];
    if (ch === '\\' && s[k + 1] === '|') { cur += '|'; k++; continue; }
    if (ch === '`') inCode = !inCode;
    if (ch === '|' && !inCode) { cells.push(cur.trim()); cur = ''; continue; }
    cur += ch;
  }
  cells.push(cur.trim());
  return cells;
}

function parseList(lines, start) {
  const base = indentOf(lines[start]);
  const ordered = /^\s*\d+\./.test(lines[start]);
  const items = [];
  let i = start;
  while (i < lines.length) {
    const line = lines[i];
    if (isBlank(line)) {
      let j = i + 1;
      while (j < lines.length && isBlank(lines[j])) j++;
      if (j < lines.length && (indentOf(lines[j]) > base || (indentOf(lines[j]) === base && LIST_RE.test(lines[j]) && /^\s*\d+\./.test(lines[j]) === ordered))) {
        if (items.length) items[items.length - 1].sub.push('');
        i = j;
        continue;
      }
      break;
    }
    const ind = indentOf(line);
    const m = line.match(LIST_RE);
    if (ind === base && m) {
      if (/^\d+\./.test(m[2]) !== ordered) break;
      let text = m[3];
      let checked = null;
      const task = text.match(/^\[([ xX])\]\s+(.*)$/);
      if (task) { checked = task[1] !== ' '; text = task[2]; }
      items.push({ text, checked, sub: [] });
      i++;
      continue;
    }
    if (ind > base && items.length) {
      items[items.length - 1].sub.push(line);
      i++;
      continue;
    }
    break;
  }
  for (const item of items) {
    const sub = item.sub;
    while (sub.length && isBlank(sub[sub.length - 1])) sub.pop();
    const min = Math.min(...sub.filter((l) => !isBlank(l)).map(indentOf));
    const blocks = sub.length ? parseBlocks(sub.map((l) => l.slice(Math.min(min, indentOf(l))))) : [];
    if (blocks[0]?.type === 'para') item.text += ' ' + blocks.shift().text;
    item.blocks = blocks;
    delete item.sub;
  }
  return [{ type: 'list', ordered, items }, i];
}

// ---------- 인라인 ----------

export function inline(text) {
  const slots = [];
  const keep = (html) => `\u0000${slots.push(html) - 1}\u0000`;
  let t = text.replace(/`([^`]+)`/g, (_, c) => keep(`<code>${esc(c)}</code>`));
  t = t.replace(/!\[([^\]]*)\]\(([^)\s]+)\)/g, (_, alt, src) => keep(`<img src="${escAttr(src)}" alt="${escAttr(alt)}">`));
  t = t.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, label, href) => keep(`<a href="${escAttr(href)}">${inline(label)}</a>`));
  t = t.replace(/<br\s*\/?>/gi, () => keep('<br>'));
  t = esc(t);
  t = t.replace(/https?:\/\/[^\s<\u0000]+[^\s<\u0000.,;:!?)\]'"]/g, (u) => `<a href="${u}">${u}</a>`);
  t = t.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
  t = t.replace(/~~([^~]+)~~/g, '<del>$1</del>');
  while (/\u0000\d+\u0000/.test(t)) t = t.replace(/\u0000(\d+)\u0000/g, (_, n) => slots[Number(n)]);
  return t;
}

const plain = (text) => text.replace(/`([^`]+)`/g, '$1').replace(/\*\*([^*]+)\*\*/g, '$1').replace(/\[([^\]]+)\]\([^)]+\)/g, '$1');

// ---------- 그림 ----------

const MIME = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.gif': 'image/gif', '.webp': 'image/webp' };

function imageHtml(block, ctx) {
  const { alt, src } = block;
  if (/^[a-z]+:/i.test(src)) return `<img src="${escAttr(src)}" alt="${escAttr(alt)}">`;
  const file = path.resolve(ctx.dir, decodeURIComponent(src));
  if (!existsSync(file)) {
    ctx.missing.push(src);
    return `<p class="missing">그림 파일 없음: <code>${esc(src)}</code></p>`;
  }
  const ext = path.extname(file).toLowerCase();
  if (ext === '.svg') {
    ctx.svgCount += 1;
    const prefix = `g${ctx.svgCount}-`;
    let svg = readFileSync(file, 'utf8')
      .replace(/<\?xml[^>]*\?>/g, '')
      .replace(/<!DOCTYPE[^>]*>/gi, '')
      .replace(/<!--[\s\S]*?-->/g, '')
      .trim();
    const ids = [...svg.matchAll(/\sid="([^"]+)"/g)].map((m) => m[1]);
    for (const id of new Set(ids)) {
      const re = id.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      svg = svg
        .replace(new RegExp(`(\\sid=")${re}"`, 'g'), `$1${prefix}${id}"`)
        .replace(new RegExp(`url\\(#${re}\\)`, 'g'), `url(#${prefix}${id})`)
        .replace(new RegExp(`(href=")#${re}"`, 'g'), `$1#${prefix}${id}"`);
    }
    if (!/\saria-label=/.test(svg.slice(0, svg.indexOf('>')))) svg = svg.replace('<svg', `<svg aria-label="${escAttr(alt)}"`);
    return svg;
  }
  if (MIME[ext]) {
    const data = readFileSync(file).toString('base64');
    return `<img src="data:${MIME[ext]};base64,${data}" alt="${escAttr(alt)}">`;
  }
  return `<img src="${escAttr(src)}" alt="${escAttr(alt)}">`;
}

// ---------- 블록 렌더링 ----------

function renderBlocks(blocks, ctx) {
  const out = [];
  for (let k = 0; k < blocks.length; k++) {
    const b = blocks[k];
    switch (b.type) {
      case 'heading':
        out.push(`<h${b.level}>${inline(b.text)}</h${b.level}>`);
        break;
      case 'para':
        out.push(`<p>${inline(b.text)}</p>`);
        break;
      case 'code':
        out.push(`<pre><code${b.lang ? ` class="lang-${escAttr(b.lang)}"` : ''}>${highlight(b.text, b.lang)}</code></pre>`);
        break;
      case 'hr':
        out.push('<hr>');
        break;
      case 'html':
        out.push(b.text);
        break;
      case 'quote':
        out.push(`<blockquote>${renderBlocks(b.blocks, ctx)}</blockquote>`);
        break;
      case 'table': {
        const th = b.header.map((c, n) => `<th${b.align[n] ? ` style="text-align:${b.align[n]}"` : ''}>${inline(c)}</th>`).join('');
        const rows = b.rows.map((r) => `<tr>${b.header.map((_, n) => `<td${b.align[n] ? ` style="text-align:${b.align[n]}"` : ''}>${inline(r[n] ?? '')}</td>`).join('')}</tr>`).join('');
        out.push(`<div class="table-wrap"><table><thead><tr>${th}</tr></thead><tbody>${rows}</tbody></table></div>`);
        break;
      }
      case 'list': {
        const tag = b.ordered ? 'ol' : 'ul';
        const task = b.items.some((it) => it.checked !== null);
        const lis = b.items.map((it) => {
          const box = it.checked === null ? '' : `<input type="checkbox" disabled${it.checked ? ' checked' : ''}> `;
          const cls = it.checked === null ? '' : ` class="task${it.checked ? ' done' : ''}"`;
          return `<li${cls}>${box}${inline(it.text)}${it.blocks.length ? renderBlocks(it.blocks, ctx) : ''}</li>`;
        });
        out.push(`<${tag}${task ? ' class="tasks"' : ''}>${lis.join('')}</${tag}>`);
        break;
      }
      case 'image': {
        const next = blocks[k + 1];
        const body = imageHtml(b, ctx);
        if (next?.type === 'code' && next.lang === 'text' && /\.svg$/i.test(b.src)) {
          out.push(`<figure><div class="fig">${body}</div><details class="text-fig"><summary>텍스트로 보기</summary><pre><code>${esc(next.text)}</code></pre></details></figure>`);
          k++;
        } else {
          out.push(`<figure><div class="fig">${body}</div>${b.alt ? `<figcaption>${inline(b.alt)}</figcaption>` : ''}</figure>`);
        }
        break;
      }
      default:
        break;
    }
  }
  return out.join('\n');
}

// 한눈에 보기의 `### 그림: …`은 카드가 아니라 본문 폭을 다 쓰는 가로 그림이다.
// 카드 격자를 그 자리에서 끊고, 그림 · 텍스트 그림 · 부연 설명을 한 줄로 놓은 뒤 남은 카드로 격자를 다시 연다.
export const WIDE_PREFIX = /^그림\s*:\s*/;

function renderOverview(heading, blocks, ctx) {
  const intro = [];
  const items = [];
  for (const b of blocks) {
    if (b.type === 'heading' && b.level === 3) items.push({ title: b.text, wide: WIDE_PREFIX.test(b.text), blocks: [] });
    else if (items.length) items[items.length - 1].blocks.push(b);
    else intro.push(b);
  }
  const out = [`<section id="overview"><h2>${inline(heading)}</h2>`, renderBlocks(intro, ctx)];
  let grid = [];
  const flush = () => {
    if (grid.length) out.push(`<div class="ov-grid">${grid.join('\n')}</div>`);
    grid = [];
  };
  for (const item of items) {
    if (item.wide) {
      flush();
      out.push(`<div class="ov-wide"><h3>${inline(item.title.replace(WIDE_PREFIX, ''))}</h3>${renderBlocks(item.blocks, ctx)}</div>`);
      continue;
    }
    const img = item.blocks.find((b) => b.type === 'image');
    const notes = item.blocks.filter((b) => b !== img && !(b.type === 'code' && b.lang === 'text'));
    const diagram = img ? imageHtml(img, ctx) : '<p class="missing">그림 없음</p>';
    grid.push(`<div class="ov-card"><h3>${inline(item.title)}</h3>${diagram}${renderBlocks(notes, ctx)}</div>`);
  }
  flush();
  out.push('</section>');
  return out.join('\n');
}

// ---------- 개념 정리 ----------

// `### 코드로 보는 개념` 아래 `#### <개념>`마다 코드 상자와 설명을 한 덩어리로 묶고,
// 개념 표에서 "아래 코드"라고 적은 칸을 그 덩어리로 가는 링크로 바꾼다.
export const CONCEPT_CODE_HEADING = '코드로 보는 개념';
export const CONCEPT_CODE_MARK = '아래 코드';
export const conceptName = (text) => plain(text).replace(/\s+/g, ' ').trim();

function renderConcepts(blocks, ctx) {
  const start = blocks.findIndex((b) => b.type === 'heading' && b.level === 3 && conceptName(b.text) === CONCEPT_CODE_HEADING);
  if (start < 0) return renderBlocks(blocks, ctx);
  let end = blocks.findIndex((b, n) => n > start && b.type === 'heading' && b.level <= 3);
  if (end < 0) end = blocks.length;
  const ids = new Map();
  for (const b of blocks.slice(start + 1, end)) {
    if (b.type === 'heading' && b.level === 4) ids.set(conceptName(b.text), `concept-${ids.size + 1}`);
  }
  const linked = blocks.slice(0, start).map((b) => {
    if (b.type !== 'table') return b;
    const rows = b.rows.map((row) => {
      const id = ids.get(conceptName(row[0] ?? ''));
      if (!id) return row;
      return row.map((cell, n) => (n === row.length - 1 ? cell.replace(CONCEPT_CODE_MARK, `[${CONCEPT_CODE_MARK}](#${id})`) : cell));
    });
    return { ...b, rows };
  });
  const groups = [];
  const intro = [];
  for (const b of blocks.slice(start + 1, end)) {
    if (b.type === 'heading' && b.level === 4) groups.push({ id: ids.get(conceptName(b.text)), title: b.text, blocks: [] });
    else if (groups.length) groups[groups.length - 1].blocks.push(b);
    else intro.push(b);
  }
  return [
    renderBlocks(linked, ctx),
    `<h3>${inline(blocks[start].text)}</h3>`,
    renderBlocks(intro, ctx),
    ...groups.map((g) => `<div class="concept-code" id="${g.id}"><h4>${inline(g.title)}</h4>${renderBlocks(g.blocks, ctx)}</div>`),
    renderBlocks(blocks.slice(end), ctx),
  ].join('\n');
}

// ---------- 문서 ----------

export function render(mdPath) {
  const md = readFileSync(mdPath, 'utf8').replace(/\r\n/g, '\n');
  const blocks = parseBlocks(md.split('\n'));
  const ctx = { dir: path.dirname(path.resolve(mdPath)), svgCount: 0, missing: [] };

  let k = 0;
  const pre = [];
  while (k < blocks.length && !(blocks[k].type === 'heading' && blocks[k].level === 1)) pre.push(blocks[k++]);
  const titleBlock = blocks[k];
  const title = titleBlock ? titleBlock.text : path.basename(mdPath, '.md');
  if (titleBlock) k++;

  const head = [];
  while (k < blocks.length && !(blocks[k].type === 'heading' && blocks[k].level <= 2)) head.push(blocks[k++]);
  const metaIdx = head.findIndex((b) => b.type === 'list' && b.items.every((it) => /^[^:：]{1,24}:\s/.test(it.text)));
  const meta = metaIdx >= 0 ? head.splice(metaIdx, 1)[0] : null;
  const ledeIdx = head.findIndex((b) => b.type === 'para');
  const lede = ledeIdx >= 0 ? head.splice(ledeIdx, 1)[0] : null;

  const sections = [];
  while (k < blocks.length) {
    const h = blocks[k++];
    const body = [];
    while (k < blocks.length && !(blocks[k].type === 'heading' && blocks[k].level <= 2)) body.push(blocks[k++]);
    sections.push({ heading: h.text, body });
  }

  const project = meta?.items.find((it) => it.text.startsWith('프로젝트:'))?.text.replace(/^프로젝트:\s*/, '');
  const folder = path.basename(ctx.dir);
  const eyebrow = [project && plain(project), folder].filter(Boolean).join(' · ');

  const nav = sections
    .map((s, n) => `<a href="#${/^한눈에 보기/.test(s.heading) ? 'overview' : `s${n + 1}`}">${esc(plain(s.heading).replace(/:.*$/, ''))}</a>`)
    .join('');

  const body = sections.map((s, n) =>
    /^한눈에 보기/.test(s.heading)
      ? renderOverview(s.heading, s.body, ctx)
      : `<section id="s${n + 1}"><h2>${inline(s.heading)}</h2>\n${/^개념 정리/.test(s.heading) ? renderConcepts(s.body, ctx) : renderBlocks(s.body, ctx)}\n</section>`,
  );

  const html = `<!doctype html>
<html lang="ko" data-theme="dark">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(plain(title))}</title>
<style>${CSS}</style>
</head>
<body>
<button type="button" class="theme-toggle" id="theme-toggle" aria-label="화면 테마 바꾸기">라이트</button>
<main class="gp">
<header>
${eyebrow ? `<div class="eyebrow">${esc(eyebrow)}</div>` : ''}
<h1>${inline(title)}</h1>
${meta ? `<ul class="meta">${meta.items.map((it) => `<li>${inline(it.text)}</li>`).join('')}</ul>` : ''}
${lede ? `<p class="lede">${inline(lede.text)}</p>` : ''}
${renderBlocks([...pre, ...head], ctx)}
<nav class="toc">${nav}</nav>
</header>
${body.join('\n')}
</main>
<script>${SCRIPT}</script>
</body>
</html>
`;
  return { html, missing: ctx.missing };
}

const CSS = `
:root{--gp-bg:#ffffff;--gp-surface:#f6f8fa;--gp-fg:#17232b;--gp-muted:#5b6b75;--gp-line:#d8e0e4;--gp-accent:#1f6fb2;--gp-code:#eef2f5;--gp-done:#2f8a12;${HIGHLIGHT_LIGHT}}
:root[data-theme="dark"]{--gp-bg:#0f161b;--gp-surface:#172229;--gp-fg:#e3eaee;--gp-muted:#93a4ae;--gp-line:#2a3a43;--gp-accent:#5aa9ea;--gp-code:#1d2a32;--gp-done:#5fd13a;${HIGHLIGHT_DARK}}
@media (prefers-color-scheme: dark){:root:not([data-theme="light"]){--gp-bg:#0f161b;--gp-surface:#172229;--gp-fg:#e3eaee;--gp-muted:#93a4ae;--gp-line:#2a3a43;--gp-accent:#5aa9ea;--gp-code:#1d2a32;--gp-done:#5fd13a;${HIGHLIGHT_DARK}}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%}
body{margin:0;background:var(--gp-bg);color:var(--gp-fg);font:15px/1.7 Pretendard,-apple-system,"Apple SD Gothic Neo","Noto Sans KR",system-ui,sans-serif;word-break:keep-all;overflow-wrap:anywhere}
main.gp{max-width:1040px;margin:0 auto;padding:32px 16px 80px}
header{border-bottom:1px solid var(--gp-line);padding-bottom:16px;margin-bottom:8px}
.eyebrow{color:var(--gp-muted);font-size:13px;letter-spacing:.02em}
h1{font-size:28px;line-height:1.3;margin:4px 0 12px}
h2{font-size:21px;margin:40px 0 12px;padding-top:8px;border-top:1px solid var(--gp-line)}
h3{font-size:16.5px;margin:24px 0 8px}
h4{font-size:15px;margin:18px 0 6px}
.meta{list-style:none;padding:0;margin:0 0 12px;display:grid;gap:2px;color:var(--gp-muted);font-size:13.5px}
.lede{font-size:17px;margin:12px 0}
.toc{display:flex;flex-wrap:wrap;gap:6px;margin-top:12px}
.toc a{font-size:12.5px;padding:3px 10px;border:1px solid var(--gp-line);border-radius:999px;color:var(--gp-muted);text-decoration:none}
.toc a:hover{color:var(--gp-fg);border-color:var(--gp-accent)}
a{color:var(--gp-accent)}
code{font:13px/1.5 ui-monospace,SFMono-Regular,Menlo,monospace;background:var(--gp-code);padding:1px 5px;border-radius:4px}
pre{background:var(--gp-code);border-radius:8px;padding:12px 14px;overflow-x:auto}
pre code{background:none;padding:0;white-space:pre}
${HIGHLIGHT_CSS}
.table-wrap{overflow-x:auto;margin:8px 0 16px}
table{border-collapse:collapse;width:100%;font-size:14px}
th,td{border:1px solid var(--gp-line);padding:6px 9px;text-align:left;vertical-align:top}
th{background:var(--gp-surface)}
@media (max-width:600px){.table-wrap table{min-width:560px}}
blockquote{margin:8px 0;padding:4px 14px;border-left:3px solid var(--gp-line);color:var(--gp-muted)}
figure{margin:12px 0 20px}
.fig{border:1px solid var(--gp-line);border-radius:10px;overflow-x:auto;background:var(--gp-surface)}
.fig svg{display:block;width:100%;height:auto;min-width:560px}
.fig img{display:block;max-width:100%;margin:0 auto}
figcaption{color:var(--gp-muted);font-size:13px;margin-top:4px}
details{margin:12px 0;padding:8px 12px;border:1px solid var(--gp-line);border-radius:8px}
summary{cursor:pointer;color:var(--gp-accent);font-weight:600}
summary:focus-visible{outline:2px solid var(--gp-accent);outline-offset:3px}
details.text-fig{margin-top:6px;padding:0;border:0}
details.text-fig summary{color:var(--gp-muted);font-size:13px;font-weight:400}
ul.tasks{list-style:none;padding-left:4px}
li.task input{margin:0 6px 0 0;vertical-align:middle;accent-color:var(--gp-done)}
li.task.done{color:var(--gp-muted)}
.missing{color:#c8372b;font-weight:700}
.theme-toggle{position:fixed;top:12px;right:12px;z-index:10;border:1px solid var(--gp-line);background:var(--gp-surface);color:var(--gp-fg);border-radius:999px;padding:5px 12px;font-size:13px;cursor:pointer}
.theme-toggle:focus-visible{outline:2px solid var(--gp-accent);outline-offset:2px}
#overview{--ov-fg:var(--gp-fg);--ov-muted:var(--gp-muted);--ov-line:var(--gp-line);--ov-surface:var(--gp-bg);--ov-blue:#1f6fb2;--ov-orange:#c2410c;--ov-teal:#0e7490;--ov-purple:#7c4dd8;--ov-red:#c8372b;--ov-green:#2f8a12}
:root[data-theme="dark"] #overview{--ov-blue:#5aa9ea;--ov-orange:#ff8a3d;--ov-teal:#2fb2c4;--ov-purple:#a98bf5;--ov-red:#ff6b5e;--ov-green:#5fd13a}
@media (prefers-color-scheme: dark){:root:not([data-theme="light"]) #overview{--ov-blue:#5aa9ea;--ov-orange:#ff8a3d;--ov-teal:#2fb2c4;--ov-purple:#a98bf5;--ov-red:#ff6b5e;--ov-green:#5fd13a}}
#overview h2{border-top:none;margin-top:24px}
#overview .ov-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;margin:12px 0 16px}
@media (max-width:760px){#overview .ov-grid{grid-template-columns:1fr}}
#overview .ov-card{border:1px solid var(--gp-line);border-radius:10px;background:var(--gp-bg);padding:10px 10px 6px}
#overview .ov-card h3{margin:0 0 6px;font-size:14px}
#overview .ov-card svg{display:block;width:100%;height:auto}
#overview .ov-card ul{margin:8px 0 4px;padding-left:20px}
#overview .ov-wide{border:1px solid var(--gp-line);border-radius:10px;background:var(--gp-bg);padding:12px 14px 8px;margin:12px 0 16px}
#overview .ov-wide h3{margin:0 0 6px;font-size:14px}
#overview .ov-wide figure{margin:6px 0 10px}
.concept-code{border:1px solid var(--gp-line);border-left:3px solid var(--gp-accent,#5aa9ea);border-radius:10px;padding:10px 14px 4px;margin:12px 0 16px;scroll-margin-top:16px}
.concept-code h4{margin:0 0 6px;font-size:15px}
.concept-code pre{margin:8px 0}
`;

const SCRIPT = `
(function(){
  var root=document.documentElement,btn=document.getElementById("theme-toggle");
  function label(){btn.textContent=root.getAttribute("data-theme")==="dark"?"라이트":"다크";}
  try{var saved=localStorage.getItem("gp-theme");if(saved==="light"||saved==="dark")root.setAttribute("data-theme",saved);}catch(e){}
  label();
  btn.addEventListener("click",function(){
    var next=root.getAttribute("data-theme")==="dark"?"light":"dark";
    root.setAttribute("data-theme",next);
    try{localStorage.setItem("gp-theme",next);}catch(e){}
    label();
  });
})();
`;

export function htmlPathFor(mdPath) {
  return path.join(path.dirname(mdPath), `${path.basename(mdPath, '.md')}.html`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  const args = process.argv.slice(2);
  const mdPath = args.find((a) => !a.startsWith('--'));
  const outIdx = args.indexOf('--out');
  if (!mdPath || !existsSync(mdPath)) {
    console.error('사용: node <skill-dir>/scripts/build-html.mjs <폴더>/tech-spec.md [--out <경로>]');
    process.exit(2);
  }
  const out = outIdx >= 0 ? args[outIdx + 1] : htmlPathFor(mdPath);
  const { html, missing } = render(mdPath);
  writeFileSync(out, html);
  for (const m of missing) console.error(`그림 파일 없음: ${m}`);
  console.error(`${out} 만듦`);
  process.exit(missing.length ? 1 : 0);
}
