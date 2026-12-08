#!/usr/bin/env node
// 레이어별 추가 · 변경 · 삭제 · 그대로 쓴 타입을 블록 그림(SVG)과 텍스트 그림으로 만든다.
// 같은 명세에서 두 그림이 나오므로 md(텍스트)와 HTML · 아티팩트(SVG)의 내용이 어긋나지 않는다.
// global-technical-writing의 같은 이름 스크립트에서 가져왔다. 색 변수를 svg.arch-svg 안으로 가둬
// HTML에 그대로 넣어도 페이지 변수를 덮지 않고, 페이지의 data-theme 토글을 따라간다.
//
// 사용: node <skill-dir>/scripts/arch-diagram.mjs <명세.json> <출력.svg> [--text]
//   --text: 텍스트 그림도 표준 출력으로 낸다. md의 ```text 블록에 그대로 붙인다.
//
// 명세:
// {
//   "title": "마이페이지 구현 아키텍처 변경",          // 그림 설명(aria-label)
//   "plan": false,                                     // 구현 전 안이면 true. 범례에 "(안)"을 붙인다
//   "layers": [
//     { "name": "Presentation", "sub": "",            // sub: 레이어 아래 작은 글씨(예: UseCase)
//       "boxes": [
//         { "id": "mypage", "kind": "add", "name": "MyPage",
//           "lines": ["View · ViewController · ViewModel", "- 지운 멤버는 앞에 '- '"] }
//       ] }
//   ],
//   "arrows": [ { "from": "menu", "to": "mypage", "label": "이동" } ]
// }
// kind: add(+ 추가), mod(~ 변경), del(- 삭제), same(그대로 씀)

import { readFileSync, writeFileSync } from 'node:fs';

const [specPath, outPath, ...rest] = process.argv.slice(2);
if (!specPath || !outPath) {
  console.error('사용: node <skill-dir>/scripts/arch-diagram.mjs <명세.json> <출력.svg> [--text]');
  process.exit(2);
}
const spec = JSON.parse(readFileSync(specPath, 'utf8'));
const KINDS = { add: '+', mod: '~', del: '-', same: '' };

const errors = [];
const ids = new Set();
for (const layer of spec.layers ?? []) {
  for (const b of layer.boxes ?? []) {
    if (!(b.kind in KINDS)) errors.push(`${b.name}: kind는 add · mod · del · same 중 하나여야 한다`);
    if (b.id) ids.add(b.id);
  }
}
for (const a of spec.arrows ?? []) {
  if (!ids.has(a.from) || !ids.has(a.to)) errors.push(`화살표 ${a.from} → ${a.to}: 없는 id`);
}
if (!spec.layers?.length) errors.push('layers가 비어 있다');
if (errors.length) {
  console.error(errors.join('\n'));
  process.exit(1);
}

// 글자 폭 어림: 한글 · 전각은 12px, 나머지는 7px (12px 글꼴 기준)
const textWidth = (s, bold = false) =>
  [...s].reduce((w, ch) => w + (/[ᄀ-ᇿ　-鿿가-힯＀-￯]/u.test(ch) ? 12 : 7), 0) * (bold ? 1.08 : 1);
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

const W = 980, PAD = 14, GAP = 28, LINE_H = 17, TOP = 10;
// 레이어 이름 칸 폭: 가장 긴 레이어 이름에 맞춘다
const LABEL_W = Math.max(132, ...spec.layers.map((l) => Math.max(textWidth(l.name, true), textWidth(l.sub ?? '')) + 36));
const boxPos = new Map();
let y = TOP;
const bands = [];
const boxes = [];
for (const layer of spec.layers) {
  const bandTop = y;
  let x = LABEL_W, rowTop = y + PAD, rowH = 0;
  const list = layer.boxes ?? [];
  if (!list.length) rowH = 28;
  for (const b of list) {
    const title = `${KINDS[b.kind] ? KINDS[b.kind] + ' ' : ''}${b.name}`;
    const lines = b.lines ?? [];
    const w = Math.min(W - LABEL_W - PAD, Math.max(150, ...[textWidth(title, true), ...lines.map((l) => textWidth(l))].map((v) => v + 24)));
    const h = 28 + lines.length * LINE_H + 8;
    if (x + w > W - PAD) {
      x = LABEL_W;
      rowTop += rowH + GAP;
      rowH = 0;
    }
    boxes.push({ ...b, x, y: rowTop, w, h, title, lines });
    if (b.id) boxPos.set(b.id, { x, y: rowTop, w, h });
    x += w + GAP;
    rowH = Math.max(rowH, h);
  }
  y = rowTop + rowH + PAD;
  bands.push({ name: layer.name, sub: layer.sub ?? '', top: bandTop, h: y - bandTop, empty: !list.length });
  y += 8;
}
const legendY = y + 6;
const H = legendY + 30;

