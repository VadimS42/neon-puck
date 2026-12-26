// Interface icons: chunky two-tone glyphs that still read at 18 px, plus the
// tips coin, hearts and cups.
import { C, light, deep, solid, flat, tube, stroke, at, circ, ell, rrect, star, HEART, BOLT, puck, mallet, head, grad } from './lib.mjs'

const W = '#F6EEFF', S = '#B9A6EC'
const body = (d, o = {}) => solid(d, S, { top: '#fff', bot: S, w: 7, ...o })
const line = (d, c = W, w = 11) => tube(d, c, w, { core: false, pad: 7 })
const gearPath = (R, r, k, bite) => { let d = ''; for (let i = 0; i < k; i++) { const a = i / k * 360; for (const [q, off] of [[r, -bite - 5], [R, -bite], [R, bite], [r, bite + 5]]) { const t = (a + off) * Math.PI / 180; d += (d ? 'L' : 'M') + (Math.cos(t) * q).toFixed(1) + ' ' + (Math.sin(t) * q).toFixed(1) } } return d + 'Z' }
const cup = (a, b, badge) => tube('M27 27H14C14 45 22 52 34 52M73 27H86C86 45 78 52 66 52', b, 6.5, { core: false }) +
  solid('M44 58H56L58 76H42Z', b, { bot: deep(b, 0.2) }) + solid(rrect(27, 75, 46, 14, 4), a, { bot: deep(b, 0.2) }) +
  solid('M25 13H75C75 42 68 62 50 64C32 62 25 42 25 13Z', a, { top: light(a, 0.7), bot: b }) + flat('M32 18H39C39 35 41 45 45 53C36 47 32 35 32 18Z', '#fff', 'opacity=".55"') + badge
const speaker = () => body('M12 38H28L48 20V80L28 62H12Z')
const note = c => line('M37 73V26L74 17V64', c, 8) + solid(ell(28, 74, 12, 9.5), c) + solid(ell(65, 65, 12, 9.5), c)
const slash = line('M20 82L80 18', C.red, 8)
const arc = (d, c = C.cyan) => line(d, c, 8)

