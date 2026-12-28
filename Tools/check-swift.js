// 轻量 Swift 结构检查：括号配对、字符串闭合、单行字符串跨行检查（不是编译器，只做粗筛）
const fs = require('fs');
const path = require('path');

const dir = path.join(__dirname, '..', 'Sources');
let failed = 0;

function check(file, src) {
  const chars = Array(src);
  const stack = [];
  let mode = 'code';
  let line = 1;
  const errors = [];
  let i = 0;
  const n = chars.length;
  while (i < n) {
    const c = chars[i];
    if (mode === 'string') {
      if (c === '\n') { errors.push(`line ${line}: single-line string crossed newline`); mode = 'code'; line++; i++; continue; }
      if (c === '\\') {
        const nxt = chars[i + 1];
        if (nxt === '(') {
          stack.push({ ch: '(', interp: true });
          mode = 'code';
          i += 2;
          continue;
        }
        i += 2;
        continue;
      }
      if (c === '"') { mode = 'code'; i++; continue; }
      i++;
      continue;
    }
    if (mode === 'linecomment') {
      if (c === '\n') { mode = 'code'; line++; }
      i++;
      continue;
    }
    if (mode === 'blockcomment') {
      if (c === '*' && chars[i + 1] === '/') { mode = 'code'; i += 2; continue; }
      if (c === '\n') line++;
      i++;
      continue;
    }
    // code mode
    if (c === '/' && chars[i + 1] === '/') { mode = 'linecomment'; i += 2; continue; }
    if (c === '/' && chars[i + 1] === '*') { mode = 'blockcomment'; i += 2; continue; }
    if (c === '"') { mode = 'string'; i++; continue; }
    if (c === '\n') { line++; i++; continue; }
    if (c === '(' || c === '[' || c === '{') { stack.push({ ch: c, interp: false, line }); i++; continue; }
    if (c === ')' || c === ']' || c === '}') {
      const top = stack.pop();
      if (!top) { errors.push(`line ${line}: unexpected ${c}`); i++; continue; }
      const pairs = { '(': ')', '[': ']', '{': '}' };
      if (pairs[top.ch] !== c) { errors.push(`line ${line}: ${top.ch} (line ${top.line}) closed by ${c}`); }
      if (top.interp && c === ')') { mode = 'string'; }
      i++;
      continue;
    }
    i++;
  }
  if (mode === 'string') errors.push('unterminated string at EOF');
  if (mode === 'blockcomment') errors.push('unterminated block comment');
  for (const s of stack) errors.push(`unclosed ${s.ch} from line ${s.line}`);
  if (errors.length) {
    failed++;
    console.log(`FAIL ${file}`);
    for (const e of errors.slice(0, 12)) console.log('   ' + e);
  } else {
    console.log(`OK   ${file}`);
  }
}

for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.swift')).sort()) {
  const p = path.join(dir, f);
  check(f, fs.readFileSync(p, 'utf8'));
}
process.exit(failed ? 1 : 0);