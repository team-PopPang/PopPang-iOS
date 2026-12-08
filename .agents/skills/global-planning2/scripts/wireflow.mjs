#!/usr/bin/env node
// 모바일 화면 모형을 흐름(화살표)으로 이은 와이어플로우 SVG를 만든다. 테크 스펙의 `## 화면 · 흐름`에 넣는 용도다.
// 명세(JSON) 하나에서 라이트 · 다크 SVG를 같은 배치로 만들어 비교할 수 있다. 화면 밖 글자(화면 이름, 화살표 라벨)는
// HTML의 data-theme 토글을 따라가고, 화면 안 색은 명세의 팔레트(앱의 색 파일 값)를 그대로 쓴다.
//
// 사용: node <skill-dir>/scripts/wireflow.mjs <명세.json> <출력.svg> [--dark]
//   --dark: 팔레트의 dark 값으로 그린다. 보통 `<이름>.svg`와 `<이름>-dark.svg` 두 벌을 만든다.
//
// 명세:
// {
//   "title": "회원가입 화면 모형",            // aria-label
//   "phone": { "w": 270, "h": 600 },        // 화면 크기(기본 270 × 600). 화면마다 "h"로 길게 할 수 있다(스크롤 화면)
//   "gap": 76,                               // 화면 사이 간격(화살표 라벨 자리)
//   "palette": { "light": { "brand": "#4036F5" }, "dark": { "brand": "#5B5FFF" } },  // 기본값을 덮는다(아래 PALETTE)
//   "rows": [                                // 줄마다 화면을 왼쪽부터 놓는다
//     [ { "id": "s1", "label": "S1. 이메일", "items": [ … ],
//         "api": [ { "when": "「다음」", "method": "POST", "path": "/v1/email" } ] }, { "id": "s2", … } ]
//   ],                                       // api: 화면 아래 「사용 API」 상자. [] 이면 "API 없음", 빼면 상자 없음
//   "arrows": [ { "from": "s1", "to": "s2", "label": "다음", "y": 300 } ],  // 같은 줄이면 가로, 다른 줄이면 꺾은선. y는 화면 안 높이
//   "note": "그림 아래 한 줄 설명"
// }
//
// items(화면 위에서 아래로, 좌표는 화면 왼쪽 위 기준. x 기본 16, w 기본 화면 폭 - 32):
//   { "type": "nav", "left": "‹", "title": "회원가입", "steps": ["정보 입력", "인증 코드", "추가 프로필"], "current": 1 }
//   { "type": "heading", "y": 152, "text": "제목", "sub": "설명\n둘째 줄" }
//   { "type": "segment", "y": 206, "title": "회원 유형", "items": ["개인", "기업"], "selected": 0 }
//   { "type": "field", "y": 276, "label": "이메일", "value": "a@b.c", "placeholder": false, "error": "오류 문구",
//     "right": "04:59", "rightColor": "brand", "focus": false, "col": 0, "cols": 2 }      // col/cols로 한 줄에 나란히
//   { "type": "button", "y": 530, "label": "다음", "kind": "primary|secondary|disabled|danger", "col": 0, "cols": 2 }
//   { "type": "check", "x": 26, "y": 712, "on": false, "label": "(필수) 약관", "bold": false }
//   { "type": "chips", "y": 418, "items": ["남성", "여성", "선택안함"], "selected": 0 }
//   { "type": "box", "y": 690, "h": 120 }                          // 묶음 배경(약관, 안내)
//   { "type": "text", "x": 16, "y": 400, "text": "글자", "size": 11, "color": "t3", "weight": "bold", "anchor": "start" }
//   { "type": "map" } · { "type": "sheet", "top": 170 } · { "type": "dim" } · { "type": "popup", "y": 250, "h": 268 }
//   { "type": "image", "src": "bg.jpg", "y": 0, "h": 240 }         // 명세 파일 기준 경로, SVG에 data URI로 넣는다
//   { "type": "rect", "x": 0, "y": 0, "w": 270, "h": 240, "fill": "#000", "opacity": 0.4, "rx": 0 }
//   { "type": "highlight", "x": 40, "y": 520, "w": 60, "h": 22, "label": "바뀌는 곳" }   // 바뀌는 곳 점선 표시
//   { "type": "scrollbar", "y": 130, "h": 120 }                    // 긴 화면 표시
// 색 자리에는 팔레트 이름(brand, danger, t1 …)이나 #RRGGBB를 쓴다.

