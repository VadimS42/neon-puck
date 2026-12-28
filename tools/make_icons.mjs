// Draws every icon in the game: powers, passives, power-ups, gear, interface,
// main menu and the app icon. All original vector art (tools/icons/*.mjs).
//   node tools/make_icons.mjs [contact sheet.png]
// Needs Playwright with Chromium (npm i playwright). To swap in an artist's
// version, replace the PNG with one of the same name.
import { mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { reset, takeDefs } from './icons/lib.mjs'
import { powers, passives, badge } from './icons/powers.mjs'
import { powerups, gear } from './icons/items.mjs'
import { icons } from './icons/ui.mjs'
import { menu, app } from './icons/menu.mjs'

const { chromium } = createRequire(import.meta.url)('playwright')
const UI = join(dirname(fileURLToPath(import.meta.url)), '..', 'art', 'ui')
const jobs = []
// `pad` leaves room round the 100x100 drawing for the glow.
const add = (file, px, glow, pad, draw) => {
  reset()
  const body = draw()
  const f = glow ? `style="filter:drop-shadow(0 0 1.6px ${glow}) drop-shadow(0 0 3px ${glow}99)"` : ''
  jobs.push({ file, px, svg: `<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}" viewBox="${-pad} ${-pad} ${100 + 2 * pad} ${100 + 2 * pad}">${takeDefs()}<g ${f}>${body}</g></svg>` })
}
for (const [k, [c, d]] of Object.entries(powers)) add(`powers/${k}.png`, 256, c, 5, () => badge.powers(c, d(c)))
for (const [k, [c, d]] of Object.entries(passives)) add(`passives/${k}.png`, 256, c, 5, () => badge.passives(c, d(c)))
for (const [k, [c, d]] of Object.entries(powerups)) add(`powerups/${k}.png`, 256, c, 6, () => d(c))
for (const [k, [c, d]] of Object.entries(gear)) add(`gear/${k}.png`, 256, c, 6, () => d(c))
for (const [k, [c, d]] of Object.entries(icons)) add(`icons/${k}.png`, 128, c, 4, () => d(c))
for (const [k, [c, d]] of Object.entries(menu)) add(`menu/${k}.png`, 512, c, 6, () => d(c))
add('../../icon.png', 512, '', 0, app)

const browser = await chromium.launch()
const page = await browser.newPage({ viewport: { width: 1600, height: 900 } })
for (const px of [128, 256, 512]) {
  const set = jobs.filter(j => j.px === px)
  await page.setContent(`<!doctype html><style>body{margin:0;display:flex;flex-wrap:wrap}svg{display:block}</style>` + set.map((j, i) => `<div id="i${i}">${j.svg}</div>`).join(''))
  for (const [i, j] of set.entries()) {
    const to = join(UI, j.file)
    mkdirSync(dirname(to), { recursive: true })
    writeFileSync(to, await page.locator('#i' + i).screenshot({ omitBackground: true }))
  }
}
if (process.argv[2]) {
  await page.setContent(`<style>body{margin:0;padding:10px;background:#21173B;color:#B8A8D8;font:11px sans-serif;display:flex;flex-wrap:wrap;gap:8px}div{width:118px;text-align:center}svg{width:110px;height:110px}</style>` +
    jobs.map(j => `<div>${j.svg}${j.file.replace('.png', '')}</div>`).join(''))
  await page.screenshot({ path: process.argv[2], fullPage: true })
}
await browser.close()
console.log(`${jobs.length} icons written`)