const svg = [];
svg.push(`<svg xmlns="http://www.w3.org/2000/svg" class="arch-svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(spec.title ?? '아키텍처 변경')}" font-family="-apple-system, 'Apple SD Gothic Neo', 'Noto Sans KR', 'Malgun Gothic', sans-serif">`);
svg.push(`<style>
svg.arch-svg{--a-bg:#ffffff;--a-band:#f1f4f7;--a-fg:#1b2430;--a-muted:#5d6b78;--a-add:#1f9d55;--a-add-bg:#e8f6ee;--a-mod:#d9730d;--a-mod-bg:#fdf0e3;--a-del:#d93636;--a-del-bg:#fdecec;--a-same:#8a96a3;--a-box:#ffffff}
@media (prefers-color-scheme: dark){:root:not([data-theme="light"]) svg.arch-svg,svg.arch-svg:root{--a-bg:#12171d;--a-band:#1b232c;--a-fg:#e4e9ee;--a-muted:#98a6b3;--a-add:#4cc38a;--a-add-bg:#15302a;--a-mod:#f0a050;--a-mod-bg:#33261a;--a-del:#f07070;--a-del-bg:#3a1d1f;--a-same:#7d8995;--a-box:#151c23}}
:root[data-theme="dark"] svg.arch-svg{--a-bg:#12171d;--a-band:#1b232c;--a-fg:#e4e9ee;--a-muted:#98a6b3;--a-add:#4cc38a;--a-add-bg:#15302a;--a-mod:#f0a050;--a-mod-bg:#33261a;--a-del:#f07070;--a-del-bg:#3a1d1f;--a-same:#7d8995;--a-box:#151c23}
svg.arch-svg .bg{fill:var(--a-bg)}svg.arch-svg .band{fill:var(--a-band)}svg.arch-svg .lay{font-size:12px;font-weight:700;fill:var(--a-fg)}svg.arch-svg .sub{font-size:11px;fill:var(--a-muted)}
svg.arch-svg .t{font-size:12.5px;font-weight:700;fill:var(--a-fg)}svg.arch-svg .l{font-size:11.5px;fill:var(--a-muted)}svg.arch-svg .ld{font-size:11.5px;fill:var(--a-del);text-decoration:line-through}
svg.arch-svg .add{fill:var(--a-add-bg);stroke:var(--a-add);stroke-width:1.8}svg.arch-svg .mod{fill:var(--a-mod-bg);stroke:var(--a-mod);stroke-width:1.8}
svg.arch-svg .del{fill:var(--a-del-bg);stroke:var(--a-del);stroke-width:1.8;stroke-dasharray:6 4}svg.arch-svg .same{fill:var(--a-box);stroke:var(--a-same);stroke-width:1.2;stroke-dasharray:5 4}
svg.arch-svg .s-add{fill:var(--a-add)}svg.arch-svg .s-mod{fill:var(--a-mod)}svg.arch-svg .s-del{fill:var(--a-del)}svg.arch-svg .ar{fill:none;stroke:var(--a-muted);stroke-width:1.4}svg.arch-svg .ah{fill:var(--a-muted)}svg.arch-svg .al{font-size:10.5px;fill:var(--a-muted)}svg.arch-svg .alb{fill:var(--a-band);opacity:.92}
</style>`);
svg.push(`<defs><marker id="ah" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" class="ah"/></marker></defs>`);
svg.push(`<rect class="bg" x="0" y="0" width="${W}" height="${H}"/>`);
for (const b of bands) {
  svg.push(`<rect class="band" x="6" y="${b.top}" width="${W - 12}" height="${b.h}" rx="8"/>`);
  svg.push(`<text class="lay" x="18" y="${b.top + 24}">${esc(b.name)}</text>`);
  if (b.sub) svg.push(`<text class="sub" x="18" y="${b.top + 40}">${esc(b.sub)}</text>`);
  if (b.empty) svg.push(`<text class="l" x="${LABEL_W}" y="${b.top + 26}">바뀌지 않음</text>`);
}
// 같은 두 상자를 잇는 화살표가 여럿이면 옆으로 벌려 겹치지 않게 한다. 라벨 뒤에는 바탕색 상자를 깐다.
const pairKey = (a) => [a.from, a.to].sort().join('|');
const pairCount = new Map();
for (const a of spec.arrows ?? []) pairCount.set(pairKey(a), (pairCount.get(pairKey(a)) ?? 0) + 1);
const pairSeen = new Map();
const labels = [];
let gutterUsed = 0;
// 선분이 출발 · 도착 상자 말고 다른 상자를 지나가는지 본다(선 위 점을 촘촘히 찍어 확인)
const crossesOther = (x1, y1, x2, y2, from, to) => {
  for (const [id, r] of boxPos) {
    if (id === from || id === to) continue;
    for (let k = 1; k < 40; k++) {
      const px = x1 + ((x2 - x1) * k) / 40, py = y1 + ((y2 - y1) * k) / 40;
      if (px > r.x - 2 && px < r.x + r.w + 2 && py > r.y - 2 && py < r.y + r.h + 2) return true;
    }
  }
  return false;
};
for (const a of spec.arrows ?? []) {
  const f = boxPos.get(a.from), t = boxPos.get(a.to);
  const key = pairKey(a);
  const idx = pairSeen.get(key) ?? 0;
  pairSeen.set(key, idx + 1);
  const shift = (idx - (pairCount.get(key) - 1) / 2) * 18;
  let x1 = f.x + f.w / 2 + shift, y1 = f.y + f.h, x2 = t.x + t.w / 2 + shift, y2 = t.y;
  if (t.y + t.h <= f.y) { y1 = f.y; y2 = t.y + t.h; }
  else if (Math.abs(t.y - f.y) < 4) {
    x1 = f.x + (t.x > f.x ? f.w : 0); x2 = t.x + (t.x > f.x ? 0 : t.w);
    y1 = f.y + f.h / 2 + shift; y2 = t.y + t.h / 2 + shift;
    // 상자 사이가 좁아 라벨을 선 위에 두면 옆 상자 글자를 덮는다. 두 상자 위 여백에 둔다.
    svg.push(`<path class="ar" d="M${x1},${y1} L${x2},${y2}" marker-end="url(#ah)"/>`);
    if (a.label) {
      const lw = textWidth(a.label) * 0.9 + 8;
      const lx = Math.max(LABEL_W, (x1 + x2) / 2 - lw / 2 + 4), ly = Math.min(f.y, t.y) - 2;
      labels.push(`<rect class="alb" x="${lx - 4}" y="${ly - 11}" width="${lw}" height="13" rx="3"/><text class="al" x="${lx}" y="${ly}">${esc(a.label)}</text>`);
    }
    continue;
  }
  const lw = a.label ? textWidth(a.label) * 0.9 + 8 : 0;
  const pushLabel = (lx, ly) => {
    if (a.label) labels.push(`<rect class="alb" x="${lx - 4}" y="${ly - 11}" width="${lw}" height="15" rx="3"/><text class="al" x="${lx}" y="${ly}">${esc(a.label)}</text>`);
  };
  if (crossesOther(x1, y1, x2, y2, a.from, a.to)) {
    // 다른 상자를 가로지르면 왼쪽 여백 길로 돌아간다
    const gx = LABEL_W - 10 - gutterUsed * 12;
    gutterUsed += 1;
    const fy = f.y + f.h / 2, ty = t.y + t.h / 2;
    // 출발 상자 왼쪽에 다른 상자가 있으면 옆으로 나가면 그 상자를 지난다. 먼저 위(또는 아래) 여백으로 나간다.
    const leftBlocked = [...boxPos].some(([id, r]) => id !== a.from && Math.abs(r.y - f.y) < 4 && r.x < f.x);
    const d = leftBlocked
      ? (() => { const up = t.y < f.y; const ey = up ? f.y - 7 - gutterUsed * 2 : f.y + f.h + 7 + gutterUsed * 2;
          return `M${f.x + 16},${up ? f.y : f.y + f.h} V${ey} H${gx} V${ty} H${t.x}`; })()
      : `M${f.x},${fy} H${gx} V${ty} H${t.x}`;
    svg.push(`<path class="ar" d="${d}" marker-end="url(#ah)"/>`);
    pushLabel(gx - lw - 2, (fy + ty) / 2 + 4);
    continue;
  }
  svg.push(`<path class="ar" d="M${x1},${y1} L${x2},${y2}" marker-end="url(#ah)"/>`);
  pushLabel((x1 + x2) / 2 + 6, (y1 + y2) / 2 + 4);
}
for (const b of boxes) {
  svg.push(`<rect class="${b.kind}" x="${b.x}" y="${b.y}" width="${b.w}" height="${b.h}" rx="6"/>`);
  const sign = KINDS[b.kind] ? `<tspan class="s-${b.kind}">${KINDS[b.kind]} </tspan>` : '';
  const nameCls = b.kind === 'del' ? ' text-decoration="line-through"' : '';
  svg.push(`<text class="t" x="${b.x + 12}" y="${b.y + 20}"${nameCls}>${sign}${esc(b.name)}</text>`);
  b.lines.forEach((l, i) => {
    const deleted = l.startsWith('- ');
    svg.push(`<text class="${deleted ? 'ld' : 'l'}" x="${b.x + 12}" y="${b.y + 38 + i * LINE_H}">${esc(deleted ? l.slice(2) : l)}</text>`);
  });
}
svg.push(...labels);
const legend = [
  ['add', '+ 추가'], ['mod', '~ 변경'], ['del', '- 삭제'], ['same', '그대로 씀'],
];
let lx = 18;
svg.push(`<text class="lay" x="${lx}" y="${legendY + 16}">범례${spec.plan ? ' (안)' : ''}</text>`);
lx += 64;
for (const [k, label] of legend) {
  svg.push(`<rect class="${k}" x="${lx}" y="${legendY + 4}" width="18" height="14" rx="3"/>`);
  svg.push(`<text class="l" x="${lx + 24}" y="${legendY + 16}">${label}</text>`);
  lx += 24 + textWidth(label) + 22;
}
svg.push(`<text class="l" x="${lx}" y="${legendY + 16}">화살표: 부르는 방향 · 채택 · 주입</text>`);
svg.push('</svg>');
writeFileSync(outPath, svg.join('\n') + '\n');

