// Powers (chamfered plate) and the girls' passives (round token).
import { C, light, deep, solid, flat, tube, stroke, at, circ, ell, rrect, star, HEART, BOLT, puck, mallet, head, plate, token, grad } from './lib.mjs'

const FLAME = 'M50 14C53 30 76 38 76 60C76 76 64 86 50 86C36 86 24 76 24 60C24 49 31 44 34 33C38 39 41 41 45 41C42 31 44 21 50 14Z'
const FLAME_IN = 'M51 40C53 50 65 54 65 66C65 76 58 81 50 81C42 81 35 76 35 67C35 60 40 57 42 51C45 54 47 55 49 54C48 49 49 44 51 40Z'
const flame = (a, b, c) => solid(FLAME, a, { top: b, bot: a }) + flat(FLAME_IN, grad(light(c, 0.7), c))
const tri = (x, y, rot, c, s = 1) => at(x, y, s, solid('M13 0L-8 -12V12Z', c), rot)

export const powers = {
  sticky: ['#6BEA5A', c => at(50, 60, 1.12, puck(C.ink, C.cyan)) +
    solid('M19 43C19 25 34 19 50 19C66 19 81 25 81 43V56A5 5 0 0 1 71 56V53A4 4 0 0 0 63 53V74A6 6 0 0 1 51 74V55A4 4 0 0 0 43 55V64A5.5 5.5 0 0 1 32 64V52A3.5 3.5 0 0 0 28 52V54A4.5 4.5 0 0 1 19 54Z', c) +
    flat('M28 38C30 30 39 27 46 27C39 31 35 34 34 40A3 3 0 0 1 28 38Z', '#fff', 'opacity=".85"')],
  smash: [C.gold, c => solid(star(50, 50, 39, 21, 9, -80), C.orange, { top: '#FFE27A', bot: '#FF6A2B' }) +
    flat(star(50, 50, 27, 16, 9, -80), '#FFF6D0') + at(50, 52, 0.82, puck('#FF4F6B', '#FFE9B0'), -18)],
  magnet: ['#FF4F6B', c => solid('M23 55V41A27 27 0 0 1 77 41V55H60V41A10 10 0 0 0 40 41V55Z', c) +
    flat('M23 46H40V55H23ZM60 46H77V55H60Z', '#fff') + stroke('M30 40A20 20 0 0 1 42 23', '#fff', 3.5, 'opacity=".7"') +
    stroke('M31 63V69M69 63V69', C.cyan, 4.5) + at(50, 74, 0.62, puck(C.ink, C.pink))],
  slowmo: [C.cyan, c => solid(rrect(43, 14, 14, 12, 3), c) + solid('M71 25L79 33L74 38L66 30Z', c) + solid(circ(50, 55, 30), c) +
    flat(circ(50, 55, 22.5), '#0F1D3E') + flat('M50 55V32.5A22.5 22.5 0 0 1 69.5 66.2Z', c, 'opacity=".55"') +
    stroke('M50 55V40M50 55L61 61', '#fff', 5) + flat(circ(50, 55, 4), C.pink)],
  burnout: ['#FF7A2F', c => flame('#FF4326', '#FFB03A', '#FFD84F')],
  powerstrike: [C.orange, c => stroke('M20 74L12 80M28 82L24 90M17 62L8 63', '#FFE27A', 5) +
    at(52, 50, 1, solid(rrect(-5, -8, 10, 48, 4), '#C98A5A', { top: '#F2C08E', bot: '#8A5230' }) +
      solid(rrect(-29, -32, 58, 27, 5), c, { top: '#FFE0B0', bot: '#E0701B' }) + flat('M-29 -26a6 6 0 0 1 6 -6h4v27h-4a6 6 0 0 1 -6 -6ZM29 -26a6 6 0 0 0 -6 -6h-4v27h4a6 6 0 0 0 6 -6Z', '#fff', 'opacity=".45"'), -42)],
  repel: ['#3DE8FF', c => tube('M22 40A32 32 0 0 1 78 40', c, 6) + stroke('M31 47A22 22 0 0 1 69 47', light(c, 0.5), 4, 'opacity=".8"') +
    at(50, 66, 0.82, mallet(C.pink)) + tri(50, 19, -90, '#fff', 0.72) + tri(17, 29, -145, '#fff', 0.62) + tri(83, 29, -35, '#fff', 0.62)],
  swerve: ['#FF5E7A', c => tube('M24 74C46 74 26 40 50 40C62 40 66 36 66 34', c, 10) + head(70, 27, -60, c, 1.15) + at(27, 73, 0.56, puck(C.ink, c)) +
    stroke('M45 74C58 72 52 58 64 56', C.gold, 3.5, 'stroke-dasharray="1 7"')],
  decoy: ['#7CFF4F', c => `<g opacity=".45">${at(29, 44, 0.62, ghost(c))}${at(71, 44, 0.62, ghost(c))}</g>` + at(50, 52, 1, ghost(c, 1))],
  vanish: ['#FF6FD8', c => solid('M12 50Q50 12 88 50Q50 88 12 50Z', '#fff', { bot: '#E6D3FF' }) + flat(circ(50, 50, 17), grad(light(c, 0.3), deep(c, 0.3))) +
    flat(circ(50, 50, 8), C.dark) + flat(circ(44, 44, 4), '#fff') + tube('M22 78L78 22', c, 7)],
  recall: ['#9F8CFF', c => tube('M76 66A29 29 0 1 0 24 62', c, 10) + head(27, 74, 62, c, 1.2) + at(52, 56, 0.66, puck(C.ink, C.pink))],
  hex: ['#B04FFF', c => solid('M50 16C71 16 82 31 82 47C82 58 77 64 71 68V78A5 5 0 0 1 66 83H34A5 5 0 0 1 29 78V68C23 64 18 58 18 47C18 31 29 16 50 16Z', '#E9D6FF', { top: '#fff', bot: '#B98CF0' }) +
    flat(ell(36, 49, 9.5, 10.5), C.dark) + flat(ell(64, 49, 9.5, 10.5), C.dark) + flat(circ(36, 50, 5), '#FF3FD0') + flat(circ(64, 50, 5), '#FF3FD0') +
    flat('M50 57L55 66H45Z', C.dark) + stroke('M42 74V83M50 74V83M58 74V83', C.dark, 3.4)],
  intercept: ['#CFE3FF', c => `<g opacity=".35">${at(27, 50, 0.95, flat(BOLT, C.cyan))}</g><g opacity=".65">${at(40, 50, 0.98, flat(BOLT, C.cyan))}</g>` +
    at(57, 50, 1.02, solid(BOLT, '#fff', { top: '#fff', bot: '#9FE8FF' }))],
  steer: ['#4F8BFF', c => stroke('M36 24A20 20 0 0 1 64 24M42 31A11 11 0 0 1 58 31', C.cyan, 4.5) + tube('M50 34V44', light(c, 0.4), 4, { core: false }) +
    solid('M31 42H69C81 42 88 58 87 70C86 81 75 82 69 74L65 69H35L31 74C25 82 14 81 13 70C12 58 19 42 31 42Z', c) +
    flat('M29 48h6v5h5v6h-5v5h-6v-5h-5v-6h5Z', '#fff') + flat(circ(64, 60, 4), C.gold) + flat(circ(73, 53, 4), C.pink)],
  twins: ['#A97BFF', c => tube('M76 33H42', C.cyan, 9) + head(31, 33, 180, C.cyan, 1.15) + tube('M24 67H58', C.pink, 9) + head(69, 67, 0, C.pink, 1.15) + at(50, 51, 0.5, puck(C.ink, C.gold))],
  twin_pull: ['#3DE8FF', c => [45, 135, 225, 315].map(a => tri(50 + Math.cos(a * Math.PI / 180) * 32, 50 + Math.sin(a * Math.PI / 180) * 32, a + 180, c, 0.95)).join('') + at(50, 51, 0.72, puck(C.ink, C.cyan))],
  twin_push: [C.pink, c => stroke(circ(50, 50, 21), light(c, 0.3), 3.5, 'opacity=".75"') + [0, 90, 180, 270].map(a => tri(50 + Math.cos(a * Math.PI / 180) * 29, 50 + Math.sin(a * Math.PI / 180) * 29, a, c, 0.95)).join('') + at(50, 51, 0.5, puck(C.ink, c))],
}

