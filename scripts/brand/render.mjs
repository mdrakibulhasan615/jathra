// Renders an SVG to PNG sizes with the cached Playwright Chromium. Usage: node render.mjs <svg> <outPrefix> <sizes...>
// Needs playwright-core resolvable from this file (e.g. npm i -D playwright-core) and the cached Playwright headless shell 1255.
import { chromium } from 'playwright-core'
import { readFileSync } from 'node:fs'
import { homedir } from 'node:os'
const [svgPath, prefix, ...sizes] = process.argv.slice(2)
const svg = readFileSync(svgPath, 'utf8')
const browser = await chromium.launch({ executablePath: homedir() + '/AppData/Local/ms-playwright/chromium_headless_shell-1255/chrome-headless-shell-win64/chrome-headless-shell.exe' })
for (const s of sizes.map(Number)) {
  const page = await browser.newPage({ viewport: { width: s, height: s } })
  await page.setContent(`<html><body style="margin:0;background:transparent">${svg.replace('<svg ', `<svg style="display:block;width:${s}px;height:${s}px" `)}</body></html>`)
  await page.screenshot({ path: `${prefix}_${s}.png`, omitBackground: true })
  await page.close()
}
await browser.close()
