// 코드 블록에 색을 입힌다. 외부 라이브러리 없이 언어별 정규식으로 주석 · 문자열 · 숫자 · 키워드 · 타입 · 함수 · 속성을 나눈다.
// build-html.mjs가 ```<언어> 블록마다 부른다. ```text와 언어가 없는 블록은 색을 넣지 않는다.

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

const words = (s) => new Set(s.trim().split(/\s+/));

const SWIFT = words(`
  actor any as associatedtype async await break case catch class continue default defer deinit do else enum extension
  fallthrough false fileprivate final for func guard if import in init inout internal is lazy let mutating nil nonisolated
  open operator override private protocol public repeat rethrows return self Self some static struct subscript super switch
  throw throws true try typealias unowned var weak where while`);
const KOTLIN = words(`
  as break by class companion const continue data do else enum false final for fun if import in init interface internal is
  lateinit null object open out override package private protected public return sealed super suspend this throw true try
  typealias val var when while`);
const JS = words(`
  as async await break case catch class const continue default delete do else export extends false finally for from function
  if import in instanceof interface let new null of return static super switch this throw true try type typeof undefined var
  void while yield`);
const SHELL = words(`
  case cd do done echo elif else esac exit export fi for function if in local return set shift source then until while`);
const PYTHON = words(`
  and as assert async await break class continue def del elif else except False finally for from global if import in is lambda
  None nonlocal not or pass raise return self True try while with yield`);
const RUBY = words(`
  begin break case class def do else elsif end ensure false for if in module next nil not or redo rescue retry return self
  super then true unless until when while yield`);
const JSON_WORDS = words('true false null');

const C_COMMENT = String.raw`\/\/[^\n]*|\/\*[\s\S]*?\*\/`;
const HASH_COMMENT = String.raw`#[^\n]*`;
const DQ = String.raw`"(?:\\.|[^"\\\n])*"`;
const SQ = String.raw`'(?:\\.|[^'\\\n])*'`;
const BQ = String.raw`\`(?:\\.|[^\`\\])*\``;

const LANGS = {
  swift: { keywords: SWIFT, comment: C_COMMENT, strings: [DQ], attr: true },
  kotlin: { keywords: KOTLIN, comment: C_COMMENT, strings: [DQ, SQ], attr: true },
  js: { keywords: JS, comment: C_COMMENT, strings: [DQ, SQ, BQ], attr: false },
  json: { keywords: JSON_WORDS, comment: null, strings: [DQ], attr: false, json: true },
  shell: { keywords: SHELL, comment: HASH_COMMENT, strings: [DQ, SQ], attr: false, vars: true },
  python: { keywords: PYTHON, comment: HASH_COMMENT, strings: [DQ, SQ], attr: true },
  ruby: { keywords: RUBY, comment: HASH_COMMENT, strings: [DQ, SQ], attr: false, symbols: true },
  other: { keywords: new Set(), comment: C_COMMENT, strings: [DQ, SQ], attr: false },
};

const ALIASES = {
  swift: 'swift', kotlin: 'kotlin', kt: 'kotlin', java: 'kotlin',
  js: 'js', javascript: 'js', mjs: 'js', ts: 'js', typescript: 'js', tsx: 'js', jsx: 'js',
  json: 'json', jsonc: 'json',
  sh: 'shell', bash: 'shell', zsh: 'shell', shell: 'shell', console: 'shell',
  py: 'python', python: 'python',
  rb: 'ruby', ruby: 'ruby', fastfile: 'ruby',
};

const PLAIN = new Set(['', 'text', 'txt', 'plain', 'plaintext', 'markdown', 'md']);

function tokenizer(lang) {
  const parts = [];
  if (lang.comment) parts.push(`(?<comment>${lang.comment})`);
  parts.push(`(?<string>${lang.strings.join('|')})`);
  if (lang.attr) parts.push(String.raw`(?<attr>@[A-Za-z_]\w*)`);
  if (lang.vars) parts.push(String.raw`(?<shvar>\$\{?[A-Za-z_]\w*\}?)`);
  if (lang.symbols) parts.push(String.raw`(?<sym>:[a-z_]\w*)`);
  parts.push(String.raw`(?<number>\b\d[\d_]*(?:\.\d+)?\b)`);
  parts.push(String.raw`(?<word>[A-Za-z_]\w*)`);
  return new RegExp(parts.join('|'), 'g');
}

const span = (cls, text) => `<span class="tk-${cls}">${esc(text)}</span>`;

export function highlight(code, rawLang = '') {
  const name = rawLang.trim().toLowerCase();
  if (PLAIN.has(name)) return esc(code);
  const lang = LANGS[ALIASES[name] ?? 'other'];
  const re = tokenizer(lang);
  let out = '';
  let last = 0;
  for (const m of code.matchAll(re)) {
    const g = Object.fromEntries(Object.entries(m.groups).filter(([, v]) => v !== undefined));
    const text = m[0];
    const after = code.slice(m.index + text.length);
    let cls = null;
    if (g.comment) cls = 'c';
    else if (g.string) cls = lang.json && /^\s*:/.test(after) ? 'p' : 's';
    else if (g.attr || g.shvar) cls = 'a';
    else if (g.sym) cls = 'n';
    else if (g.number) cls = 'n';
    else if (g.word) {
      if (lang.keywords.has(text)) cls = 'k';
      else if (/^\s*\(/.test(after) && !/^[A-Z]/.test(text)) cls = 'f';
      else if (/^[A-Z]/.test(text) && !lang.json) cls = 't';
    }
    out += esc(code.slice(last, m.index)) + (cls ? span(cls, text) : esc(text));
    last = m.index + text.length;
  }
  return out + esc(code.slice(last));
}

// 라이트 · 다크 값. build-html.mjs의 테마 변수 옆에 넣는다.
export const HIGHLIGHT_LIGHT = '--tk-k:#cf222e;--tk-s:#0a3069;--tk-c:#6e7781;--tk-n:#0550ae;--tk-t:#953800;--tk-f:#8250df;--tk-a:#cf222e;--tk-p:#0550ae';
export const HIGHLIGHT_DARK = '--tk-k:#ff7b72;--tk-s:#a5d6ff;--tk-c:#8b949e;--tk-n:#79c0ff;--tk-t:#ffa657;--tk-f:#d2a8ff;--tk-a:#ff7b72;--tk-p:#79c0ff';
export const HIGHLIGHT_CSS = ['k', 's', 'c', 'n', 't', 'f', 'a', 'p']
  .map((k) => `.tk-${k}{color:var(--tk-${k})}`)
  .join('') + '.tk-c{font-style:italic}';
