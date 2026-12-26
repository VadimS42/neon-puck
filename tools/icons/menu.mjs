// Main menu tiles and the app icon: the detailed ones.
import { C, light, deep, mix, solid, flat, tube, stroke, at, circ, ell, rrect, star, HEART, puck, mallet, head, grad, radial, clip } from './lib.mjs'
import { wing } from './items.mjs'

const gearPath = () => { let d = ''; const k = 9; for (let i = 0; i < k; i++) for (const [q, o] of [[33, -13], [44, -7.5], [44, 7.5], [33, 13]]) { const t = (i * 40 + o) * Math.PI / 180; d += (d ? 'L' : 'M') + (Math.cos(t) * q).toFixed(1) + ' ' + (Math.sin(t) * q).toFixed(1) } return d + 'Z' }

export const menu = {
  play: [C.pink, () => stroke('M14 88L27 80M8 78L20 72M86 88L73 80M92 78L80 72', C.gold, 2.6) + at(30, 38, 0.84, mallet(C.cyan), -24) + at(70, 38, 0.84, mallet(C.pink), 24) +
    `<g opacity=".55">${flat(star(50, 70, 32, 20, 12), C.gold)}</g>` + at(50, 74, 0.95, puck('#FFFFFF', C.gold)) + stroke('M50 16V8M42 18L38 11M58 18L62 11', '#FFF3B0', 3)],
  gallery: [C.cyan, () => at(64, 42, 0.94, solid(rrect(-27, -32, 54, 64, 4), '#C9B8F5', { bot: '#8F7BD6', w: 3.5 }), 13) + at(42, 52, 1, solid(rrect(-29, -36, 58, 72, 4), '#fff', { bot: '#D9CCF7', w: 3.5 }) + flat(rrect(-23, -30, 46, 45, 2), grad('#2B1259', C.pink)) +
    `<g clip-path="${clip(rrect(-23, -30, 46, 45, 2))}">${flat(circ(0, 3, 17), grad('#FFE27A', C.orange))}${stroke('M-23 6H23M-23 11H23', '#7A1E5E', 2.4)}${flat('M-15 15C-15 2 -9 0 -5 -2C-13 -8 -12 -24 0 -24C12 -24 13 -8 5 -2C9 0 15 2 15 15Z', '#1B0B33')}</g>` + at(17, 27, 0.4, solid(HEART, C.pink, { w: 5 }), 12), -8)],
  settings: [C.cyan, () => at(50, 50, 1, solid(gearPath(), C.cyan, { top: '#C9F5FF', bot: '#1E8FD0', w: 3.5 }) + flat(circ(0, 0, 25), '#160B33') + stroke(circ(0, 0, 25), light(C.cyan, 0.5), 1.8) + at(0, 1, 0.76, puck(C.ink, C.pink)))],
  howto: [C.gold, () => solid(rrect(7, 20, 86, 60, 10), C.cyan, { fill: grad('#9FE8FF', '#1E8FD0'), w: 3.5 }) + flat(rrect(13, 26, 74, 48, 5), radial('#2B1B66', '#100828')) + stroke('M50 26V74', C.pink, 2.4) + stroke(circ(50, 50, 10), C.pink, 2.4) +
    stroke('M13 38A12 12 0 0 1 13 62M87 38A12 12 0 0 0 87 62', C.cyan, 2.4) + stroke('M27 58L48 29L70 52', C.gold, 4.4, 'stroke-dasharray="1 7"') + head(76, 58, 46, C.gold, 0.85) + at(25, 61, 0.34, mallet(C.cyan)) + flat(circ(48, 28, 3.4), '#fff')],
  credits: [C.gold, () => at(54, 60, 1, solid(rrect(-34, -14, 68, 40, 4), '#3A2A70', { top: '#5A46A0', bot: '#22143F', w: 3.5 }) + at(-34, -15, 1, solid(rrect(0, -13, 68, 13, 2), '#fff', { w: 3 }) + flat('M8 -13H20L13 0H1ZM32 -13H44L37 0H25ZM56 -13H68L61 0H49Z', '#22143F'), -11) , 6) +
    solid(star(42, 52, 36, 16.5), C.gold, { top: '#FFF0A8', bot: '#F09A1A', w: 4 }) + stroke('M42 27L48 42', '#fff', 3.4, 'opacity=".9"') + flat(circ(35, 53, 2.8), '#7A3E05') + flat(circ(49, 53, 2.8), '#7A3E05') + stroke('M37 60Q42 65 47 60', '#7A3E05', 2.8)],
  quit: [C.pink, () => solid(rrect(24, 22, 48, 70, 3), C.pink, { top: '#FFA6C6', w: 3.5 }) + flat('M31 29H65V92H31Z', grad('#0A0418', '#2B0F3E')) + flat('M65 92H31L48 62H65Z', C.gold, 'opacity=".16"') + solid('M31 29L54 37V97L31 92Z', '#8C35E0', { top: '#C99BFF', bot: '#5B1FA8', w: 3 }) + stroke('M36 41L48 45V60L36 57Z', '#E3C9FF', 2) + flat(circ(48.5, 69, 2.8), C.gold) +
    solid(rrect(31, 5, 34, 13, 3), C.green, { w: 3 }) + stroke('M39 11.5H54M50 8L55 11.5L50 15', '#0B3320', 2.6) + tube('M70 62H84', C.cyan, 5, { core: false, pad: 4 }) + head(89, 62, 0, C.cyan, 0.8)],
  shop: [C.gold, () => at(66, 27, 0.6, mallet(C.cyan), 22) + stroke('M34 40V28A14 14 0 0 1 62 28V40', C.dark, 9) + stroke('M34 40V28A14 14 0 0 1 62 28V40', '#FFF3B0', 5) + solid('M15 36H85L80 92H20Z', C.gold, { bot: '#F0861A', w: 3.5 }) + flat('M15 36H85L84 45H16Z', '#fff', 'opacity=".35"') + at(50, 67, 0.7, puck('#fff', C.pink))],
}

// The app icon: a winged puck with a halo over the synthwave sun.
export const app = () => {
  const tile = rrect(3, 3, 94, 94, 20)
  let s = flat(tile, grad('#2B0F57', '#0C0520')) + `<g clip-path="${clip(tile)}">` + flat(circ(50, 48, 31), grad('#FF9F43', '#FF3F8B'))
  for (let i = 0; i < 6; i++) s += flat(`M0 ${50 + i * 5}H100V${51 + i * 5.45}H0Z`, '#230C4B')
  s += flat('M0 74H100V100H0Z', '#12062B') + stroke('M0 74H100M0 80H100M0 88.5H100', C.cyan, 0.9, 'opacity=".6"')
  for (let x = -7; x <= 7; x++) s += stroke(`M${50 + x * 7} 74L${50 + x * 20} 100`, C.cyan, 0.8, 'opacity=".45"')
  s += '</g>' + stroke(rrect(5, 5, 90, 90, 18), grad(C.cyan, C.pink, 'd'), 3.4)
  return s + at(65, 58, 0.68, wing('#BFEFFF')) + `<g transform="translate(35 58) scale(-.68 .68)">${wing('#BFEFFF')}</g>` + at(50, 60, 0.92, puck('#FFFFFF', C.pink)) +
    stroke(ell(50, 30, 16, 5), C.dark, 7.5) + stroke(ell(50, 30, 16, 5), C.gold, 4.4) + stroke('M38 28A16 5 0 0 1 50 25', '#fff', 1.8)
}
