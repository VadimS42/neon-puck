// Power-ups (one-match boosts) and gear. Objects, no plate behind them.
import { C, light, deep, solid, flat, tube, stroke, at, circ, ell, rrect, star, HEART, BOLT, puck, mallet, grad, radial, clip } from './lib.mjs'

export const wing = c => solid('M0 14C14 14 27 9 35 0C30 1 27 0 27 0C35 -4 41 -11 43 -20C37 -16 32 -16 32 -16C38 -21 41 -28 41 -36C27 -25 6 -24 0 -4Z', c, { top: '#fff', bot: c }) +
  stroke('M8 4C17 3 23 0 28 -5M9 -5C18 -7 26 -12 31 -18', deep(c, 0.3), 2.6, 'opacity=".55"')

const spiral = (R, turns) => { let d = ''; for (let i = 0; i <= 90; i++) { const a = i / 90 * turns * 2 * Math.PI, r = R * i / 90; d += (i ? 'L' : 'M') + (Math.cos(a) * r).toFixed(1) + ' ' + (Math.sin(a) * r).toFixed(1) } return d }

export const powerups = {
  energy: [C.cyan, () => at(50, 50, 1, solid('M-23 -30L-18 -38H18L23 -30V30L18 38H-18L-23 30Z', C.cyan, { fill: grad('#1E8FD0', '#0B4C8C', 'h') }) +
    flat('M-23 -30L-18 -38H-6V38H-18L-23 30Z', '#fff', 'opacity=".28"') + flat('M-23 -20H23V20H-23Z', grad('#2B1259', '#160833')) + flat('M-23 -23H23V-19H-23ZM-23 19H23V23H-23Z', C.pink) +
    solid(ell(0, -38, 18, 5), '#E9F6FF', { bot: '#93B7D6', w: 3 }) + stroke(ell(1, -38, 6, 1.8), '#4E7DA3', 2.4) + at(0, 0, 0.56, solid(BOLT, C.gold, { top: '#FFF3B0', w: 5 })), 9)],
  grip: ['#3FD7FF', () => solid('M20 62C20 80 38 90 58 88L90 85V71L64 74Z', '#D5DDF5', { bot: '#8FA0CE' }) + solid(circ(46, 47, 35), '#fff', { bot: '#B9C6EA' }) +
    [29.5, 25, 20.5].map(r => stroke(circ(46, 47, r), '#8C9BCB', 1.8, 'opacity=".7"')).join('') + solid(circ(46, 47, 16), C.cyan, { w: 0 }) + flat(circ(46, 47, 11), '#150A2A') +
    stroke('M22 33A28 28 0 0 1 37 20', '#fff', 5) + stroke('M72 80V76M79 79V75', '#5B6AA0', 2.5)],
  spotlight: [C.gold, () => flat('M34 42L4 96H96L66 42Z', grad('#FFF3B0', '#FFC94F00')) + flat('M42 42L26 96H74L58 42Z', grad('#FFFFFF', '#FFF3B000'), 'opacity=".8"') + flat(ell(50, 91, 34, 6), '#FFF3B0', 'opacity=".75"') +
    tube('M26 32V14H74V32', '#9C92CC', 6, { core: false }) + solid('M34 14H66L72 40C72 46 28 46 28 40Z', '#6A5FA8', { top: '#C9C1F0', bot: '#463A80' }) + solid(ell(50, 41, 22, 6.5), '#FFF6CC', { bot: C.gold, w: 3 }) + flat('M38 18H43L40 33H35Z', '#fff', 'opacity=".5"')],
  hype: [C.purple, () => at(50, 50, 1, solid(rrect(-41, -28, 82, 56, 7), C.purple, { bot: '#6B35C9' }) + flat(rrect(-34, -22, 68, 33, 4), grad('#FFE27A', C.pink)) + flat('M-34 -10H34V-6H-34ZM-34 -1H34V3H-34Z', '#fff', 'opacity=".5"') +
    solid(rrect(-24, -13, 48, 19, 9), '#2A1259', { fill: '#1C0C3F', w: 2 }) + [-14, 14].map(x => flat(circ(x, -3.5, 6.5), '#fff') + flat(star(x, -3.5, 5, 2.4, 6), '#1C0C3F')).join('') +
    solid('M-22 28L-18 16H18L22 28Z', '#4B2296', { w: 2 }) + flat(circ(-9, 23, 2.4), '#fff') + flat(circ(9, 23, 2.4), '#fff'), -10)],
  wink: [C.pink, () => at(50, 52, 1.2, solid(HEART, C.pink) + flat(ell(-19, -18, 8, 5), '#fff', 'opacity=".75" transform="rotate(-35 -19 -18)"') +
    flat(ell(-13, -4, 5, 7), C.dark) + flat(circ(-11.4, -6.6, 2.1), '#fff') + stroke('M6 -3Q13 -10 21 -4M21 -4L25 -8M18 -7L20 -11.5', C.dark, 3.8) + stroke('M-9 9Q2 18 13 8', C.dark, 3.8) + flat('M0 12.5Q8 13 11 9.5C12 18 4 20 0 12.5Z', '#FFD3E2')) + at(86, 21, 0.28, solid(HEART, '#FFC1D6', { w: 9 }), 14)],
  sugar: ['#5BE38F', () => at(50, 50, 1, solid(rrect(-4, 16, 8, 32, 3), '#fff', { bot: '#C9CFEA' }) + solid(circ(0, -10, 32), '#fff', { bot: '#FFD6E6' }) +
    `<g transform="translate(0 -10)">${stroke(spiral(27.5, 2.6), C.pink, 8.5)}${stroke(spiral(27.5, 2.6), C.green, 3)}</g>` + stroke('M-22 -24A27 27 0 0 1 -8 -36', '#fff', 5) , 16) + at(82, 74, 0.44, solid(BOLT, C.gold, { w: 9 }))],
  comeback: [C.orange, () => at(62, 50, 0.95, wing('#9FE8FF'), 0) + `<g transform="translate(38 50) scale(-.95 .95)">${wing('#9FE8FF')}</g>` + at(50, 56, 0.86, solid(HEART, C.orange, { top: '#FFE27A', bot: '#FF4F4F' }) + flat(ell(-18, -15, 7, 5), '#fff', 'opacity=".8" transform="rotate(-30 -18 -15)"') + at(1, 0, 0.5, solid(BOLT, '#fff', { bot: '#FFF3B0', w: 7 })))],
}

