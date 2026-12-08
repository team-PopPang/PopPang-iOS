#!/usr/bin/env node
// 화면 흐름을 한 장에 모은 「흐름 한눈에」 보드를 Design 아티팩트(캔버스)의 아트보드 파일로 만든다.
// 실제 크기 화면(예: 390 × 844)을 격자로 놓고, 화면 사이 화살표(누르면 넘어감 · 앱이 바꿈)와
// 바뀌는 곳 보라색 점선 상자 · 이름표, 보는 법 카드를 한 아트보드에 그린다. 팀원에게 흐름을 보여 줄 때 쓴다.
// 테크 스펙 안의 그림은 wireflow.mjs(SVG)로, 같은 흐름을 실제 크기로 공유할 때는 이 스크립트로 만든다.
//
// 사용: node <skill-dir>/scripts/flow-board.mjs <명세.json> <출력 폴더> [--index <기존 canvas.json>]
//   출력: <출력 폴더>/project/Main.dc.html, <출력 폴더>/project/canvas.json, <출력 폴더>/preview.html(로컬 미리보기)
//   --index: 이미 있는 캔버스의 canvas.json. 다른 키는 그대로 두고 Main.dc.html 자리(w · h · title)만 맞춘다.
//
// 명세:
// {
//   "title": "검색 선박 상세 화면 흐름",
//   "subtitle": "검색 결과(S1)를 누르면 선박 상세(S3)가 열려요.",
//   "lang": "ko",
//   "phone": { "w": 390, "h": 844, "radius": 40 },           // 화면 크기(기본 390 × 844)
//   "gap": { "x": 240, "y": 200 },                           // 화면 사이 간격(화살표 · 라벨 자리)
//   "theme": { "bg": "#111418", "brand": "#5B5FFF", … },      // 아래 THEME 기본값을 덮는다
//   "fonts": { "family": "Pretendard", "faces": [ { "weight": 400, "url": "/_blob/<id>" } ] },
//   "screens": [ { "id": "s1", "label": "S1. 검색 결과", "tag": "(새 화면)", "file": "screens/s1.html", "col": 0, "row": 0 } ],
//   "legend": { "col": 0, "row": 1, "h": 300, "note": "값은 예시예요." },  // 보는 법 카드(빈 칸에). 빼면 없음
//   "arrows": [
//     { "from": "s1", "to": "s3", "y": 449, "label": "결과 줄 탭" },        // 같은 줄 이웃: 가로. y는 화면 안 높이
//     { "from": "s3", "to": "s4", "y": 315, "label": "신호가 끊기면", "dashed": true },  // 점선: 앱이 바꿈
//     { "from": "s2", "to": "s3", "x": 130, "label": "느낌표 탭" },         // 같은 칸 위아래: 세로. x는 화면 안 가로
//     { "from": "s2b", "to": "s3", "fromX": 195, "toX": 260, "label": "느낌표 탭" }  // 다른 칸 · 이웃 줄: 꺾은선
//   ],
//   "boxes": [ { "screen": "s1", "x": 6, "y": 407, "w": 378, "h": 84, "label": "누르면 선박 상세(S3)", "at": "top-right" } ]
// }
//   screens[].file: 명세 파일 기준 경로. 화면 하나의 뿌리 요소(폭 · 높이 = phone)만 담은 HTML 조각이다.
//     Design 아트보드 규칙을 따른다: 모든 요소를 닫고, 인라인 style, 링크(<a>) 대신 <button>, 아이콘은 인라인 SVG나 업로드한 /_blob 주소.
//   boxes[].at: "top-right"(상자 위 테두리에 걸침, 오른쪽 맞춤 · 기본) | "top-left" | "above"(상자 위, 가운데)
//   arrows[].aria: 화면 읽기 이름. 빼면 "<from 라벨>에서 <to 라벨> 화면으로, <label>"
//   fonts.faces[].url: Design 아티팩트에 upload_asset으로 올린 글꼴 주소. 빼면 시스템 글꼴로 그린다.
//   localAssets: { "/_blob/<id>": "../symbols/pin.png" } 올린 주소마다 같은 로컬 파일(명세 기준 경로).
//     <출력 폴더>/preview.html에서 이 파일로 바꿔 브라우저로 바로 열고 PNG로 찍을 수 있다.

import { mkdirSync, readFileSync, writeFileSync, existsSync, realpathSync } from 'node:fs';
import path from 'node:path';

