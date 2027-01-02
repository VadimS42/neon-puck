// Power-ups (one-match boosts). Objects, no plate behind them.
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