// --- Gear: one drawing per slot, dressed up by tier ----------------------
const glove = (c, o = {}) => at(50, 50, 1.02, solid('M-17 40V30C-25 21 -38 9 -41 1C-43 -5 -36 -9 -31 -5L-21 5V-26A5.5 5.5 0 0 1 -10 -26V-31A5.5 5.5 0 0 1 1 -31V-29A5.5 5.5 0 0 1 12 -28V-20A5.2 5.2 0 0 1 22.5 -19V12C22.5 22 19 27 17 31V40Z', c, { bot: o.bot || deep(c, 0.3) }) +
  stroke('M-10 -24V-4M1 -28V-4M12 -20V-3', o.seam || deep(c, 0.45), 2.8) + (o.palm || '') + (o.cuff ? solid(rrect(-21, 28, 42, 14, 4), o.cuff, { w: 3 }) : '') + (o.over || ''), 0)
const SHOE = 'M-40 -20C-34 -15 -27 -15 -20 -22L-14 -22C-6 -8 6 0 22 3C36 6 41 12 41 22H-40Z'
const shoe = (c, o = {}) => at(50, 52, 1.02, solid('M-42 18H42V26A6 6 0 0 1 36 32H-36A6 6 0 0 1 -42 26Z', o.sole || '#fff', { bot: o.sole ? deep(o.sole, 0.3) : '#B9BEE0' }) + solid(SHOE, c, { bot: o.bot || deep(c, 0.25) }) +
  `<g clip-path="${clip(SHOE)}">${o.toe ? flat('M22 0H45V24H26C28 14 26 7 22 0Z', o.toe) : ''}${o.heel ? flat('M-42 -24H-28C-30 -8 -30 8 -26 24H-42Z', o.heel) : ''}</g>` + (o.over || '') +
  stroke('M-9 -13L-1 -18M-2 -6L6 -12M7 -1L14 -8', o.lace || '#fff', 4))
const paddle = (c, o) => at(50, 53, 1.28, mallet(c, o))
const gem = (x, y, s) => at(x, y, s, solid('M-15 -8L-8 -16H8L15 -8L0 12Z', C.pink, { top: '#FFD6E6' }) + stroke('M-15 -8H15M-6 -8L0 11L6 -8L0 -16Z', '#fff', 1.6, 'opacity=".8"'))
const weave = [-24, -16, -8, 0, 8, 16, 24].map(x => stroke(`M${x - 5} 20L${x + 5} 1`, '#7F86A8', 1.7, 'opacity=".55"')).join('')

