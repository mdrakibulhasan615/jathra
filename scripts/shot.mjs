// Screenshots a running app. Usage: node scripts/shot.mjs <url> [outDir=.shots] [name=page]
// Writes <name>-mobile.png (375x812) and <name>-desktop.png (1440x900). Look at them with the Read tool.
// Needs once per project: npm i -D playwright && npx playwright install chromium
import { chromium } from 'playwright'
import { mkdirSync } from 'node:fs'

const [url, out = '.shots', name = 'page'] = process.argv.slice(2)
if (!url) { console.error('Usage: node scripts/shot.mjs <url> [outDir] [name]'); process.exit(1) }
mkdirSync(out, { recursive: true })
const browser = await chromium.launch()
for (const [tag, width, height] of [['mobile', 375, 812], ['desktop', 1440, 900]]) {
  const page = await browser.newPage({ viewport: { width, height } })
  const errors = []
  page.on('console', m => m.type() === 'error' && errors.push(m.text()))
  await page.goto(url, { waitUntil: 'networkidle' })
  await page.screenshot({ path: `${out}/${name}-${tag}.png`, fullPage: true })
  console.log(`${out}/${name}-${tag}.png` + (errors.length ? `  console errors: ${errors.length}` : ''))
  await page.close()
}
await browser.close()
