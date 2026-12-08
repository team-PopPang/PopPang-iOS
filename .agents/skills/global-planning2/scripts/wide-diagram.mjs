#!/usr/bin/env node
// 본문 폭을 다 쓰는 가로 그림(SVG)과 같은 내용의 텍스트 그림을 만든다.
// 한눈에 보기의 카드(520 × 330) 사이나 본문 절 안에 넣고, 그림 아래에 글로 부연 설명을 붙인다.
//
// 사용: node <skill-dir>/scripts/wide-diagram.mjs <flow|compare|timeline|mindmap|relation> <입력.json> <출력.svg> [--text]
//   flow: 단계를 왼쪽에서 오른쪽으로 잇는다. 단계 사이 화살표 라벨(edges)과 갈라지는 실패 상자(branches)를 둘 수 있다.
//   compare: 줄(rows)마다 같은 열(columns)의 값을 나란히 둔다. 두 플랫폼, 바뀌기 전과 뒤를 비교할 때 쓴다.
//   timeline: 시각이나 순서가 있는 사건을 가로선 위에 같은 간격으로 놓는다.
//   relation: 손그림처럼 주체(nodes)를 격자 자리에 놓고 번호 붙은 화살표(links)로 잇는다. 화살표 위에 보내는 값을 적는다.
//   mindmap: 가운데 주제에서 왼쪽 · 오른쪽 가지(branches)로 갈라지고, 가지마다 항목(items)을 단다.
//   --text: 텍스트 그림을 표준 출력으로 낸다. Markdown에서 SVG 바로 다음 ```text 블록에 넣는다.
// 예시 입력은 <skill-dir>/assets/wide-diagrams/에 있다.

import { readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { tones, colors, escape, wrap } from './spec-diagram.mjs';

const WIDTH = 1040;
const MARGIN = 20;
const MIN_BOX = 150;

function check(condition, message) {
  if (!condition) throw new Error(message);
}

function string(value, label) {
  check(typeof value === 'string' && value.trim(), `문구가 비어 있어요 (${label})`);
  return value;
}

function list(value, label, min = 1) {
  check(Array.isArray(value) && value.length >= min, `${label}에 항목을 ${min}개 이상 넣어 주세요.`);
  return value;
}

function tone(value = 'domain', label = 'tone') {
  check(Object.hasOwn(tones, value), `알 수 없는 색상 역할이에요 (${label}: ${value}). ${Object.keys(tones).join(' · ')} 중에서 골라요.`);
  return tones[value];
}

const number = (index) => (index < 20 ? String.fromCodePoint(0x2460 + index) : `${index + 1}.`);

function text(x, y, value, { size = 12.5, fill = colors.fg, bold = false, anchor = 'start' } = {}) {
  return `<text x="${x}" y="${y}" text-anchor="${anchor}" fill="${fill}" font-size="${size}" font-weight="${bold ? 700 : 400}">${escape(value)}</text>`;
}

function lines(values, x, top, { size, gap, ...rest }) {
  return values.map((value, row) => text(x, top + row * gap, value, { size, ...rest }));
}

function svg(title, width, height, elements) {
  return [
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${Math.ceil(height)}" role="img" aria-label="${escape(title)}" font-family="Pretendard, -apple-system, Apple SD Gothic Neo, Noto Sans KR, sans-serif">`,
    `<defs><marker id="wd-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path fill="${colors.muted}" d="M0,0 L10,5 L0,10 z"/></marker></defs>`,
    `<rect width="${width}" height="${Math.ceil(height)}" fill="${colors.bg}"/>`,
    ...elements,
    '</svg>',
    '',
  ].join('\n');
}

function arrow(x1, y1, x2, y2, dashed = false) {
  return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${colors.muted}" stroke-width="1.5"${dashed ? ' stroke-dasharray="5 3"' : ''} marker-end="url(#wd-arrow)"/>`;
}

// 머리띠 색이 있는 상자. 머리에는 흰 글자, 몸에는 보조 글자를 둔다.
function headedBox(x, y, width, height, fill, heads, bodies, headHeight) {
  return [
    `<rect x="${x}" y="${y}" width="${width}" height="${height}" rx="8" fill="${colors.bg}" stroke="${fill}" stroke-width="1.5"/>`,
    `<path d="M${x},${y + 8} a8,8 0 0 1 8,-8 h${width - 16} a8,8 0 0 1 8,8 v${headHeight - 8} h-${width} z" fill="${fill}"/>`,
    ...lines(heads, x + width / 2, y + 21, { size: 13, gap: 17, fill: '#ffffff', bold: true, anchor: 'middle' }),
    ...lines(bodies, x + width / 2, y + headHeight + 20, { size: 11.5, gap: 15, fill: colors.muted, anchor: 'middle' }),
  ];
}

function sourceLines(spec, width, y, elements, outline) {
  if (!spec.source) return y;
  outline.push('', `기준: ${spec.source}`);
  for (const value of wrap(`기준: ${spec.source}`, width - 2 * MARGIN, 11)) {
    elements.push(text(MARGIN, y, value, { size: 11, fill: colors.muted }));
    y += 15;
  }
  return y;
}

function renderFlow(spec) {
  const title = string(spec.title, 'title');
  const steps = list(spec.steps, 'steps', 2);
  const edges = spec.edges ?? [];
  check(Array.isArray(edges) && edges.length <= steps.length - 1, `edges는 단계 사이 라벨이라 ${steps.length - 1}개까지예요.`);
  const gap = edges.some(Boolean) ? 112 : 48;
  const width = Math.max(WIDTH, steps.length * MIN_BOX + (steps.length - 1) * gap + 2 * MARGIN);
  const boxWidth = (width - 2 * MARGIN - (steps.length - 1) * gap) / steps.length;
  const outline = [title, ''];

  const boxes = steps.map((step, index) => {
    const label = string(step.label, `steps[${index}].label`);
    return {
      fill: tone(step.tone, `steps[${index}]`),
      heads: wrap(`${number(index)} ${label}`, boxWidth - 20, 13),
      bodies: wrap(step.detail ?? '', boxWidth - 20, 11.5),
      label,
      detail: step.detail,
    };
  });
  const edgeLabels = steps.slice(1).map((_, index) => wrap(edges[index] ?? '', gap - 12, 11));
  const headHeight = Math.max(...boxes.map(({ heads }) => 14 + heads.length * 17));
  const bodyHeight = Math.max(...boxes.map(({ bodies }) => (bodies.length ? 14 + bodies.length * 15 : 0)));
  const boxHeight = headHeight + bodyHeight;
  const top = 16;
  const middle = top + boxHeight / 2;
  const elements = [];

  boxes.forEach((box, index) => {
    const x = MARGIN + index * (boxWidth + gap);
    box.x = x;
    elements.push(...headedBox(x, top, boxWidth, boxHeight, box.fill, box.heads, box.bodies, headHeight));
    outline.push(`${index + 1}. ${box.label}${box.detail ? ` (${box.detail})` : ''}`);
    if (index === boxes.length - 1) return;
    const x1 = x + boxWidth + 4;
    const x2 = x + boxWidth + gap - 4;
    elements.push(arrow(x1, middle, x2, middle));
    const labels = edgeLabels[index];
    elements.push(...lines(labels, (x1 + x2) / 2, middle - 8 - (labels.length - 1) * 14, { size: 11, gap: 14, fill: colors.muted, anchor: 'middle' }));
    if (edges[index]) outline.push(`   → ${edges[index]}`);
  });

  let y = top + boxHeight;
  const branches = spec.branches ?? [];
  check(Array.isArray(branches), 'branches는 배열이에요.');
  if (branches.length) {
    const rows = [];
    let rowTop = y + 34;
    for (const [index, branch] of branches.entries()) {
      const from = boxes[branch.from - 1];
      check(from, `branches[${index}].from은 1~${boxes.length} 사이 단계 번호예요.`);
      const label = string(branch.label, `branches[${index}].label`);
      const branchWidth = Math.min(Math.max(boxWidth * 1.6, 260), width - 2 * MARGIN);
      const center = from.x + boxWidth / 2;
      const x = Math.min(Math.max(MARGIN, center - branchWidth / 2), width - MARGIN - branchWidth);
      let row = rows.findIndex((right) => right + 16 <= x);
      if (row < 0) row = rows.push(-Infinity) - 1;
      rows[row] = x + branchWidth;
      const labelLines = wrap(label, branchWidth - 24, 12);
      const notes = wrap(branch.note ?? '', branchWidth - 24, 11);
      const height = 24 + (labelLines.length + notes.length) * 15;
      branch.layout = { x, row, center, branchWidth, labelLines, notes, height, label };
      outline.push(`${number(branch.from - 1)}에서 갈라짐: ${label}${branch.note ? ` — ${branch.note}` : ''}`);
    }
    const rowHeights = rows.map((_, row) => Math.max(...branches.filter((b) => b.layout.row === row).map((b) => b.layout.height)));
    for (const branch of branches) {
      const { x, row, center, branchWidth, labelLines, notes, height } = branch.layout;
      const boxTop = rowTop + rowHeights.slice(0, row).reduce((sum, h) => sum + h + 14, 0);
      elements.push(arrow(center, y + 4, center, boxTop - 4, true));
      elements.push(`<rect x="${x}" y="${boxTop}" width="${branchWidth}" height="${height}" rx="8" fill="none" stroke="${colors.fail}" stroke-width="1.5" stroke-dasharray="5 3"/>`);
      elements.push(...lines(labelLines, x + 12, boxTop + 20, { size: 12, gap: 15, fill: colors.fail, bold: true }));
      elements.push(...lines(notes, x + 12, boxTop + 22 + labelLines.length * 15, { size: 11, gap: 15, fill: colors.muted }));
      delete branch.layout;
    }
    y = rowTop + rowHeights.reduce((sum, h) => sum + h + 14, 0) - 14;
  }
  y = sourceLines(spec, width, y + 24, elements, outline);
  return { svg: svg(title, width, y + 6, elements), text: outline.join('\n') };
}

function renderCompare(spec) {
  const title = string(spec.title, 'title');
  const columns = list(spec.columns, 'columns');
  const rows = list(spec.rows, 'rows');
  const flow = spec.arrows === true;
  const labelWidth = 150;
  const gap = flow ? 30 : 12;
  const width = Math.max(WIDTH, 2 * MARGIN + labelWidth + columns.length * (MIN_BOX + gap));
  const cellWidth = (width - 2 * MARGIN - labelWidth - columns.length * gap) / columns.length;
  const left = MARGIN + labelWidth + gap;
  const elements = [];
  const outline = [title, '', `열: ${columns.map((c, n) => string(c, `columns[${n}]`)).join(' · ')}`, ''];

  const headers = columns.map((column) => wrap(column, cellWidth - 12, 12));
  const headerHeight = 10 + Math.max(...headers.map((h) => h.length)) * 15;
  headers.forEach((values, n) => elements.push(...lines(values, left + n * (cellWidth + gap) + cellWidth / 2, 26, { size: 12, gap: 15, fill: colors.muted, bold: true, anchor: 'middle' })));

  let y = 16 + headerHeight + 8;
  rows.forEach((row, index) => {
    const label = string(row.label, `rows[${index}].label`);
    const cells = list(row.cells, `rows[${index}].cells`);
    check(cells.length === columns.length, `rows[${index}].cells는 열 수와 같은 ${columns.length}개여야 해요.`);
    const fill = tone(row.tone, `rows[${index}]`);
    const parsed = cells.map((cell, n) => {
      const value = typeof cell === 'string' ? { text: cell } : cell;
      string(value?.text, `rows[${index}].cells[${n}].text`);
      check(value.mark === undefined || value.mark === 'diff', `rows[${index}].cells[${n}].mark는 diff 또는 생략이에요.`);
      return { ...value, main: wrap(value.text, cellWidth - 20, 12.5), notes: wrap(value.note ?? '', cellWidth - 20, 11) };
    });
    const labelLines = wrap(label, labelWidth - 20, 13);
    const detailLines = wrap(row.detail ?? '', labelWidth - 20, 11);
    const height = Math.max(
      20 + labelLines.length * 17 + detailLines.length * 14,
      ...parsed.map(({ main, notes }) => 22 + main.length * 16 + notes.length * 14),
    );
    elements.push(`<rect x="${MARGIN}" y="${y}" width="${labelWidth}" height="${height}" rx="8" fill="${fill}"/>`);
    const labelTop = y + height / 2 - ((labelLines.length * 17 + detailLines.length * 14) / 2) + 13;
    elements.push(...lines(labelLines, MARGIN + labelWidth / 2, labelTop, { size: 13, gap: 17, fill: '#ffffff', bold: true, anchor: 'middle' }));
    elements.push(...lines(detailLines, MARGIN + labelWidth / 2, labelTop + labelLines.length * 17, { size: 11, gap: 14, fill: '#ffffff', anchor: 'middle' }));
    parsed.forEach((cell, n) => {
      const x = left + n * (cellWidth + gap);
      const strong = cell.mark === 'diff';
      elements.push(`<rect x="${x}" y="${y}" width="${cellWidth}" height="${height}" rx="8" fill="${colors.bg}" stroke="${strong ? fill : colors.line}" stroke-width="${strong ? 2.5 : 1.5}"/>`);
      elements.push(...lines(cell.main, x + 10, y + 21, { size: 12.5, gap: 16, bold: true }));
      elements.push(...lines(cell.notes, x + 10, y + 22 + cell.main.length * 16, { size: 11, gap: 14, fill: colors.muted }));
      if (flow && n < parsed.length - 1) elements.push(arrow(x + cellWidth + 3, y + height / 2, x + cellWidth + gap - 3, y + height / 2));
    });
    const join = flow ? ' → ' : ' | ';
    outline.push(`- ${label}${row.detail ? ` (${row.detail})` : ''}: ${parsed.map((c) => `${c.mark === 'diff' ? '*' : ''}${c.text}${c.note ? ` (${c.note})` : ''}`).join(join)}`);
    y += height + 12;
  });
  if (rows.some((row) => row.cells.some((c) => typeof c === 'object' && c.mark === 'diff'))) outline.push('', '* 굵은 테두리: 줄끼리 다른 곳');
  y = sourceLines(spec, width, y + 12, elements, outline);
  return { svg: svg(title, width, y + 6, elements), text: outline.join('\n') };
}

function renderTimeline(spec) {
  const title = string(spec.title, 'title');
  const points = list(spec.points, 'points', 2);
  const width = Math.max(WIDTH, 2 * MARGIN + points.length * 130);
  const slot = (width - 2 * MARGIN) / points.length;
  const parsed = points.map((point, index) => ({
    at: wrap(string(point.at, `points[${index}].at`), slot - 12, 12.5),
    label: wrap(string(point.label, `points[${index}].label`), slot - 12, 12.5),
    notes: wrap(point.note ?? '', slot - 12, 11),
    fill: point.tone === 'fail' ? colors.fail : tone(point.tone, `points[${index}]`),
    raw: point,
  }));
  const atHeight = Math.max(...parsed.map(({ at }) => at.length)) * 16;
  const lineY = 22 + atHeight + 10;
  const elements = [
    `<line x1="${MARGIN}" y1="${lineY}" x2="${width - MARGIN}" y2="${lineY}" stroke="${colors.line}" stroke-width="3"/>`,
  ];
  let bottom = lineY;
  parsed.forEach(({ at, label, notes, fill }, index) => {
    const center = MARGIN + slot * (index + 0.5);
    elements.push(...lines(at, center, lineY - 14 - (at.length - 1) * 16, { size: 12.5, gap: 16, bold: true, anchor: 'middle', fill }));
    elements.push(`<circle cx="${center}" cy="${lineY}" r="7" fill="${fill}" stroke="${colors.bg}" stroke-width="2"/>`);
    elements.push(...lines(label, center, lineY + 28, { size: 12.5, gap: 16, bold: true, anchor: 'middle' }));
    elements.push(...lines(notes, center, lineY + 30 + label.length * 16, { size: 11, gap: 14, fill: colors.muted, anchor: 'middle' }));
    bottom = Math.max(bottom, lineY + 30 + label.length * 16 + notes.length * 14);
  });
  const outline = [title, '', points.map((p) => `${p.at} ${p.label}`).join(' ─ ')];
  for (const point of points) if (point.note) outline.push(`- ${point.at}: ${point.note}`);
  const y = sourceLines(spec, width, bottom + 18, elements, outline);
  return { svg: svg(title, width, y + 6, elements), text: outline.join('\n') };
}

const MAP_CARD = 360;
const MAP_CENTER = 180;

function renderMindmap(spec) {
  const title = string(spec.title, 'title');
  const center = spec.center ?? {};
  const centerLabel = string(center.label, 'center.label');
  const branches = list(spec.branches, 'branches', 2);
  const sides = spec.sides ?? {};
  const parsed = branches.map((branch, index) => {
    check(branch.side === 'left' || branch.side === 'right', `branches[${index}].side는 left 또는 right예요.`);
    const label = string(branch.label, `branches[${index}].label`);
    const items = list(branch.items, `branches[${index}].items`);
    return {
      index,
      side: branch.side,
      label,
      fill: tone(branch.tone, `branches[${index}]`),
      heads: wrap(`${number(index)} ${label}`, MAP_CARD - 24, 13),
      items: items.map((item, n) => wrap(string(item, `branches[${index}].items[${n}]`), MAP_CARD - 40, 12)),
      raw: items,
    };
  });
  const hasSides = Boolean(sides.left || sides.right);
  const top = hasSides ? 46 : 16;
  const place = (side) => {
    let y = top;
    return parsed.filter((b) => b.side === side).map((b) => {
      const headHeight = 14 + b.heads.length * 17;
      const lineCount = b.items.reduce((sum, item) => sum + item.length, 0);
      const height = headHeight + 14 + lineCount * 18;
      const box = { ...b, y, height, headHeight, x: side === 'left' ? MARGIN : WIDTH - MARGIN - MAP_CARD };
      y += height + 18;
      return box;
    });
  };
  const boxes = [...place('left'), ...place('right')];
  const bottom = Math.max(...boxes.map((b) => b.y + b.height));
  const cx = WIDTH / 2;
  const centerLines = wrap(centerLabel, MAP_CENTER - 32, 14);
  const detailLines = wrap(center.detail ?? '', MAP_CENTER - 24, 11);
  const centerHeight = 24 + centerLines.length * 19 + detailLines.length * 15;
  const cy = Math.max((top + bottom) / 2, top + centerHeight / 2);
  const elements = [];
  if (sides.left) elements.push(text(MARGIN, 26, sides.left, { size: 13, bold: true, fill: colors.muted }));
  if (sides.right) elements.push(text(WIDTH - MARGIN, 26, sides.right, { size: 13, bold: true, fill: colors.muted, anchor: 'end' }));
  for (const box of boxes) {
    const left = box.side === 'left';
    const x1 = left ? cx - MAP_CENTER / 2 : cx + MAP_CENTER / 2;
    const x2 = left ? box.x + MAP_CARD : box.x;
    const y2 = box.y + box.headHeight / 2;
    const mid = (x1 + x2) / 2;
    elements.push(`<path d="M${x1},${cy} C${mid},${cy} ${mid},${y2} ${x2},${y2}" fill="none" stroke="${box.fill}" stroke-width="2.5" stroke-opacity="0.55"/>`);
  }
  elements.push(`<rect x="${cx - MAP_CENTER / 2}" y="${cy - centerHeight / 2}" width="${MAP_CENTER}" height="${centerHeight}" rx="14" fill="${colors.fg}"/>`);
  elements.push(...lines(centerLines, cx, cy - centerHeight / 2 + 28, { size: 14, gap: 19, bold: true, fill: colors.bg, anchor: 'middle' }));
  elements.push(...lines(detailLines, cx, cy - centerHeight / 2 + 30 + centerLines.length * 19, { size: 11, gap: 15, fill: colors.bg, anchor: 'middle' }));
  for (const box of boxes) {
    elements.push(`<rect x="${box.x}" y="${box.y}" width="${MAP_CARD}" height="${box.height}" rx="10" fill="${colors.bg}" stroke="${box.fill}" stroke-width="1.5"/>`);
    elements.push(`<path d="M${box.x},${box.y + 10} a10,10 0 0 1 10,-10 h${MAP_CARD - 20} a10,10 0 0 1 10,10 v${box.headHeight - 10} h-${MAP_CARD} z" fill="${box.fill}"/>`);
    elements.push(...lines(box.heads, box.x + 12, box.y + 21, { size: 13, gap: 17, bold: true, fill: '#ffffff' }));
    let y = box.y + box.headHeight + 22;
    for (const item of box.items) {
      elements.push(`<circle cx="${box.x + 16}" cy="${y - 4}" r="2.5" fill="${box.fill}"/>`);
      elements.push(...lines(item, box.x + 26, y, { size: 12, gap: 18 }));
      y += item.length * 18;
    }
  }

  const outline = [title, '', `${centerLabel}${center.detail ? ` (${center.detail})` : ''}`];
  const groups = ['left', 'right'].map((side) => ({ side, name: sides[side], items: boxes.filter((b) => b.side === side) })).filter((g) => g.items.length);
  groups.forEach((group, g) => {
    const lastGroup = g === groups.length - 1;
    let pad = '';
    if (hasSides) {
      outline.push(`${lastGroup ? '└' : '├'}─ ${group.name ?? (group.side === 'left' ? '왼쪽' : '오른쪽')}`);
      pad = lastGroup ? '   ' : '│  ';
    }
    group.items.forEach((box, k) => {
      const last = k === group.items.length - 1 && (hasSides || lastGroup);
      outline.push(`${pad}${last ? '└' : '├'}─ ${number(box.index)} ${box.label}`);
      box.raw.forEach((item, j) => outline.push(`${pad}${last ? ' ' : '│'}   ${j === box.raw.length - 1 ? '└' : '├'} ${item}`));
    });
  });
  const end = sourceLines(spec, WIDTH, bottom + 24, elements, outline);
  return { svg: svg(title, WIDTH, spec.source ? end + 6 : bottom + MARGIN, elements), text: outline.join('\n') };
}

const REL_NODE_W = 170;
const REL_ROW = 200;

function renderRelation(spec) {
  const title = string(spec.title, 'title');
  const nodes = list(spec.nodes, 'nodes', 2);
  const links = list(spec.links, 'links', 1);
  const byId = new Map();
  for (const [index, node] of nodes.entries()) {
    string(node.id, `nodes[${index}].id`);
    check(!byId.has(node.id), `nodes[${index}].id가 중복됐어요 (${node.id})`);
    check(Array.isArray(node.at) && node.at.length === 2 && node.at.every((v) => typeof v === 'number' && v >= 0),
      `nodes[${index}].at은 [열, 행] 숫자 두 개예요.`);
    byId.set(node.id, {
      ...node,
      label: string(node.label, `nodes[${index}].label`),
      fill: tone(node.tone, `nodes[${index}]`),
      details: wrap(node.detail ?? '', REL_NODE_W - 20, 11),
    });
  }
  const columns = Math.max(...nodes.map((n) => n.at[0])) + 1;
  const rows = Math.max(...nodes.map((n) => n.at[1])) + 1;
  const slot = (WIDTH - 2 * MARGIN) / columns;
  const top = 70;
  const rowGap = spec.rowGap ?? REL_ROW;
  check(typeof rowGap === 'number' && rowGap >= 120, 'rowGap은 120 이상 숫자예요.');
  for (const node of byId.values()) {
    node.h = 34 + node.details.length * 14;
    node.cx = MARGIN + slot * (node.at[0] + 0.5);
    node.cy = top + rowGap * node.at[1] + node.h / 2;
  }
  const parsed = links.map((link, index) => {
    const from = byId.get(link.from);
    const to = byId.get(link.to);
    check(from && to && from !== to, `links[${index}]의 from · to는 서로 다른 nodes id예요.`);
    return { ...link, index, from, to, label: string(link.label, `links[${index}].label`), items: link.items ?? [] };
  });
  // 노드 경계에서 화살표를 자른다.
  const edge = (node, dx, dy) => {
    const tx = dx ? (REL_NODE_W / 2 + 4) / Math.abs(dx) : Infinity;
    const ty = dy ? (node.h / 2 + 4) / Math.abs(dy) : Infinity;
    return Math.min(tx, ty);
  };
  const elements = [];
  const labels = [];
  let minY = 0;
  let maxY = top + rowGap * (rows - 1) + Math.max(...[...byId.values()].map((n) => n.h));
  // 같은 두 노드를 잇는 화살표(방향 무관)는 노드 순서로 정한 기준 법선을 따라 나란히 벌린다.
  const order = [...byId.keys()];
  const pairKey = (link) => [link.from.id, link.to.id].sort((a, b) => order.indexOf(a) - order.indexOf(b)).join('\u0000');
  const groups = new Map();
  for (const link of parsed) {
    const key = pairKey(link);
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(link);
  }
  for (const link of parsed) {
    const { from, to } = link;
    const group = groups.get(pairKey(link));
    const slotIndex = group.indexOf(link);
    const spread = ((group.length - 1) / 2 - slotIndex) * 20;
    const dx = to.cx - from.cx;
    const dy = to.cy - from.cy;
    const length = Math.hypot(dx, dy);
    const ux = dx / length;
    const uy = dy / length;
    const nx = -uy;
    const ny = ux;
    const [first] = pairKey(link).split('\u0000');
    const forward = from.id === first ? 1 : -1;
    const cx = nx * forward;
    const cy = ny * forward;
    const cut = edge(from, ux, uy);
    const cutTo = edge(to, ux, uy);
    const sx = from.cx + ux * cut + cx * spread;
    const sy = from.cy + uy * cut + cy * spread;
    const ex = to.cx - ux * cutTo + cx * spread;
    const ey = to.cy - uy * cutTo + cy * spread;
    elements.push(`<line x1="${sx}" y1="${sy}" x2="${ex}" y2="${ey}" stroke="${link.dashed ? colors.muted : from.fill}" stroke-width="1.8"${link.dashed ? ' stroke-dasharray="5 3"' : ''} marker-end="url(#wd-arrow)"/>`);
    // 벌린 화살표의 라벨은 벌어진 바깥쪽에 둔다. 가운데 화살표만 side로 고를 수 있다.
    let side = spread ? Math.sign(spread * forward) : 1;
    if (!spread && link.side) {
      check(['above', 'below', 'left', 'right'].includes(link.side), `links[${link.index}].side는 above · below · left · right 중 하나예요.`);
      const want = { above: [0, -1], below: [0, 1], left: [-1, 0], right: [1, 0] }[link.side];
      side = nx * want[0] + ny * want[1] >= 0 ? 1 : -1;
    }
    const px = nx * side;
    const py = ny * side;
    const at = typeof link.at === 'number' ? link.at : 0.5;
    const mx = sx + (ex - sx) * at + px * 14;
    const my = sy + (ey - sy) * at + py * 14;
    const textLines = [
      ...wrap(`${number(link.index)} ${link.label}`, 300, 12).map((value) => ({ value, bold: true })),
      ...link.items.flatMap((item) => wrap(item, 280, 11).map((value) => ({ value, bold: false }))),
    ];
    const blockHeight = textLines.length * 15;
    let anchor = 'middle';
    let topY;
    if (Math.abs(px) > 0.45) anchor = px > 0 ? 'start' : 'end';
    if (anchor === 'middle') topY = py < 0 ? my - blockHeight + 4 : my + 10;
    else topY = my - blockHeight / 2 + 10;
    textLines.forEach(({ value, bold }, row) => {
      labels.push(text(mx, topY + row * 15, value, { size: bold ? 12 : 11, bold, anchor, fill: bold ? colors.fg : colors.muted }));
    });
    minY = Math.min(minY, topY - 14);
    maxY = Math.max(maxY, topY + blockHeight);
  }
  for (const node of byId.values()) {
    const x = node.cx - REL_NODE_W / 2;
    const y = node.cy - node.h / 2;
    elements.push(`<rect x="${x}" y="${y}" width="${REL_NODE_W}" height="${node.h}" rx="${node.h / 2}" fill="${colors.bg}" stroke="${node.fill}" stroke-width="2"/>`);
    elements.push(text(node.cx, y + 22, node.label, { size: 13.5, bold: true, anchor: 'middle' }));
    elements.push(...lines(node.details, node.cx, y + 37, { size: 11, gap: 14, fill: colors.muted, anchor: 'middle' }));
  }
  const shift = minY < 0 ? -minY + 10 : 0;
  const outline = [title, '', ...[...byId.values()].map((n) => `- ${n.label}${n.detail ? ` (${n.detail})` : ''}`), ''];
  for (const link of parsed) {
    outline.push(`${number(link.index)} ${link.from.label} ${link.dashed ? '⇢' : '→'} ${link.to.label}: ${link.label}`);
    for (const item of link.items) outline.push(`   ${item}`);
  }
  const body = [`<g transform="translate(0 ${shift})">`, ...elements, ...labels, '</g>'];
  const end = sourceLines(spec, WIDTH, maxY + shift + 24, body, outline);
  return { svg: svg(title, WIDTH, spec.source ? end + 6 : maxY + shift + MARGIN, body), text: outline.join('\n') };
}

export function renderWide(type, spec) {
  if (type === 'flow') return renderFlow(spec);
  if (type === 'compare') return renderCompare(spec);
  if (type === 'timeline') return renderTimeline(spec);
  if (type === 'mindmap') return renderMindmap(spec);
  if (type === 'relation') return renderRelation(spec);
  throw new Error('유형은 flow · compare · timeline · mindmap · relation 중 하나예요.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const [type, input, output, flag, ...extra] = process.argv.slice(2);
    check(input && output && (!flag || flag === '--text') && !extra.length,
      '사용법: node wide-diagram.mjs <flow|compare|timeline|mindmap|relation> <입력.json> <출력.svg> [--text]');
    const diagram = renderWide(type, JSON.parse(readFileSync(input, 'utf8')));
    writeFileSync(output, diagram.svg);
    if (flag === '--text') process.stdout.write(`${diagram.text}\n`);
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