export const icons = {
  coin: [C.gold, () => solid(circ(50, 50, 43), C.gold, { top: '#FFF0A8', bot: '#E8961A' }) + stroke(circ(50, 50, 34), '#C27810', 3.6) + flat('M31 32H69V44H56.5V71H43.5V44H31Z', '#A85F08') + flat('M31 29.5H69V41.5H56.5V68.5H43.5V41.5H31Z', '#FFF6CC') + stroke('M20 41A31 31 0 0 1 37 21', '#fff', 5)],
  heart_full: [C.pink, () => at(50, 51, 1.32, solid(HEART, C.pink, { top: '#FF9CC0', bot: '#E81E63' }) + flat(ell(-18, -16, 8, 5.4), '#fff', 'opacity=".9" transform="rotate(-35 -18 -16)"'))],
  heart_empty: ['', () => at(50, 51, 1.32, solid(HEART, '#2A1D4F', { fill: '#1B1136', w: 5 }) + stroke(HEART, '#6A559E', 4.4) + stroke('M-3 -14L5 -4L-5 4L3 14', '#6A559E', 4))],
  exit: ['', () => solid('M20 12H62V88H20Z', S, { top: '#fff', bot: S, w: 7 }) + flat('M29 21H53V79H29Z', C.dark) + flat('M29 21L46 28V86L29 79Z', grad(C.pink, deep(C.pink, 0.4))) + flat(circ(41, 55, 3), '#fff') + line('M62 50H82', C.cyan, 9) + head(87, 50, 0, C.cyan, 1.15)],
  forward: ['', () => body('M12 20L46 50L12 80ZM50 20L86 50L50 80Z')],
  gear: ['', () => at(50, 50, 1, solid(gearPath(43, 31, 8, 8), S, { top: '#fff', bot: S, w: 6 }) + flat(circ(0, 0, 18), C.dark) + flat(circ(0, 0, 12), C.cyan))],
  home: ['', () => body('M50 12L90 48H78V86H22V48H10Z') + flat('M41 86V62H59V86Z', C.pink)],
  info: ['', () => solid(circ(50, 50, 42), C.cyan, { w: 6 }) + flat(circ(50, 29, 7), '#fff') + flat(rrect(43.5, 42, 13, 35, 4), '#fff')],
  question: ['', () => solid(circ(50, 50, 42), C.gold, { bot: C.orange, w: 6 }) + stroke('M36 38C36 20 66 21 65 39C64 50 51 49 50 60', '#fff', 11) + flat(circ(50, 76, 6.5), '#fff')],
  back: ['', () => line('M34 34H62A21 21 0 0 1 62 76H30', W, 12) + solid('M8 34L40 10V58Z', S, { top: '#fff', w: 7 })],
  restart: ['', () => line('M76 31A34 34 0 1 0 84 54', W, 12) + solid('M88 12V44H56Z', S, { top: '#fff', w: 7 })],
  right: ['', () => line('M34 16L68 50L34 84', W, 14)],
  left: ['', () => line('M66 16L32 50L66 84', W, 14)],
  play: ['', () => body('M24 12L86 50L24 88Z')],
  pause: ['', () => body(rrect(18, 14, 24, 72, 6) + rrect(58, 14, 24, 72, 6))],
  check: ['', () => line('M16 54L40 78L84 24', C.green, 14)],
  close: ['', () => line('M22 22L78 78M78 22L22 78', C.red, 14)],
  lock: ['', () => line('M32 46V32A18 18 0 0 1 68 32V46', W, 10) + solid(rrect(18, 44, 64, 46, 9), C.gold, { bot: '#E8961A', w: 7 }) + flat(circ(50, 62, 7), C.dark) + flat('M46.5 64H53.5L56 79H44Z', C.dark)],
  star: ['', () => solid(star(50, 54, 45, 20), C.gold, { top: '#FFF0A8', bot: '#F09A1A', w: 7 })],
  shop: ['', () => line('M34 38V28A16 16 0 0 1 66 28V38', C.gold, 8) + body('M16 34H84L78 90H22Z') + at(50, 64, 0.62, puck(C.ink, C.pink))],
  bolt: ['', () => at(50, 50, 1.2, solid(BOLT, C.gold, { top: '#FFF3B0', bot: C.orange, w: 6 }))],
  heat: ['', () => solid('M50 6C54 28 82 38 82 62C82 82 67 94 50 94C33 94 18 82 18 62C18 48 27 42 31 28C36 36 40 38 45 38C41 26 43 14 50 6Z', C.red, { top: '#FFB03A', bot: '#FF4326', w: 6 }) + flat('M51 44C54 56 67 60 67 73C67 83 59 88 50 88C41 88 33 82 33 73C33 65 39 62 41 55C45 59 47 60 49 59C48 53 48 49 51 44Z', C.gold)],
  view: ['', () => solid(rrect(8, 30, 58, 46, 9), S, { top: '#fff', w: 7 }) + solid('M66 48L92 32V74L66 58Z', C.cyan, { w: 7 }) + solid(circ(24, 22, 12), S, { top: '#fff', w: 6 }) + solid(circ(50, 20, 14), S, { top: '#fff', w: 6 }) + flat(circ(37, 53, 10), C.pink)],
  sound_on: ['', () => speaker() + arc('M60 36A20 20 0 0 1 60 64') + arc('M72 22A38 38 0 0 1 72 78')],
  sound_off: ['', () => speaker() + line('M62 38L86 62M86 38L62 62', C.red, 9)],
  music_on: ['', () => note(C.pink)],
  music_off: ['', () => note(S) + slash],
  track: ['', () => solid(circ(50, 50, 43), '#3A2A70', { top: '#6A55B0', bot: '#22143F', w: 6 }) + stroke(circ(50, 50, 33), '#8F7BD6', 2.6) + stroke(circ(50, 50, 25), '#8F7BD6', 2.6) + flat(circ(50, 50, 16), C.pink) + flat(circ(50, 50, 5), '#fff') + stroke('M22 38A30 30 0 0 1 38 22', '#fff', 5)],
  screen: ['', () => line('M12 34V14H34M66 14H88V34M88 66V86H66M34 86H12V66', W, 10) + flat(rrect(32, 34, 36, 32, 5), C.cyan)],
  graphics: ['', () => solid(rrect(8, 16, 84, 56, 8), S, { top: '#fff', w: 7 }) + flat(rrect(17, 25, 66, 38, 3), '#1B0B3A') + `<path d="M31 63A19 19 0 0 1 69 63Z" fill="${grad(C.gold, C.pink)}"/>` + line('M34 86H66', W, 8)],
  touch: ['', () => stroke(circ(42, 26, 19), C.cyan, 6) + solid('M35 26A7 7 0 0 1 49 26V48L74 54A10 10 0 0 1 81 65L77 92H43L23 66A7.5 7.5 0 0 1 34 56L35 57Z', S, { top: '#fff', w: 7 })],
  joystick: ['', () => solid('M12 70H88V84A6 6 0 0 1 82 90H18A6 6 0 0 1 12 84Z', S, { top: '#fff', w: 7 }) + line('M50 70L58 38', W, 10) + solid(circ(60, 27, 18), C.pink, { w: 7 }) + flat(ell(24 + 30, 21, 5, 4), '#fff')],
  talk: ['', () => body('M18 14H82A10 10 0 0 1 92 24V60A10 10 0 0 1 82 70H48L28 90V70H18A10 10 0 0 1 8 60V24A10 10 0 0 1 18 14Z') + flat(circ(30, 42, 6.5), C.pink) + flat(circ(50, 42, 6.5), C.pink) + flat(circ(70, 42, 6.5), C.pink)],
  shield: ['', () => solid('M50 6L88 20V50C88 72 70 86 50 95C30 86 12 72 12 50V20Z', C.cyan, { w: 6 }) + stroke('M31 50L45 65L70 35', '#fff', 11)],
  flask: ['', () => solid('M38 10H62V38L86 80A9 9 0 0 1 78 92H22A9 9 0 0 1 14 80L38 38Z', S, { top: '#fff', w: 7 }) + flat('M34 58H66L77 78A5 5 0 0 1 72 85H28A5 5 0 0 1 23 78Z', C.green) + flat(circ(42, 72, 4.5), '#fff') + flat(circ(57, 67, 3.2), '#fff') + line('M34 10H66', W, 7)],
  trash: ['', () => body('M20 32H80L74 92H26Z') + line('M12 26H88', C.red, 9) + line('M38 24V12H62V24', C.red, 7) + stroke('M40 46L42 78M60 46L58 78', C.dark, 6)],
  scene: ['', () => solid(rrect(20, 10, 66, 70, 6), C.pink, { w: 7 }) + solid(rrect(10, 20, 66, 70, 6), S, { top: '#fff', w: 7 }) + flat(rrect(19, 29, 48, 40, 3), grad('#3A1A6E', C.pink)) + at(43, 49, 0.46, flat(HEART, '#fff'))],
  bag: ['', () => solid('M18 40A32 28 0 0 1 82 40V86H18Z', C.pink, { w: 7 }) + solid(rrect(30, 58, 40, 24, 5), '#FFC1D6', { w: 4 }) + line('M38 14A12 12 0 0 1 62 14', W, 7) + stroke('M20 46H80', C.dark, 5) + flat(rrect(44, 41, 12, 11, 3), C.gold)],
  trophy: [C.gold, () => cup('#FFC94F', '#E8961A', flat(star(52, 33, 11, 4.8), '#fff'))],
  cup_bronze: ['#D8925A', () => cup('#E8A06A', '#9A5528', flat(star(51, 34, 9.5, 4.2), '#fff'))],
  cup_silver: ['#CFD8E8', () => cup('#DDE5F5', '#8794BA', flat(star(43.5, 34, 7.5, 3.3) + star(58.5, 34, 7.5, 3.3), '#4B5680'))],
  cup_gold: [C.gold, () => cup('#FFC94F', '#E8961A', flat(star(50, 26, 7, 3.1) + star(41.5, 41, 7, 3.1) + star(58.5, 41, 7, 3.1), '#fff'))],
}
