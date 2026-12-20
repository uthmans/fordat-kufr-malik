// Type-check after TS edits, format/analyze after Dart edits. Failures go to Claude via exit 2.
import { execSync } from 'node:child_process';
let raw = '';
for await (const c of process.stdin) raw += c;
const p = (JSON.parse(raw || '{}').tool_input?.file_path || '').replace(/\\/g, '/');
const run = (cmd, cwd) => {
  try { execSync(cmd, { cwd, stdio: 'pipe' }); }
  catch (e) { console.error(String(e.stdout) + String(e.stderr)); process.exit(2); }
};
if (/\.tsx?$/.test(p)) run('bun run lint');
if (/\.dart$/.test(p)) { run('dart format ' + JSON.stringify(p)); run('flutter analyze', 'mobile'); }