function ghost(c, main) {
  return solid('M-24 30V-6A24 24 0 0 1 24 -6V30L16 22L8 30L0 22L-8 30L-16 22Z', c, { top: '#fff', bot: main ? light(c, 0.15) : c }) +
    flat(ell(-9, -6, 4.8, 6.5), C.dark) + flat(ell(9, -6, 4.8, 6.5), C.dark) + flat(circ(-7.4, -8.5, 1.8), '#fff') + flat(circ(10.6, -8.5, 1.8), '#fff') +
    (main ? flat(ell(0, 8, 4.5, 5.5), C.dark) : '')
}

export const passives = {
  // Brooke: Shoulder Check
  knockback: [C.orange, c => solid(star(27, 50, 20, 9, 8, 0), '#FFE27A', { bot: C.red }) + at(56, 52, 0.78, mallet(C.cyan), 16) + stroke('M80 35L87 32M83 48H90M80 61L86 65', '#fff', 4)],
  // Lux and Nyx: Two Paddles
  twins: ['#3DE8FF', c => at(63, 42, 0.66, mallet(C.pink)) + at(38, 59, 0.74, mallet(C.cyan))],
  // Roxie: Tipsy
  drunk: ['#FF5E7A', c => at(50, 52, 0.94, tube('M18 -8H27A5 5 0 0 1 32 -3V11A5 5 0 0 1 27 16H18', '#E8F2FF', 6, { core: false }) +
    solid('M-22 -14H20L17 30H-19Z', C.gold, { top: '#FFE27A', bot: '#F08A1D' }) + stroke('M-10 -2L-9 20M0 -2V20M10 -2L9 20', '#fff', 3.6, 'opacity=".6"') +
    solid('M-25 -14A8 8 0 0 1 -18 -25A11 11 0 0 1 2 -28A10 10 0 0 1 19 -23A7 7 0 0 1 22 -11C16 -8 13 -12 8 -11C6 -1 -1 -2 -1 -11C-8 -8 -18 -9 -25 -14Z', '#fff', { bot: '#FFE9C7' }), 14)],
  // Ada: Glitch
  flicker: ['#7CFF4F', c => solid(rrect(20, 25, 60, 42, 6), '#DDE4FF', { bot: '#7C7FB8' }) + flat(rrect(25, 30, 50, 32, 3), '#0B1A22') + solid('M42 68H58L62 77H38Z', '#9DA2D8') +
    flat('M28 36H52V41H28ZM34 51H66V56H34Z', C.cyan) + flat('M33 38H59V43H33ZM28 49H55V53H28Z', C.pink) + flat('M31 37H55V42H31ZM31 50H60V55H31ZM62 36H71V46H62Z', c)],
  // Lily: Clingy
  clingy: ['#FF6FD8', c => at(63, 42, 0.56, solid(HEART, C.purple), 14) + at(42, 55, 0.78, solid(HEART, C.pink) + flat(ell(-17, -15, 7, 5), '#fff', 'opacity=".8" transform="rotate(-30 -17 -15)"'), -10)],
  // Hana: Third Wheel
  shadow: ['#9F8CFF', c => at(62, 42, 0.8, mallet('#4A3A85', { over: flat('M-10 -22L-2 -17L-10 -15ZM10 -22L2 -17L10 -15Z', '#FF3F6B') })) + at(37, 62, 0.62, mallet(C.cyan))],
  // Vesper: Withering
  drain: ['#B04FFF', c => at(44, 47, 0.8, `<g transform="translate(-50 -50)">${flame('#8C35E0', '#E3A8FF', '#FFB0F0')}</g>`) + tube('M72 38V62', '#fff', 7, { core: false }) + head(72, 70, 90, '#fff', 1)],
  // Nova: Wormhole
  portals: ['#4F8BFF', c => solid(ell(50, 27, 25, 8.5), C.cyan, { fill: '#0A1238' }) + stroke(ell(50, 27, 25, 8.5), C.cyan, 5) + solid(ell(50, 74, 25, 8.5), C.orange, { fill: '#2A0F14' }) + stroke(ell(50, 74, 25, 8.5), C.orange, 5) +
    stroke('M42 34V44M58 34V44', C.cyan, 3.4, 'opacity=".7"') + stroke('M42 58V66M58 58V66', C.orange, 3.4, 'opacity=".7"') + at(50, 51, 0.5, puck(C.ink, c))],
}
export const badge = { powers: plate, passives: token }
