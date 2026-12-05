// Security scan: fails if secrets or private data could ship in the repository or the built bundle.
// Usage: npm run security:scan   (run after `npm run build` to include dist/)
import { execSync } from 'node:child_process';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const problems = [];
const tracked = execSync('git ls-files -co --exclude-standard', { encoding: 'utf8' }).split('\n').filter(Boolean);

// 1) Files that must never be committed
for (const f of tracked) {
  if (/(^|\/)\.env($|\.)/.test(f) && !f.endsWith('.env.example')) problems.push(`env file is tracked: ${f}`);
  if (/^(node_modules|dist)\//.test(f)) problems.push(`build/dependency folder tracked: ${f}`);
  if (/\.(pem|p12|key)$/.test(f)) problems.push(`key file tracked: ${f}`);
}

function walk(dir) {
  return readdirSync(dir).flatMap((n) => { const p = join(dir, n); return statSync(p).isDirectory() ? walk(p) : [p]; });
}
const distFiles = existsSync('dist') ? walk('dist') : [];
if (!distFiles.length) console.warn('note: dist/ not found — bundle not scanned (run npm run build first)');

const patterns = [
  [/-----BEGIN [A-Z ]*PRIVATE KEY-----/, 'private key block'],
  [/\bsb_secret_[A-Za-z0-9_-]{10,}/, 'Supabase secret key (sb_secret_)'],
  [/\bgh[pousr]_[A-Za-z0-9]{30,}/, 'GitHub token'],
  [/\bgithub_pat_[A-Za-z0-9_]{30,}/, 'GitHub fine-grained token'],
  [/\bxox[baprs]-[A-Za-z0-9-]{10,}/, 'Slack token'],
  [/\bsk-[A-Za-z0-9]{32,}/, 'OpenAI-style secret key'],
  [/\bxai-[A-Za-z0-9]{32,}/, 'xAI key'],
  [/\bAKIA[0-9A-Z]{16}\b/, 'AWS access key'],
  [/postgres(ql)?:\/\/[^\s'"]+:[^\s'"@]+@/, 'database URL with password'],
];
const jwtRe = /eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}/g;

function scanText(file, text, inBundle) {
  for (const [re, label] of patterns) if (re.test(text)) problems.push(`${label} in ${file}`);
  for (const m of text.match(jwtRe) ?? []) {
    try {
      const payload = JSON.parse(Buffer.from(m.split('.')[1], 'base64url').toString('utf8'));
      if (payload.role && payload.role !== 'anon') problems.push(`JWT with role "${payload.role}" in ${file}`);
    } catch { /* not a JWT */ }
  }
  if (inBundle && /service_role|SERVICE_ROLE_KEY/i.test(text)) problems.push(`service-role reference in bundle ${file}`);
}

const textExt = /\.(m?[jt]sx?|json|sql|md|html|css|ya?ml|toml|txt|webmanifest|svg|env\.example)$/;
for (const f of tracked) {
  if (!existsSync(f) || f === 'package-lock.json' || f === 'scripts/security-scan.mjs' || !textExt.test(f)) continue;
  scanText(f, readFileSync(f, 'utf8'), false);
}
// Frontend source must never reference the service-role key.
for (const f of tracked.filter((x) => x.startsWith('src/'))) {
  if (existsSync(f) && /SERVICE_ROLE|service_role/i.test(readFileSync(f, 'utf8'))) problems.push(`service-role reference in frontend source ${f}`);
}
for (const f of distFiles) {
  if (f.endsWith('.map')) problems.push(`source map shipped: ${f}`);
  if (/\.(js|css|html|json|webmanifest)$/.test(f)) scanText(f, readFileSync(f, 'utf8'), true);
}

if (problems.length) {
  console.error(`Security scan FAILED (${problems.length}):\n - ${problems.join('\n - ')}`);
  process.exit(1);
}
console.log(`Security scan passed: ${tracked.length} repo files and ${distFiles.length} bundle files checked; no secrets, env files, source maps or service-role keys found.`);
