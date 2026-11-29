// Quality gate. Runs the project's typecheck, lint, build, test scripts (whichever exist). Exit 0 = all pass.
// Exit 2 = no package.json scripts found: use the commands in PROJECT_CONTEXT.md instead.
import { readFileSync, existsSync } from 'node:fs'
import { spawnSync } from 'node:child_process'

if (!existsSync('package.json')) { console.log('No package.json. Run the commands in PROJECT_CONTEXT.md.'); process.exit(2) }
const scripts = JSON.parse(readFileSync('package.json', 'utf8')).scripts ?? {}
const steps = ['typecheck', 'lint', 'build', 'test'].filter(s => s in scripts)
if (!steps.length) { console.log('No typecheck/lint/build/test scripts.'); process.exit(2) }

for (const s of steps) {
  const r = spawnSync('npm', ['run', s, '--silent'], { stdio: 'pipe', shell: true, encoding: 'utf8' })
  const ok = r.status === 0
  console.log(`${ok ? 'PASS' : 'FAIL'} ${s}`)
  if (!ok) { console.log(((r.stdout ?? '') + (r.stderr ?? '')).split('\n').slice(-30).join('\n')); process.exit(1) }
}
console.log('ALL PASS')
