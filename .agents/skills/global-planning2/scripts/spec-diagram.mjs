#!/usr/bin/env node
import { readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const tones = {
  ui: '#1f6fb2',
  domain: '#0e7490',
  enum: '#7c4dd8',
  external: '#2c7511',
  server: '#bc3927',
  storage: '#54636e',
};
const margin = 20;
const colors = {
  bg: 'var(--gp-bg,#ffffff)',
  fg: 'var(--gp-fg,#17232b)',
  line: 'var(--gp-line,#d8e0e4)',
  muted: 'var(--gp-muted,#5b6b75)',
  fail: '#c8372b',
};

const escape = (value) => String(value).replace(/[&<>"']/g, (char) =>
  ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&apos;' })[char]);

function check(condition, message) {
  if (!condition) throw new Error(message);
}

function string(value, label) {
  check(typeof value === 'string' && value.trim(), `문구가 비어 있어요 (${label})`);
  return value;
}

function list(value, label) {
  check(Array.isArray(value), `배열로 입력해 주세요 (${label})`);
  return value;
}

function id(value, items) {
  string(value, 'id');
  check(!items.has(value), `id가 중복됐어요 (${value})`);
  return value;
}

function color(tone = 'domain') {
  check(Object.hasOwn(tones, tone), `알 수 없는 색상 역할이에요 (${tone})`);
  return tones[tone];
}

function rect(x, y, width, height, fill, stroke = 'none', dashed = false) {
  return `<rect x="${x}" y="${y}" width="${width}" height="${height}" rx="8" fill="${fill}" stroke="${stroke}" stroke-width="1.5"${dashed ? ' stroke-dasharray="5 3"' : ''}/>`;
}

function text(x, y, value, { size = 12.5, fill = colors.fg, bold = false, anchor = 'start' } = {}) {
  return `<text x="${x}" y="${y}" text-anchor="${anchor}" fill="${fill}" font-size="${size}" font-weight="${bold ? 700 : 400}">${escape(value)}</text>`;
}

function line(x1, y1, x2, y2, { arrow = false, dashed = false, guide = false } = {}) {
  return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${guide ? colors.line : colors.muted}" stroke-width="1.5"${dashed ? ' stroke-dasharray="5 3"' : ''}${arrow ? ' marker-end="url(#sd-arrow)"' : ''}/>`;
}

// SVG는 글자를 자동으로 줄바꿈하지 않아요. 공백을 우선 쓰고 긴 식별자는 문자 단위로 나눠요.
function widthOf(value, size) {
  let width = 0;
  for (const char of value) {
    if (/[^\x00-\x7f]/u.test(char)) width += 0.94;
    else if (/[MW@]/.test(char)) width += 0.92;
    else if (/[A-Z0-9]/.test(char)) width += 0.64;
    else if (/[ilI.,:;!|()[\] ]/.test(char)) width += 0.32;
    else width += 0.55;
  }
  return width * size;
}

function wrap(value, width, size) {
  const lines = [];
  let current = '';
  for (const word of value.split(/\s+/u)) {
    const next = current ? `${current} ${word}` : word;
    if (widthOf(next, size) <= width) {
      current = next;
      continue;
    }
    if (current) lines.push(current);
    current = '';
    for (const char of word) {
      if (current && widthOf(current + char, size) > width) {
        lines.push(current);
        current = '';
      }
      current += char;
    }
  }
  if (current) lines.push(current);
  return lines;
}

function svg(title, width, height, elements) {
  return [
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}" role="img" aria-label="${escape(title)}" font-family="Pretendard, -apple-system, Apple SD Gothic Neo, Noto Sans KR, sans-serif">`,
    `<defs><marker id="sd-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path fill="${colors.muted}" d="M0,0 L10,5 L0,10 z"/></marker></defs>`,
    `<rect width="${width}" height="${height}" fill="${colors.bg}"/>`,
    ...elements,
    '</svg>',
    '',
  ].join('\n');
}

function renderEntities(spec) {
  const title = string(spec.title, 'title');
  const groups = list(spec.groups, 'groups');
  const columnWidths = list(spec.columnWidths ?? [270, 290, 280], 'columnWidths');
  check(columnWidths.length && columnWidths.every((width) => Number.isInteger(width) && width >= 150),
    'columnWidths에는 150 이상의 정수를 넣어 주세요.');
  const positions = [];
  let right = margin;
  for (const width of columnWidths) {
    positions.push(right);
    right += width + (positions.length === 1 ? 60 : 40);
  }
  const canvasWidth = right - (positions.length === 1 ? 60 : 40) + margin;
  const cards = new Map();
  const elements = [];
  const outline = [title];

  let groupTop = 40;
  for (const group of groups) {
    const label = string(group.label, 'groups.label');
    const columns = list(group.columns, 'groups.columns');
    check(columns.length <= positions.length, `열을 더 지정해 주세요 (${label})`);
    const heading = wrap(label, canvasWidth - 2 * margin, 13);
    heading.forEach((value, row) => elements.push(text(margin, groupTop - 14 + row * 17, value, { size: 13, bold: true })));
    groupTop += (heading.length - 1) * 17;
    outline.push('', label);
    let groupBottom = groupTop;
    const groupOutline = [];
    columns.forEach((column, index) => {
      let y = groupTop;
      const x = positions[index];
      const width = columnWidths[index];
      for (const item of list(column, `columns[${index}]`)) {
        const key = id(item.id, cards);
        const name = string(item.name, key);
        const badge = item.badge ?? '';
        const cardColor = color(item.tone);
        const gap = item.gapBefore ?? 0;
        check(Number.isFinite(gap) && gap >= 0, `간격은 0 이상이어야 해요 (${key})`);
        y += gap;
        const badgeSize = 10.5;
        const inlineBadge = !badge || widthOf(name, 12.5) + widthOf(badge, badgeSize) <= width - 32;
        const titleLines = wrap(name, width - 24, 12.5);
        const badgeLines = inlineBadge ? [] : wrap(badge, width - 24, badgeSize);
        const headerHeight = 30 + (titleLines.length - 1 + badgeLines.length) * 15;
        const fields = list(item.fields, `${key}.fields`).map((field) => {
          const entry = typeof field === 'string' ? { text: field } : field;
          return { value: string(entry.text, key), muted: entry.muted };
        });
        const body = fields.flatMap(({ value, muted }) => {
          const size = muted ? 11 : 12;
          return wrap(value, width - 24, size).map((value) => ({ value, size, muted }));
        });
        const height = headerHeight + 14 + body.length * 19;
        cards.set(key, { x, y, width, height, name, column: index });
        elements.push(rect(x, y, width, height, colors.bg, colors.line));
        elements.push(`<path d="M${x},${y + 8} a8,8 0 0 1 8,-8 h${width - 16} a8,8 0 0 1 8,8 v${headerHeight - 8} h-${width} z" fill="${cardColor}"/>`);
        titleLines.forEach((value, row) => elements.push(text(x + 12, y + 20 + row * 15, value, { fill: '#fff', bold: true })));
        if (badge && inlineBadge) elements.push(text(x + width - 12, y + 20, badge, { size: badgeSize, fill: '#fff', anchor: 'end' }));
        badgeLines.forEach((value, row) => elements.push(text(x + 12, y + 20 + (titleLines.length + row) * 15, value, { size: badgeSize, fill: '#fff' })));
        body.forEach(({ value, size, muted }, row) => elements.push(text(x + 12, y + headerHeight + 20 + row * 19, value, { size, fill: muted ? colors.muted : colors.fg })));
        groupOutline.push(`- ${name}${badge ? ` (${badge})` : ''}`, ...fields.map(({ value }) => `  - ${value}`));
        y += height + 8;
        groupBottom = Math.max(groupBottom, y - 8);
      }
    });
    outline.push(...groupOutline);
    groupTop = groupBottom + 51;
  }

  check(cards.size, '엔티티 카드를 하나 이상 넣어 주세요.');
  for (const relation of list(spec.relations ?? [], 'relations')) {
    const from = cards.get(relation.from);
    const to = cards.get(relation.to);
    check(from && to && from !== to, `관계에는 서로 다른 카드 id가 필요해요 (${relation.from} → ${relation.to})`);
    if (from.column === to.column) {
      const down = to.y > from.y;
      const x = from.x + from.width / 2;
      const start = down ? from.y + from.height : from.y;
      const end = down ? to.y : to.y + to.height;
      check(down ? end > start : end < start, '세로 화살표에는 카드 사이 간격이 필요해요.');
      elements.push(line(x, start + (down ? 3 : -3), x, end + (down ? -3 : 3), { arrow: true }));
      if (relation.label) {
        wrap(relation.label, from.width / 2 - 16, 11).forEach((value, row) =>
          elements.push(text(x + 10, (start + end) / 2 + row * 13, value, { size: 11, fill: colors.muted })));
      }
    } else {
      const forward = from.column < to.column;
      const x1 = forward ? from.x + from.width : from.x;
      const x2 = forward ? to.x : to.x + to.width;
      const y1 = from.y + (relation.fromOffset ?? Math.min(50, from.height / 2));
      const y2 = to.y + (relation.toOffset ?? Math.min(50, to.height / 2));
      check(y1 >= from.y && y1 <= from.y + from.height && y2 >= to.y && y2 <= to.y + to.height, '화살표가 카드 변을 벗어났어요.');
      elements.push(line(x1, y1, x2, y2, { arrow: true }));
      if (relation.label) {
        const labels = wrap(relation.label, Math.abs(x2 - x1) - 4, 11);
        labels.forEach((value, row) => elements.push(text((x1 + x2) / 2, (y1 + y2) / 2 - 8 - (labels.length - 1 - row) * 13, value,
          { size: 11, fill: colors.muted, anchor: 'middle' })));
      }
    }
    outline.push(`${from.name} → ${to.name}${relation.label ? ` (${relation.label})` : ''}`);
  }
  let height = groupTop - 31;
  if (spec.source) {
    wrap(`기준: ${spec.source}`, canvasWidth - 2 * margin, 11).forEach((value) => {
      elements.push(text(margin, height, value, { size: 11, fill: colors.muted }));
      height += 15;
    });
    outline.push(`\n기준: ${spec.source}`);
  }
  return { svg: svg(title, canvasWidth, height, elements), text: outline.join('\n') };
}

function renderSequence(spec) {
  const title = string(spec.title, 'title');
  const participants = list(spec.participants, 'participants');
  const steps = list(spec.steps, 'steps');
  check(participants.length && steps.length, '참여자와 단계를 하나 이상 넣어 주세요.');
  const columnWidth = Math.max(940 / participants.length, 156);
  const width = Math.ceil(columnWidth * participants.length + 2 * margin);
  const lanes = new Map();
  const headers = participants.map((participant, index) => {
    const key = id(participant.id, lanes);
    const label = string(participant.label, key);
    const center = margin + (index + 0.5) * columnWidth;
    lanes.set(key, { center, label });
    return {
      center,
      color: color(participant.tone),
      labels: wrap(label, columnWidth - 28, 12),
      details: wrap(participant.detail ?? '', columnWidth - 28, 10.5),
    };
  });
  const headerHeight = Math.max(50, ...headers.map(({ labels, details }) => 22 + (labels.length + details.length) * 14));
  const headerBottom = 14 + headerHeight;
  const outline = [title, '', ...participants.map(({ label, detail }) => `- ${label}${detail ? ` (${detail})` : ''}`), ''];
  const messages = [];
  let y = headerBottom + 40;
  steps.forEach((step, index) => {
    const from = lanes.get(step.from);
    const to = lanes.get(step.to);
    check(from && to, `단계 ${index + 1}에서 참여자 id를 찾을 수 없어요.`);
    check(step.kind === undefined || step.kind === 'return', `단계 ${index + 1}의 kind는 return 또는 생략이에요.`);
    const label = string(step.label, `steps[${index}].label`);
    const self = from === to;
    const lastLane = from.center === headers.at(-1).center;
    const left = self && lastLane;
    const anchor = left ? 'end' : 'start';
    const labelX = self ? from.center + (left ? -24 : 24) : Math.min(from.center, to.center) + 8;
    const availableWidth = left ? labelX - margin : width - margin - labelX;
    const number = index < 20 ? String.fromCodePoint(0x2460 + index) : `${index + 1}.`;
    const labels = wrap(`${number} ${label}`, availableWidth, 12.5);
    const notes = wrap(step.note ?? '', availableWidth, 11);
    y += (labels.length - 1) * 16;
    if (self) {
      const direction = left ? -1 : 1;
      const dash = step.kind === 'return' ? ' stroke-dasharray="5 3"' : '';
      messages.push(`<path d="M${from.center},${y - 6} h${direction * 18} v14 h${-direction * 14}" stroke="${colors.muted}" stroke-width="1.5" fill="none" marker-end="url(#sd-arrow)"${dash}/>`);
    } else {
      const direction = to.center > from.center ? 1 : -1;
      messages.push(line(from.center + direction * 4, y, to.center - direction * 4, y, { arrow: true, dashed: step.kind === 'return' }));
    }
    labels.forEach((value, row) => messages.push(text(labelX, y - 6 - (labels.length - 1 - row) * 16, value, { anchor, bold: true })));
    notes.forEach((value, row) => messages.push(text(labelX, y + 15 + row * 15, value, { anchor, size: 11, fill: colors.muted })));
    outline.push(`${index + 1}. ${from.label} ${step.kind === 'return' ? '⇢' : '→'} ${to.label}: ${label}`);
    if (step.note) outline.push(`   ${step.note}`);
    y += Math.max(50, 34 + notes.length * 15);
  });

  const elements = headers.flatMap(({ center, color: fill, labels, details }) => [
    rect(center - columnWidth / 2 + 6, 14, columnWidth - 12, headerHeight, fill),
    ...labels.map((value, row) => text(center, 35 + row * 14, value, { size: 12, fill: '#fff', anchor: 'middle', bold: true })),
    ...details.map((value, row) => text(center, 38 + (labels.length + row) * 14, value, { size: 10.5, fill: '#fff', anchor: 'middle' })),
    line(center, headerBottom, center, y - 18, { dashed: true, guide: true }),
  ]);
  elements.push(...messages);
  for (const failure of list(spec.failures ?? [], 'failures')) {
    const label = string(failure.label, 'failures.label');
    const labelLines = wrap(label, width - 2 * margin - 28, 12);
    const notes = wrap(failure.note ?? '', width - 2 * margin - 28, 11);
    const height = 27 + (labelLines.length + notes.length) * 15;
    elements.push(rect(margin, y, width - 2 * margin, height, 'none', colors.fail, true));
    labelLines.forEach((value, row) => elements.push(text(margin + 14, y + 22 + row * 15, value, { size: 12, fill: colors.fail, bold: true })));
    notes.forEach((value, row) => elements.push(text(margin + 14, y + 27 + (labelLines.length + row) * 15, value, { size: 11, fill: colors.muted })));
    y += height + 10;
    outline.push('', label);
    if (failure.note) outline.push(failure.note);
  }
  return { svg: svg(title, width, y + 10, elements), text: outline.join('\n') };
}

// wide-diagram.mjs가 같은 색과 줄바꿈을 써요.
export { tones, colors, escape, widthOf, wrap };

export function renderDiagram(type, spec) {
  if (type === 'entities') return renderEntities(spec);
  if (type === 'sequence') return renderSequence(spec);
  throw new Error('유형은 entities 또는 sequence예요.');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const [type, input, output, flag, ...extra] = process.argv.slice(2);
    check(input && output && (!flag || flag === '--text') && !extra.length,
      '사용법: node spec-diagram.mjs <entities|sequence> <입력.json> <출력.svg> [--text]');
    const diagram = renderDiagram(type, JSON.parse(readFileSync(input, 'utf8')));
    writeFileSync(output, diagram.svg);
    if (flag === '--text') process.stdout.write(`${diagram.text}\n`);
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