const THEME = {
  bg: '#111418', text: '#F5F5F5', label: '#D4D4D4', muted: '#A1A1A1', brand: '#5B5FFF', onBrand: '#FFFFFF',
  frame: '#3A3F45', card: '#1C1F24', cardLine: '#2E333A',
};
const MARGIN = 64;
const TOP = 200;

const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
// 글자 폭 어림값(px). 한글 · 넓은 글자는 font 크기, 그 밖은 0.6배, 공백은 0.3배.
const textWidth = (s, size = 13) =>
  [...String(s)].reduce((n, ch) => n + (/[ᄀ-ᇿ㄰-㆏가-힯　-鿿]/.test(ch) ? size : ch === ' ' ? size * 0.3 : size * 0.6), 0);

export function buildBoard(spec, specDir) {
  const fail = (msg) => { throw new Error(msg); };
  const T = { ...THEME, ...(spec.theme ?? {}) };
  const PW = spec.phone?.w ?? 390;
  const PH = spec.phone?.h ?? 844;
  const PR = spec.phone?.radius ?? 40;
  const GX = spec.gap?.x ?? 240;
  const GY = spec.gap?.y ?? 200;
  const screens = spec.screens ?? [];
  if (!screens.length) fail('screens가 비었어요');
  const byId = new Map();
  for (const s of screens) {
    if (byId.has(s.id)) fail(`화면 id가 겹쳐요: ${s.id}`);
    byId.set(s.id, s);
  }
  const cells = [...screens.map((s) => [s.col, s.row]), ...(spec.legend ? [[spec.legend.col, spec.legend.row]] : [])];
  const seen = new Set();
  for (const [c, r] of cells) {
    const k = `${c},${r}`;
    if (seen.has(k)) fail(`같은 칸(col ${c}, row ${r})에 둘 이상 놓였어요`);
    seen.add(k);
  }
  const cols = Math.max(...cells.map(([c]) => c)) + 1;
  const rows = Math.max(...cells.map(([, r]) => r)) + 1;
  // 화면이 없고 보는 법 카드만 있는 줄은 카드 높이만큼만 잡아요
  const legendH = spec.legend?.h ?? 300;
  const rowH = Array.from({ length: rows }, (_, r) => (screens.some((s) => s.row === r) ? PH : legendH));
  const W = MARGIN * 2 + cols * PW + (cols - 1) * GX;
  const H = TOP + rowH.reduce((n, h) => n + h, 0) + (rows - 1) * GY + MARGIN;
  const left = (c) => MARGIN + c * (PW + GX);
  const top = (r) => TOP + rowH.slice(0, r).reduce((n, h) => n + h + GY, 0);
  const get = (id, where) => byId.get(id) ?? fail(`${where}: 없는 화면 id ${id}`);

  const bands = [];
  const arrowsOut = [];
  const boxesOut = [];
  const labels = [];
  let markerId = 0;

  // 화면
  for (const s of screens) {
    const file = path.resolve(specDir, s.file ?? fail(`화면 ${s.id}: file이 없어요`));
    if (!existsSync(file)) fail(`화면 ${s.id}: 파일이 없어요 ${file}`);
    const html = readFileSync(file, 'utf8').trim();
    if (/<a[\s>]/i.test(html)) fail(`화면 ${s.id}: <a> 링크 대신 <button>을 써요(보드 하나라 이동할 아트보드가 없어요)`);
    if (/<script[\s>]/i.test(html)) fail(`화면 ${s.id}: <script>는 넣지 않아요`);
    if (html.includes('{{')) fail(`화면 ${s.id}: {{ }} 자리는 쓰지 않아요`);
    bands.push(`<div style="position: absolute; left: ${left(s.col)}px; top: ${top(s.row)}px; width: ${PW}px; height: ${PH}px; border-radius: ${PR}px; overflow: hidden; border: 1px solid ${T.frame}">${html}</div>`);
    const tag = s.tag ? ` <span style="color: ${T.brand}">${esc(s.tag)}</span>` : '';
    labels.push(`<div style="position: absolute; left: ${left(s.col)}px; top: ${top(s.row) - 36}px; width: ${PW}px; font-size: 18px; line-height: 22px; font-weight: 600; color: ${T.label}">${esc(s.label ?? s.id)}${tag}</div>`);
  }

  // 보는 법 카드
  if (spec.legend) {
    const L = spec.legend;
    const note = L.note ? `<br><br><span style="color: ${T.muted}">${esc(L.note)}</span>` : '';
    bands.push(`<div style="position: absolute; left: ${left(L.col)}px; top: ${top(L.row)}px; width: ${PW}px; height: ${legendH}px; box-sizing: border-box; padding: 24px; display: flex; align-items: flex-start; background: ${T.card}; border: 1px solid ${T.cardLine}; border-radius: 16px; font-size: 15px; line-height: 26px; color: ${T.label}"><span><b style="font-size: 18px; color: ${T.text}">${esc(L.title ?? '보는 법')}</b><br><br><b style="color: ${T.brand}">보라색 점선 상자</b>: 이번에 새로 생기거나 바뀌는 곳<br><b style="color: ${T.text}">실선 화살표</b>: 사용자가 누르면 넘어가는 화면<br><b style="color: ${T.text}">점선 화살표</b>: 앱이 상태에 따라 바꾸는 화면${note}</span></div>`);
  }

  // 화살표 한 토막. (x, y)는 왼쪽(가로) · 위쪽(세로) 끝, n은 길이
  const segment = (x, y, n, orient, dir, { head = true, dashed = false, aria = null } = {}) => {
    const h = head ? 4 : 0;
    const box = orient === 'h' ? `left: ${x}px; top: ${y - 4}px; width: ${n}px; height: 8px` : `left: ${x - 4}px; top: ${y}px; width: 8px; height: ${n}px`;
    const wh = orient === 'h' ? `width="${n}" height="8" viewBox="0 0 ${n} 8"` : `width="8" height="${n}" viewBox="0 0 8 ${n}"`;
    const d = { right: `M 0 4 L ${n - h} 4`, left: `M ${n} 4 L ${h} 4`, down: `M 4 0 L 4 ${n - h}`, up: `M 4 ${n} L 4 ${h}` }[dir];
    let defs = '';
    let marker = '';
    if (head) {
      markerId += 1;
      defs = `<defs><marker id="dc-arrow-head-filled-${markerId}" orient="auto" markerWidth="5" markerHeight="5" refX="2" refY="2" overflow="visible"><path d="M0 0 L4 2 L0 4 Z" fill="${T.muted}" stroke="none" style="stroke: none; fill: ${T.muted}; fill: context-stroke"/></marker></defs>`;
      marker = ` marker-end="url(#dc-arrow-head-filled-${markerId})"`;
    }
    const a11y = aria ? `role="img" aria-label="${esc(aria)}"` : 'aria-hidden="true"';
    const dash = dashed ? '; stroke-dasharray: 6 6' : '';
    return `<svg ${a11y} ${wh} preserveAspectRatio="none" style="position: absolute; ${box}; overflow: visible; fill: none; stroke: ${T.muted}; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round${dash}">${defs}<path d="${d}"${marker}></path></svg>`;
  };
  const arrowLabel = (cx, y, text, align = 'center') => {
    const w = Math.ceil(textWidth(text) + 16);
    const x = align === 'center' ? Math.round(cx - w / 2) : cx;
    return `<div style="position: absolute; left: ${x}px; top: ${y}px; width: ${w}px; text-align: ${align}; font-size: 13px; line-height: 16px; color: ${T.muted}">${esc(text)}</div>`;
  };

  for (const [i, a] of (spec.arrows ?? []).entries()) {
    const where = `arrows[${i}]`;
    const A = get(a.from, where);
    const B = get(a.to, where);
    const aria = a.aria ?? `${A.label ?? A.id}에서 ${B.label ?? B.id} 화면으로${a.label ? `, ${a.label}` : ''}`;
    const dashed = Boolean(a.dashed);
    if (A.row === B.row) {
      if (Math.abs(A.col - B.col) !== 1) fail(`${where}: 같은 줄 화살표는 이웃 칸끼리만 그려요(${a.from} → ${a.to})`);
      const y = top(A.row) + (a.y ?? PH / 2);
      const [L, R] = A.col < B.col ? [A, B] : [B, A];
      const x0 = left(L.col) + PW;
      const x1 = left(R.col);
      const rightward = A.col < B.col;
      // 끝은 받는 화면 테두리 1px 앞에서 멈춰요
      arrowsOut.push(rightward ? segment(x0, y, x1 - 1 - x0, 'h', 'right', { dashed, aria }) : segment(x0 + 1, y, x1 - x0 - 1, 'h', 'left', { dashed, aria }));
      if (a.label) labels.push(arrowLabel((x0 + x1) / 2, y - 28, a.label));
    } else if (A.col === B.col) {
      if (Math.abs(A.row - B.row) !== 1) fail(`${where}: 같은 칸 화살표는 이웃 줄끼리만 그려요(${a.from} → ${a.to})`);
      const x = left(A.col) + (a.x ?? PW / 2);
      const [U, D] = A.row < B.row ? [A, B] : [B, A];
      const y0 = top(U.row) + PH;
      const y1 = top(D.row);
      const downward = A.row < B.row;
      arrowsOut.push(downward ? segment(x, y0, y1 - 1 - y0, 'v', 'down', { dashed, aria }) : segment(x, y0 + 1, y1 - y0 - 1, 'v', 'up', { dashed, aria }));
      if (a.label) labels.push(arrowLabel(x + 12, Math.round((y0 + y1) / 2) - 8, a.label, 'left'));
    } else {
      if (Math.abs(A.row - B.row) !== 1) fail(`${where}: 꺾은선 화살표는 이웃 줄끼리만 그려요(${a.from} → ${a.to})`);
      const xs = left(A.col) + (a.fromX ?? PW / 2);
      const xt = left(B.col) + (a.toX ?? PW / 2);
      const upward = A.row > B.row;
      const ys = upward ? top(A.row) : top(A.row) + PH; // 보내는 화면 테두리
      const yt = upward ? top(B.row) + PH : top(B.row); // 받는 화면 테두리
      const lane = Math.round((ys + yt) / 2) + (a.lane ?? 0);
      const [hx, hw] = xs < xt ? [xs, xt - xs] : [xt, xs - xt];
      if (upward) {
        arrowsOut.push(segment(xs, lane, ys - lane, 'v', 'up', { head: false, dashed }));
        arrowsOut.push(segment(hx, lane, hw, 'h', xs < xt ? 'right' : 'left', { head: false, dashed }));
        arrowsOut.push(segment(xt, yt + 1, lane - yt - 1, 'v', 'up', { dashed, aria }));
      } else {
        arrowsOut.push(segment(xs, ys, lane - ys, 'v', 'down', { head: false, dashed }));
        arrowsOut.push(segment(hx, lane, hw, 'h', xs < xt ? 'right' : 'left', { head: false, dashed }));
        arrowsOut.push(segment(xt, lane, yt - 1 - lane, 'v', 'down', { dashed, aria }));
      }
      if (a.label) labels.push(arrowLabel(hx + hw / 2, lane - 28, a.label));
    }
  }

  // 바뀌는 곳 상자 · 이름표
  for (const [i, b] of (spec.boxes ?? []).entries()) {
    const S = get(b.screen, `boxes[${i}]`);
    const x = left(S.col) + b.x;
    const y = top(S.row) + b.y;
    boxesOut.push(`<div style="position: absolute; left: ${x}px; top: ${y}px; width: ${b.w}px; height: ${b.h}px; box-sizing: border-box; border: 2px dashed ${T.brand}; border-radius: 10px"></div>`);
    if (!b.label) continue;
    const cw = Math.ceil(textWidth(b.label, 13) * 1.08 + 24);
    const at = b.at ?? 'top-right';
    const pos = {
      'top-right': [x + b.w - cw - 6, y - 12],
      'top-left': [x + 6, y - 12],
      above: [Math.round(x + b.w / 2 - cw / 2), y - 30],
    }[at] ?? fail(`boxes[${i}]: at은 top-right · top-left · above 중 하나예요`);
    boxesOut.push(`<div style="position: absolute; left: ${pos[0]}px; top: ${pos[1]}px; width: ${cw}px; height: 24px; box-sizing: border-box; display: flex; align-items: center; justify-content: center; background: ${T.brand}; border-radius: 6px; font-size: 13px; font-weight: 700; color: ${T.onBrand}">${esc(b.label)}</div>`);
  }

  // 제목
  labels.unshift(
    `<div style="position: absolute; left: ${MARGIN}px; top: 56px; width: ${W - MARGIN * 2}px; font-size: 32px; line-height: 40px; font-weight: 700; color: ${T.text}">${esc(spec.title ?? '화면 흐름')}</div>`,
    ...(spec.subtitle ? [`<div style="position: absolute; left: ${MARGIN}px; top: 104px; width: ${W - MARGIN * 2}px; font-size: 16px; line-height: 20px; color: ${T.muted}">${esc(spec.subtitle)}</div>`] : []),
  );

  const family = spec.fonts?.family;
  const faces = (spec.fonts?.faces ?? [])
    .map((f) => `@font-face{font-family:${family};font-weight:${f.weight ?? 400};src:url(${f.url}) format("${/\.woff2$/.test(f.url) ? 'woff2' : /\.woff$/.test(f.url) ? 'woff' : 'opentype'}")}`)
    .join('\n');
  const stack = `${family ? `${family}, ` : ''}-apple-system, 'Apple SD Gothic Neo', 'Noto Sans KR', sans-serif`;

  // 칠하는 순서: 화면 · 카드 → 화살표 → 상자 · 이름표 → 글자
  const body = [...bands, ...arrowsOut, ...boxesOut, ...labels].join('\n');
  const html = `<!doctype html>
<html lang="${esc(spec.lang ?? 'ko')}">
<head>
<meta charset="utf-8">
<title>${esc(spec.title ?? '화면 흐름')}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
${faces ? `${faces}\n` : ''}body{margin:0}
a{color:${T.brand}}a:hover{color:${T.brand}}
</style>
</helmet>
<div style="position: relative; width: ${W}px; height: ${H}px; background: ${T.bg}; font-family: ${stack}; color: ${T.text}">
${body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":${W},"height":${H}}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
`;
  return { html, W, H };
}

