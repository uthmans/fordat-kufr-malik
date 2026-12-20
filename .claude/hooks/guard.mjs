// Blocks risky edits/commands (exit 2 = block, stderr goes to Claude).
let raw = '';
for await (const c of process.stdin) raw += c;
const { tool_input: t = {} } = JSON.parse(raw || '{}');
const path = (t.file_path || '').replace(/\\/g, '/');
const cmd = t.command || '';
const block = (m) => { console.error(m); process.exit(2); };

if (/(^|\/)\.env(\.(?!example$)[^/]*)?$/.test(path)) block('Do not edit .env files.');
if (/admin-access\.json$|driver-codes?/i.test(path)) block('Private access-code files must not be touched.');
if (/supabase\/migrations\/[^/]+\.sql$/.test(path) && t.old_string !== undefined)
  block('Migrations are append-only: add a new migration instead of editing one.');
if (/supabase\s+(db\s+(reset|push)|functions\s+deploy)|git\s+push\s+.*(--force|-f\b)/.test(cmd))
  block('Production-adjacent command blocked; ask the user to run it.');