export const gear = {
  paddle_1: ['#8FA3C8', () => paddle('#8FA3C8', {})],
  paddle_2: ['#FF6B6B', () => paddle('#E8505B', { knob: '#F3E6D0', rim: '#FFE3D0', base: stroke(ell(0, 13, 32, 13), '#FFF3E0', 4.5, 'stroke-dasharray="1.5 6" clip-path="inset(50% 0 0 0)"') })],
  paddle_3: ['#9FB4E8', () => paddle('#3A3F5C', { knob: '#565D85', rim: C.cyan, base: weave })],
  paddle_4: [C.gold, () => paddle('#2F6BFF', { knob: C.gold, rim: C.gold, base: at(-17, 13, 1, flat(star(0, 0, 4.4, 2), '#fff')) + at(17, 13, 1, flat(star(0, 0, 4.4, 2), '#fff')) + at(0, 18.5, 1, flat(star(0, 0, 4.4, 2), '#fff')) })],
  paddle_5: [C.pink, () => paddle(C.pink, { knob: '#8C35E0', rim: '#FFE27A', over: solid('M-16 -27L-19 -42L-8 -34L0 -45L8 -34L19 -42L16 -27C8 -23 -8 -23 -16 -27Z', C.gold, { top: '#FFF3B0', w: 3.5 }) + flat(circ(0, -30, 2.6), C.cyan) })],
  grip_1: ['#FFC9A3', () => glove('#FFCFAE', { bot: '#E8956B', seam: '#C97048' })],
  grip_2: ['#E8EEFF', () => glove('#F4F6FF', { bot: '#B8C2E6', cuff: C.red, seam: '#9AA6D2' })],
  grip_3: [C.orange, () => glove('#B9713C', { bot: '#6E3A1B', cuff: '#4B2712', seam: '#4B2712', palm: stroke('M-14 8C-6 4 8 4 16 8', '#F2C08E', 2.6, 'stroke-dasharray="3 4"'), over: flat(circ(12, 35, 3.4), C.gold) })],
  grip_4: ['#4F8BFF', () => glove('#3E7BFF', { bot: '#1D3FA8', cuff: C.gold, seam: '#14307F', palm: flat('M-15 4L4 14L17 4V11L4 21L-15 11Z', C.gold) })],
  grip_5: [C.purple, () => glove('#4A2A8C', { bot: '#1D0D45', cuff: C.pink, seam: C.pink, palm: flat('M7 3A11 11 0 1 0 12 20A9 9 0 0 1 7 3Z', '#FFE27A') + flat(star(12, 6, 4, 1.7, 4), '#fff') })],
  shoes_1: ['#B98A66', () => shoe('#8A5A3C', { sole: '#3B2A38', lace: '#F2C08E', toe: '#6E4229' })],
  shoes_2: ['#FF6B6B', () => shoe('#F0464F', { toe: '#fff', over: solid(circ(-22, 0, 8), '#fff', { w: 0 }) + flat(star(-22, 0, 6.5, 2.8), '#2F6BFF') })],
  shoes_3: ['#4F8BFF', () => shoe('#F4F6FF', { bot: '#C3CDF0', toe: '#3E7BFF', heel: '#3E7BFF', lace: '#3E7BFF', over: stroke('M-22 12C-8 14 4 12 14 4', C.gold, 5) })],
  shoes_4: [C.cyan, () => shoe('#2CC4F2', { bot: '#1B6FD0', toe: '#fff', heel: C.pink, over: `<g transform="translate(-20 6) scale(-.62 .62) rotate(-6)">${wing('#CFF5FF')}</g>` })],
  charm_1: ['#8E86B8', () => stroke(circ(50, 50, 32), '#8E86B8', 6, 'stroke-dasharray="11 10.2"') + stroke('M38 62L62 38', '#8E86B8', 6)],
  charm_2: ['#FF6B6B', () => solid(star(50, 50, 42, 35, 16), '#C9D2F0', { bot: '#7480B0' }) + solid(circ(50, 50, 29), C.red, { bot: '#B81E3C', w: 2 }) + flat(star(50, 51, 19, 8.5), '#fff') + stroke('M27 40A26 26 0 0 1 40 27', '#fff', 4.5, 'opacity=".75"')],
  charm_3: [C.pink, () => stroke(circ(38, 24, 15), C.dark, 11) + stroke(circ(38, 24, 15), '#D5DDF5', 6) + tube('M46 37L52 47', '#A9B4DC', 5, { core: false }) + solid(rrect(30, 45, 52, 45, 12), '#2A1259', { fill: '#1C0C3F' }) + stroke(rrect(34, 49, 44, 37, 9), C.cyan, 4) + at(56, 68, 0.42, flat(HEART, C.pink) + stroke(HEART, '#FFD6E6', 5))],
  charm_4: [C.gold, () => solid(circ(50, 50, 41), C.gold, { top: '#FFF0A8', bot: '#D98A14' }) + stroke(circ(50, 50, 33), '#B56A0C', 3.4) + solid('M42 32H58V42H68V58H58V68H42V58H32V42H42Z', '#B56A0C', { fill: '#B56A0C', w: 0 }) + flat(circ(50, 50, 8), '#FFE27A') + stroke('M23 38A30 30 0 0 1 38 23', '#fff', 5)],
  charm_5: ['#FFE27A', () => stroke(circ(50, 62, 25), C.dark, 16) + stroke(circ(50, 62, 25), C.gold, 11) + stroke('M28 54A24 24 0 0 0 30 76', '#FFF3B0', 4) + solid('M35 38H65L60 48H40Z', C.gold, { bot: '#D98A14' }) + gem(50, 26, 1.35) + stroke('M81 13V25M75 19H87', '#fff', 3.6)],
}