import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';

const [specPath, outPath, ...rest] = process.argv.slice(2);
if (!specPath || !outPath) {
  console.error('사용: node <skill-dir>/scripts/wireflow.mjs <명세.json> <출력.svg> [--dark]');
  process.exit(2);
}
const DARK = rest.includes('--dark');
const spec = JSON.parse(readFileSync(specPath, 'utf8'));
const specDir = path.dirname(path.resolve(specPath));

// 기본 팔레트: 흔한 iOS 라이트 · 다크 값. 프로젝트 색 파일(예: AppColor.swift)의 값으로 덮어쓴다
const PALETTE = {
  light: {
    bg: '#FFFFFF', elev: '#FFFFFF', frame: '#C9D1D9', t1: '#171717', t2: '#404040', t3: '#737373', tdis: '#D4D4D4',
    brand: '#4036F5', brand50: '#ECF1FF', brandOn50: '#4036F5', danger: '#E7000B', line: '#E5E5E5', fieldLine: '#E5E5E5',
    disBg: '#FAFAFA', noteBg: '#FAFAFA', stepOff: '#E5E5E5', checkOff: '#A1A1A1', handle: '#D4D4D4',
    segLine: '#F5F5F5', segBar: '#171717', map: '#DCE9F2', land: '#EEF1E6', grid: '#C9DBE7', white: '#FFFFFF',
  },
  dark: {
    bg: '#171717', elev: '#262626', frame: '#3A3F45', t1: '#F5F5F5', t2: '#D4D4D4', t3: '#A1A1A1', tdis: '#737373',
    brand: '#5B5FFF', brand50: '#ECF1FF', brandOn50: '#5B5FFF', danger: '#FB2C36', line: '#404040', fieldLine: '#2C2C2C',
    disBg: '#212121', noteBg: '#262626', stepOff: '#404040', checkOff: '#737373', handle: '#525252',
    segLine: '#363636', segBar: '#FFFFFF', map: '#16222C', land: '#1F2A24', grid: '#22313D', white: '#FFFFFF',
  },
};
const P = { ...PALETTE[DARK ? 'dark' : 'light'], ...(spec.palette?.[DARK ? 'dark' : 'light'] ?? {}) };
const col = (c, fallback) => (c == null ? fallback : P[c] ?? c);
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const FONT = "Pretendard, -apple-system, 'Apple SD Gothic Neo', 'Noto Sans KR', sans-serif";
const PW = spec.phone?.w ?? 270;
const PH = spec.phone?.h ?? 600;
const GAP = spec.gap ?? 76;
const TOP = 40;
const sfx = DARK ? '-dark' : '';
const API_ROW = 34;
const API_LINE = 13;
const API_LIMIT = Math.floor((PW - 70) / 6.1); // 경로 한 줄 글자 수(10px 고정폭 기준)

// 사용 API 상자의 줄: 경로가 길면 / 앞에서 두 줄로 나눈다
const apiRows = (api) => (api ?? []).map((a) => {
  const path = a.path ?? '';
  if (path.length <= API_LIMIT) return { ...a, lines: [path] };
  const cut = path.lastIndexOf('/', API_LIMIT);
  return cut > 0 ? { ...a, lines: [path.slice(0, cut), path.slice(cut)] } : { ...a, lines: [path] };
});
const apiHeight = (s) => {
  if (!s.api) return 0;
  const rows = apiRows(s.api);
  return 30 + (rows.length ? rows.reduce((h, r) => h + API_ROW + API_LINE * (r.lines.length - 1), 0) : API_ROW);
};

const out = [];
const T = (x, y, s, size = 12, color = P.t1, weight = 'normal', anchor = 'start', extra = '') =>
  out.push(`<text x="${x}" y="${y}" font-size="${size}" fill="${color}" font-weight="${weight}" text-anchor="${anchor}" ${extra}>${esc(s)}</text>`);