// localAssets: { "/_blob/<id>": "명세 기준 로컬 경로" }. 미리보기에서만 바꾼다.
export function previewHtml(html, localAssets, specDir) {
  let out = html.replace('<script src="./support.js"></script>\n', '');
  for (const [url, local] of Object.entries(localAssets)) {
    out = out.split(url).join(`file://${path.resolve(realpathSync(specDir), local)}`);
  }
  return out;
}

export function buildIndex(spec, W, H, existing) {
  const entry = { x: 0, y: 0, w: W, h: H, title: spec.boardTitle ?? '흐름 한눈에 (화살표 · 바뀌는 곳)', radius: 16 };
  if (existing) {
    const idx = structuredClone(existing);
    const old = idx.boards?.['Main.dc.html'] ?? {};
    idx.boards = { ...(idx.boards ?? {}), 'Main.dc.html': { ...old, ...entry, x: old.x ?? 0, y: old.y ?? 0 } };
    idx.order = idx.order?.includes('Main.dc.html') ? idx.order : [...(idx.order ?? []), 'Main.dc.html'];
    return idx;
  }
  return {
    v: 3,
    createdOnFiles: { v: 1, at: new Date().toISOString().replace(/\.\d+Z$/, 'Z') },
    title: spec.title ?? '화면 흐름',
    launch: { view: 'canvas' },
    pages: [],
    boards: { 'Main.dc.html': entry },
    order: ['Main.dc.html'],
    notes: {},
    designSystems: [],
  };
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const args = process.argv.slice(2);
  const indexAt = args.indexOf('--index');
  const indexPath = indexAt >= 0 ? args[indexAt + 1] : null;
  const [specPath, outDir] = indexAt >= 0 ? args.filter((_, i) => i !== indexAt && i !== indexAt + 1) : args;
  if (!specPath || !outDir) {
    console.error('사용: node <skill-dir>/scripts/flow-board.mjs <명세.json> <출력 폴더> [--index <기존 canvas.json>]');
    process.exit(2);
  }
  try {
    const spec = JSON.parse(readFileSync(specPath, 'utf8'));
    const { html, W, H } = buildBoard(spec, path.dirname(path.resolve(specPath)));
    const existing = indexPath ? JSON.parse(readFileSync(indexPath, 'utf8')) : null;
    const index = buildIndex(spec, W, H, existing);
    const project = path.join(outDir, 'project');
    mkdirSync(project, { recursive: true });
    writeFileSync(path.join(project, 'Main.dc.html'), html);
    writeFileSync(path.join(project, 'canvas.json'), `${JSON.stringify(index, null, 1)}\n`);
    console.log(`${path.join(project, 'Main.dc.html')} (${W}x${H}), canvas.json ${existing ? '갱신' : '새로 만듦'}`);
    // 미리보기: 업로드 주소를 로컬 파일로 바꾸고 캔버스 런타임 줄을 빼서 브라우저로 바로 연다(PNG 찍기용)
    const preview = previewHtml(html, spec.localAssets ?? {}, path.dirname(path.resolve(specPath)));
    writeFileSync(path.join(outDir, 'preview.html'), preview);
    console.log(`${path.join(outDir, 'preview.html')} (미리보기, ${W}x${H})`);
  } catch (e) {
    console.error(`flow-board: ${e.message}`);
    process.exit(1);
  }
}