if (rest.includes('--text')) {
  const out = [`범례${spec.plan ? ' (안)' : ''}: + 추가   ~ 변경   - 삭제   (그대로) 바꾸지 않고 씀   지운 멤버는 [-…-]`, ''];
  // 고정폭 글꼴에서 한글 · 전각은 2칸을 차지한다
  const cols = (str) => [...str].reduce((n, ch) => n + (/[ᄀ-ᇿ　-鿿가-힯＀-￯]/u.test(ch) ? 2 : 1), 0);
  const padTo = (str, n) => str + ' '.repeat(Math.max(0, n - cols(str)));
  const pad = Math.max(...spec.layers.map((l) => cols(`${l.name}${l.sub ? ' ' + l.sub : ''}`))) + 2;
  for (const layer of spec.layers) {
    const head = `${layer.name}${layer.sub ? ' ' + layer.sub : ''}`;
    const list = layer.boxes ?? [];
    if (!list.length) out.push(`${padTo(head, pad)}바뀌지 않음`);
    list.forEach((b, i) => {
      const sign = KINDS[b.kind] ? KINDS[b.kind] : '(그대로)';
      const body = (b.lines ?? []).map((l) => (l.startsWith('- ') ? `[-${l.slice(2)}-]` : l)).join(' · ');
      out.push(`${padTo(i ? '' : head, pad)}${sign} ${b.name}${body ? '  ' + body : ''}`);
    });
  }
  if (spec.arrows?.length) {
    const names = new Map(spec.layers.flatMap((l) => l.boxes ?? []).map((b) => [b.id, b.name]));
    out.push('', '흐름: ' + spec.arrows.map((a) => `${names.get(a.from)} → ${names.get(a.to)}${a.label ? `(${a.label})` : ''}`).join(', '));
  }
  console.log(out.join('\n'));
}
console.error(`${outPath} (${W}x${H})`);