const R = (x, y, w, h, fill, stroke = 'none', rx = 8, sw = 1, extra = '') =>
  out.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>`);
const mime = (f) => ({ '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp', '.svg': 'image/svg+xml' })[path.extname(f).toLowerCase()];
const dataUri = (f) => `data:${mime(f)};base64,${readFileSync(path.resolve(specDir, f)).toString('base64')}`;

// 배치: 줄마다 왼쪽부터, 줄 높이는 그 줄의 가장 긴 화면
const pos = new Map();
let y = TOP;
let maxCols = 0;
for (const row of spec.rows) {
  let rowH = 0;
  row.forEach((s, i) => {
    const h = s.h ?? PH;
    const apiH = apiHeight(s);
    pos.set(s.id, { x: 20 + i * (PW + GAP), y, h, apiH, row: spec.rows.indexOf(row) });
    rowH = Math.max(rowH, h + (apiH ? 16 + apiH : 0));
  });
  maxCols = Math.max(maxCols, row.length);
  y += rowH + 70;
}
const W = 20 + maxCols * (PW + GAP) - GAP + 20;
const H = y - 70 + (spec.note ? 44 : 30);

function screen(s) {
  const { x: X, y: Y, h: SH } = pos.get(s.id);
  const items = s.items ?? [];
  const clip = `clip-${s.id}${sfx}`;
  const xx = (it) => X + (it.x ?? 16);
  const span = (it) => {
    const cols = it.cols ?? 1;
    const full = it.w ?? PW - 32;
    const w = (full - (cols - 1) * 8) / cols;
    return { x: X + (it.x ?? 16) + (it.col ?? 0) * (w + 8), w };
  };
  out.push(`<text class="cap" x="${X}" y="${Y - 14}">${esc(s.label ?? s.id)}</text>`);
  out.push(`<defs><clipPath id="${clip}"><rect x="${X}" y="${Y}" width="${PW}" height="${SH}" rx="30"/></clipPath></defs>`);
  out.push(`<rect x="${X}" y="${Y}" width="${PW}" height="${SH}" rx="30" fill="${col(s.bg, P.bg)}"/>`);
  out.push(`<g clip-path="url(#${clip})">`);
  for (const it of items) {
    switch (it.type) {
      case 'nav': {
        if (it.left) T(X + 16, Y + 62, it.left, 14);
        if (it.title) T(X + PW / 2 + (it.titleOffset ?? 0), Y + 62, it.title, 15, P.t1, 'bold', 'middle');
        const steps = it.steps ?? [];
        const n = steps.length;
        if (n) {
          const step = (PW - 60) / Math.max(1, n - 1);
          steps.forEach((name, i) => {
            const cx = X + 30 + i * step;
            const on = i + 1 <= it.current;
            out.push(`<circle cx="${cx}" cy="${Y + 88}" r="9" fill="${on ? P.brand : P.stepOff}"/>`);
            T(cx, Y + 92, i + 1, 10, on ? '#FFFFFF' : P.t3, 'bold', 'middle');
            if (i < n - 1) R(cx + 12, Y + 87, step - 24, 2, i + 1 < it.current ? P.brand : P.line, 'none', 1);
            T(cx, Y + 112, name, 9.5, i + 1 === it.current ? P.brand : P.t3, i + 1 === it.current ? 'bold' : 'normal', 'middle');
          });
        }
        break;
      }
      case 'heading':
        T(xx(it), Y + it.y, it.text, it.size ?? 17, P.t1, 'bold');
        (it.sub ?? '').split('\n').filter(Boolean).forEach((l, k) => T(xx(it), Y + it.y + 22 + k * 17, l, 11.5, P.t3));
        break;
      case 'segment': {
        let sy = Y + it.y;
        if (it.title) { T(xx(it), sy, it.title, 11.5, P.t2, 'bold'); sy += 8; }
        const h = it.h ?? 38;
        const names = it.items ?? ['A', 'B'];
        const w = (it.w ?? PW - 32) / names.length;
        names.forEach((name, i) => {
          const on = i === (it.selected ?? 0);
          T(xx(it) + w * i + w / 2, sy + h / 2 + 5, name, 13, on ? P.t1 : P.t3, on ? '600' : 'normal', 'middle');
        });
        R(xx(it), sy + h - 1, w * names.length, 1, P.segLine, 'none', 0);
        R(xx(it) + w * (it.selected ?? 0), sy + h - 2, w, 2, P.segBar, 'none', 0);
        break;
      }
      case 'field': {
        const { x, w } = span(it);
        const fy = Y + it.y;
        T(x, fy, it.label, 11.5, P.t2, 'bold');
        const stroke = it.focus ? P.brand : it.error ? P.danger : P.fieldLine;
        R(x, fy + 7, w, it.h ?? 38, col(it.fill, P.bg), stroke, 8, it.focus || it.error ? 1.4 : 1);
        if (it.value != null) T(x + 12, fy + 31, it.value, 12.5, it.placeholder ? P.tdis : P.t1);
        if (it.right) T(x + w - 12, fy + 31, it.right, 12, col(it.rightColor, P.brand), 'bold', 'end');
        if (it.error) T(x, fy + 61, it.error, 10.5, P.danger);
        break;
      }
      case 'button': {
        const { x, w } = span(it);
        const [fill, color, stroke] = {
          primary: [P.brand, '#FFFFFF', 'none'], secondary: [P.brand50, P.brandOn50, 'none'],
          disabled: [P.disBg, P.tdis, P.line], danger: [P.danger, '#FFFFFF', 'none'],
        }[it.kind ?? 'primary'];
        const h = it.h ?? 46;
        R(x, Y + it.y, w, h, fill, stroke, it.rx ?? 8);
        T(x + w / 2, Y + it.y + h / 2 + 5, it.label, 13.5, color, 'bold', 'middle');
        break;
      }
      case 'check': {
        const cx = X + (it.x ?? 26);
        const cy = Y + it.y;
        R(cx, cy - 11, 15, 15, it.on ? P.brand : P.bg, it.on ? 'none' : P.checkOff, 4, 1.3);
        if (it.on) out.push(`<path d="M${cx + 3.5},${cy - 3.5} l3,3 l5,-6" stroke="#fff" stroke-width="2" fill="none"/>`);
        T(cx + 22, cy + 1, it.label, it.size ?? (it.bold ? 12 : 10.5), P.t1, it.bold ? 'bold' : 'normal');
        break;
      }
      case 'chips': {
        const names = it.items ?? [];
        const full = it.w ?? PW - 32;
        const w = (full - (names.length - 1) * 8) / names.length;
        names.forEach((name, i) => {
          const on = i === it.selected;
          R(xx(it) + i * (w + 8), Y + it.y, w, 32, on ? P.brand50 : P.bg, on ? P.brand : P.fieldLine, 16, 1.2);
          T(xx(it) + i * (w + 8) + w / 2, Y + it.y + 21, name, 12, on ? P.brandOn50 : P.t2, on ? 'bold' : 'normal', 'middle');
        });
        break;
      }
      case 'box':
        R(xx(it), Y + it.y, it.w ?? PW - 32, it.h, col(it.fill, P.noteBg), col(it.stroke, P.line), it.rx ?? 10);
        break;
      case 'text':
        T(xx(it), Y + it.y, it.text, it.size ?? 12, col(it.color, P.t1), it.weight ?? 'normal', it.anchor ?? 'start', it.extra ?? '');
        break;
      case 'map':
        R(X, Y, PW, SH, P.map, 'none', 0);
        out.push(`<path d="M${X},${Y + 120} C${X + 80},${Y + 90} ${X + 140},${Y + 170} ${X + PW},${Y + 130} L${X + PW},${Y} L${X},${Y} z" fill="${P.land}"/>`);
        for (let k = 1; k < 6; k++) out.push(`<line x1="${X}" y1="${Y + k * 45}" x2="${X + PW}" y2="${Y + k * 45 + 20}" stroke="${P.grid}" stroke-width="1"/>`);
        out.push(`<path d="M${X + 120},${Y + 190} l10,-24 l10,24 l-10,-7 z" fill="${P.brand}"/>`);
        break;
      case 'sheet':
        out.push(`<path d="M${X},${Y + it.top + 16} q0,-16 16,-16 h${PW - 32} q16,0 16,16 V${Y + SH} H${X} z" fill="${P.bg}"/>`);
        R(X + PW / 2 - 18, Y + it.top + 8, 36, 4, P.handle, 'none', 2);
        break;
      case 'dim':
        R(X, Y, PW, SH, '#000', 'none', 0, 1, `opacity="${it.opacity ?? 0.45}"`);
        break;
      case 'popup':
        R(X + 18, Y + it.y, PW - 36, it.h, P.elev, 'none', 14);
        break;
      case 'image':
        out.push(`<image href="${dataUri(it.src)}" x="${X + (it.x ?? 0)}" y="${Y + (it.y ?? 0)}" width="${it.w ?? PW}" height="${it.h}" preserveAspectRatio="${it.fit ?? 'none'}"/>`);
        break;
      case 'rect':
        R(X + (it.x ?? 0), Y + (it.y ?? 0), it.w ?? PW, it.h, col(it.fill, P.bg), col(it.stroke, 'none'), it.rx ?? 0, it.sw ?? 1,
          it.opacity != null ? `opacity="${it.opacity}"` : '');
        break;
      case 'highlight':
        R(X + it.x, Y + it.y, it.w, it.h, 'none', P.brand, 6, 1.4, 'stroke-dasharray="3 2"');
        if (it.label) T(X + it.x + it.w / 2, Y + it.y + it.h + 14, it.label, 9.5, P.brand, 'bold', 'middle');
        break;
      case 'scrollbar':
        R(X + PW - 7, Y + it.y, 3, it.h, P.handle, 'none', 1.5);
        break;
      default:
        console.error(`${s.id}: 모르는 type "${it.type}"`);
        process.exit(1);
    }
  }
  out.push('</g>');
  out.push(`<rect x="${X}" y="${Y}" width="${PW}" height="${SH}" rx="30" fill="none" stroke="${P.frame}" stroke-width="2"/>`);
  if (s.status !== false) T(X + 16, Y + 26, '9:41', 11, col(s.statusColor, P.t1), 'bold');
  if (s.api) apiBox(s, X, Y + SH + 16);
}

// 화면에서 부르는 API: 언제(버튼 · 시점) + 메서드 배지 + 경로
function apiBox(s, X, Y) {
  const rows = apiRows(s.api);
  out.push(`<rect class="apibox" x="${X}" y="${Y}" width="${PW}" height="${apiHeight(s)}" rx="10"/>`);
  out.push(`<text class="apih" x="${X + 12}" y="${Y + 20}">${esc(s.apiTitle ?? '사용 API')}</text>`);
  if (!rows.length) out.push(`<text class="apit" x="${X + 12}" y="${Y + 44}">${esc(s.apiEmpty ?? 'API 없음')}</text>`);
  let yy = Y + 30;
  for (const r of rows) {
    const method = String(r.method ?? 'GET').toUpperCase();
    const bw = method.length * 7 + 10;
    out.push(`<text class="apit" x="${X + 12}" y="${yy + 12}">${esc(r.when ?? '')}</text>`);
    out.push(`<rect class="m-${method.toLowerCase()}" x="${X + 12}" y="${yy + 17}" width="${bw}" height="14" rx="3"/>`);
    out.push(`<text class="apim" x="${X + 17}" y="${yy + 28}">${esc(method)}</text>`);
    r.lines.forEach((l, k) => out.push(`<text class="apip" x="${X + 18 + bw}" y="${yy + 28 + k * API_LINE}">${esc(l)}</text>`));
    yy += API_ROW + API_LINE * (r.lines.length - 1);
  }
}

for (const row of spec.rows) row.forEach(screen);

for (const a of spec.arrows ?? []) {
  const f = pos.get(a.from);
  const t = pos.get(a.to);
  if (!f || !t) { console.error(`화살표 ${a.from} → ${a.to}: 없는 id`); process.exit(1); }
  const label = (a.label ?? '').split('\n').filter(Boolean);
  if (f.row === t.row) {
    const ay = f.y + (a.y ?? 300);
    out.push(`<line class="ar" x1="${f.x + PW + 4}" y1="${ay}" x2="${t.x - 4}" y2="${ay}" marker-end="url(#wf-arrow${sfx})"/>`);
    label.forEach((l, k) => out.push(`<text class="al" x="${(f.x + PW + t.x) / 2}" y="${ay - 8 - (label.length - 1 - k) * 14}" text-anchor="middle">${esc(l)}</text>`));
  } else {
    const midY = t.y - 40;
    const fromY = f.y + f.h + (f.apiH ? 16 + f.apiH : 0);
    out.push(`<path class="ar" d="M${f.x + PW / 2},${fromY + 6} V${midY} H${t.x + PW / 2} V${t.y - 30}" marker-end="url(#wf-arrow${sfx})"/>`);
    label.forEach((l, k) => out.push(`<text class="al" x="${f.x + PW / 2 + 8}" y="${fromY + 30 + k * 14}">${esc(l)}</text>`));
  }
}
if (spec.note) out.push(`<text class="note" x="20" y="${H - 14}">${esc(spec.note)}</text>`);

const svg = [
  `<svg xmlns="http://www.w3.org/2000/svg" class="wf-svg" viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc((spec.title ?? '와이어플로우') + (DARK ? ' (다크)' : ''))}" font-family="${FONT}">`,
  '<style>svg.wf-svg .cap{fill:#1b2430;font-size:14px;font-weight:700}svg.wf-svg .al,svg.wf-svg .note{fill:#5d6b78;font-size:11.5px}svg.wf-svg .ar{stroke:#8a96a3;stroke-width:1.6;fill:none}'
    + 'svg.wf-svg .apibox{fill:#f6f8fa;stroke:#d0d7de;stroke-width:1}svg.wf-svg .apih{fill:#1b2430;font-size:11.5px;font-weight:700}svg.wf-svg .apit{fill:#5d6b78;font-size:10.5px}'
    + 'svg.wf-svg .apip{fill:#1b2430;font-size:10px;font-family:ui-monospace,SFMono-Regular,Menlo,monospace}svg.wf-svg .apim{fill:#ffffff;font-size:9px;font-weight:700;font-family:ui-monospace,SFMono-Regular,Menlo,monospace}'
    + 'svg.wf-svg .m-get{fill:#1a7f37}svg.wf-svg .m-post{fill:#0969da}svg.wf-svg .m-put{fill:#bc4c00}svg.wf-svg .m-patch{fill:#8250df}svg.wf-svg .m-delete{fill:#cf222e}'
    + '@media (prefers-color-scheme: dark){:root:not([data-theme="light"]) svg.wf-svg .apibox{fill:#161b22;stroke:#30363d}:root:not([data-theme="light"]) svg.wf-svg .apih,:root:not([data-theme="light"]) svg.wf-svg .apip{fill:#e4e9ee}:root:not([data-theme="light"]) svg.wf-svg .apit{fill:#98a6b3}}'
    + ':root[data-theme="dark"] svg.wf-svg .apibox{fill:#161b22;stroke:#30363d}:root[data-theme="dark"] svg.wf-svg .apih,:root[data-theme="dark"] svg.wf-svg .apip{fill:#e4e9ee}:root[data-theme="dark"] svg.wf-svg .apit{fill:#98a6b3}'
    + '@media (prefers-color-scheme: dark){:root:not([data-theme="light"]) svg.wf-svg .cap{fill:#e4e9ee}:root:not([data-theme="light"]) svg.wf-svg .al,:root:not([data-theme="light"]) svg.wf-svg .note{fill:#98a6b3}}'
    + ':root[data-theme="dark"] svg.wf-svg .cap{fill:#e4e9ee}:root[data-theme="dark"] svg.wf-svg .al,:root[data-theme="dark"] svg.wf-svg .note{fill:#98a6b3}</style>',
  `<defs><marker id="wf-arrow${sfx}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8a96a3"/></marker></defs>`,
  ...out,
  '</svg>',
].join('\n');
writeFileSync(outPath, svg + '\n');
console.error(`${outPath} (${W}x${H}${DARK ? ', 다크' : ''})`);
