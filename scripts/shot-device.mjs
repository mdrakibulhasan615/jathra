// Screenshot of a running non-web app (phone, emulator, Flutter, simulator).
// Usage: node scripts/shot-device.mjs <android|flutter|ios> [outDir=.shots] [name=screen]
// Writes <outDir>/<name>-<platform>.png. Open it with the Read tool.
//   android: adb exec-out screencap -p   (emulator or USB phone with debugging on)
//   flutter: flutter screenshot          (run from the Flutter project, app running)
//   ios:     xcrun simctl io booted screenshot   (macOS, booted simulator)
// The image is shrunk to 540 px wide (fewer tokens per Read). SHOT_FULL=1 keeps full size, for small text.
// Exit 1 with a reason when no device is ready: that is an external step for the developer.
import { spawnSync } from 'node:child_process'
import { mkdirSync, writeFileSync } from 'node:fs'

const [platform, out = '.shots', name = 'screen'] = process.argv.slice(2)
const file = `${out}/${name}-${platform}.png`
mkdirSync(out, { recursive: true })

function fail(msg) {
  console.error(`No screenshot: ${msg}\nAsk the developer to start an emulator or connect a device (external step).`)
  process.exit(1)
}

let r
if (platform === 'android') {
  r = spawnSync('adb', ['exec-out', 'screencap', '-p'], { maxBuffer: 64 * 1024 * 1024 })
  if (r.error || r.status !== 0 || !r.stdout?.length) fail(r.error?.message ?? String(r.stderr ?? 'adb failed'))
  writeFileSync(file, r.stdout)
} else if (platform === 'flutter') {
  r = spawnSync('flutter', ['screenshot', '-o', file], { shell: true, encoding: 'utf8' })
  if (r.status !== 0) fail((r.stderr || r.stdout || 'flutter failed').split('\n').slice(-5).join(' '))
} else if (platform === 'ios') {
  r = spawnSync('xcrun', ['simctl', 'io', 'booted', 'screenshot', file], { encoding: 'utf8' })
  if (r.error || r.status !== 0) fail(r.error?.message ?? (r.stderr || 'simctl failed'))
} else {
  console.error('Usage: node scripts/shot-device.mjs <android|flutter|ios> [outDir] [name]')
  process.exit(1)
}

// Shrink with Python + Pillow when present; without it the full-size image stays (still works, costs more).
const PY = [
  'import sys',
  'from PIL import Image',
  'im = Image.open(sys.argv[1]); w = int(sys.argv[2])',
  'if im.width > w: im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(sys.argv[1], optimize=True)',
].join('\n')
let done = process.env.SHOT_FULL === '1'   // full size on request
for (const exe of ['python', 'python3', 'py']) {
  if (done) break
  done = spawnSync(exe, ['-c', PY, file, '540'], { encoding: 'utf8' }).status === 0
}
console.log(file + (done ? '' : '  (full size: install Pillow to shrink it: pip install pillow)'))
