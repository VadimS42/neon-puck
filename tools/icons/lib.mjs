// Shared drawing helpers for the icon set. Everything is drawn in a 100x100
// box and returned as SVG text; make_icons.mjs turns it into PNGs.
export const C = {
  pink: '#FF4F8B', cyan: '#3FD7FF', gold: '#FFC94F', green: '#5BE38F', purple: '#B07CFF',
  orange: '#FF9F43', red: '#FF5E5E', blue: '#4F8BFF', white: '#FFFFFF', ink: '#F6EEFF',
  dark: '#150A2A', steel: '#8E86B8',
}
const full = c => c.length === 4 ? '#' + [...c.slice(1)].map(x => x + x).join('') : c
const hex = c => [1, 3, 5].map(i => parseInt(full(c).slice(i, i + 2), 16))
export const mix = (a, b, t) => '#' + hex(a).map((v, i) => Math.round(v + (hex(b)[i] - v) * t).toString(16).padStart(2, '0')).join('')
export const light = (c, t = 0.5) => mix(c, '#FFFFFF', t)
export const deep = (c, t = 0.45) => mix(c, '#1B0A3A', t)

let n = 0, defs = ''
export const reset = () => { defs = '' }
export const takeDefs = () => `<defs>${defs}</defs>`
export function grad(a, b, dir = 'v') {
  const id = 'g' + n++
  const v = { v: '0,0,0,1', h: '0,0,1,0', d: '0,0,1,1' }[dir].split(',')
  defs += `<linearGradient id="${id}" x1="${v[0]}" y1="${v[1]}" x2="${v[2]}" y2="${v[3]}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`
  return `url(#${id})`
}
export function radial(a, b, cx = 0.5, cy = 0.35, r = 0.75) {
  const id = 'g' + n++
  defs += `<radialGradient id="${id}" cx="${cx}" cy="${cy}" r="${r}"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>`
  return `url(#${id})`
}
export function clip(d) {
  const id = 'c' + n++
  defs += `<clipPath id="${id}"><path d="${d}"/></clipPath>`
  return `url(#${id})`
}

// A solid with a dark outline and a light-to-colour shade.
export const solid = (d, c, o = {}) =>
  `<path d="${d}" fill="${o.fill || grad(o.top || light(c, 0.45), o.bot || c, o.dir)}" stroke="${o.line || C.dark}" stroke-width="${o.w ?? 5}" stroke-linejoin="round" paint-order="stroke" ${o.x || ''}/>`
export const flat = (d, c, x = '') => `<path d="${d}" fill="${c}" ${x}/>`
// A tube: dark casing, colour, and a thin bright core.
export const tube = (d, c, w = 8, o = {}) => {
  const base = `fill="none" stroke-linecap="${o.cap || 'round'}" stroke-linejoin="round"`
  return `<path d="${d}" ${base} stroke="${o.line || C.dark}" stroke-width="${w + (o.pad ?? 5)}"/><path d="${d}" ${base} stroke="${c}" stroke-width="${w}"/>` +
    (o.core === false ? '' : `<path d="${d}" ${base} stroke="${light(c, 0.6)}" stroke-width="${w * 0.3}" opacity=".9"/>`)
}
export const stroke = (d, c, w = 3, x = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`
export const at = (x, y, s, body, rot = 0) => `<g transform="translate(${x} ${y}) rotate(${rot}) scale(${s})">${body}</g>`
export const circ = (x, y, r) => `M${x - r} ${y}a${r} ${r} 0 1 0 ${2 * r} 0a${r} ${r} 0 1 0 ${-2 * r} 0Z`
export const ell = (x, y, rx, ry) => `M${x - rx} ${y}a${rx} ${ry} 0 1 0 ${2 * rx} 0a${rx} ${ry} 0 1 0 ${-2 * rx} 0Z`
export const rrect = (x, y, w, h, r) => `M${x + r} ${y}h${w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a${r} ${r} 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a${r} ${r} 0 0 1 ${r} ${-r}Z`
export function star(x, y, R, r, k = 5, rot = -90) {
  let d = ''
  for (let i = 0; i < k * 2; i++) {
    const a = (rot + i * 180 / k) * Math.PI / 180, q = i % 2 ? r : R
    d += (i ? 'L' : 'M') + (x + Math.cos(a) * q).toFixed(2) + ' ' + (y + Math.sin(a) * q).toFixed(2)
  }
  return d + 'Z'
}
export const HEART = 'M0 32C-14 21 -34 7 -34 -10C-34 -22 -25 -30 -15 -30C-8 -30 -3 -26 0 -20C3 -26 8 -30 15 -30C25 -30 34 -22 34 -10C34 7 14 21 0 32Z'
export const BOLT = 'M8 -36L-20 6L-4 6L-10 36L20 -8L4 -8Z'

// The puck, seen at a slight angle. Centred on 0,0, about 56 wide.
export const puck = (c = C.ink, ring = C.cyan) =>
  solid('M-28 -5V7A28 14 0 0 0 28 7V-5Z', deep(c, 0.45), { top: deep(c, 0.3), bot: deep(c, 0.6) }) +
  solid(ell(0, -5, 28, 14), c, { top: light(c, 0.7), w: 2 }) +
  stroke(ell(0, -5, 18, 8.5), ring, 3.4)

// An air hockey mallet, centred, about 64 wide and 62 tall.
export const mallet = (c = C.cyan, o = {}) => {
  const k = o.knob || c
  return solid('M-32 10V19A32 13 0 0 0 32 19V10Z', deep(c, 0.5), { top: deep(c, 0.25), bot: deep(c, 0.6) }) +
    solid(ell(0, 10, 32, 13), c, { top: light(c, 0.35), bot: deep(c, 0.15), w: 2 }) +
    stroke(ell(0, 10, 24.5, 9), o.rim || light(c, 0.6), 2.6) + (o.base || '') +
    solid('M-9 8C-9 -4 -12 -8 -13 -15H13C12 -8 9 -4 9 8A9 4 0 0 1 -9 8Z', k, { top: k, bot: deep(k, 0.45), w: 2.5 }) +
    solid(ell(0, -18, 15, 12), k, { top: light(k, 0.65), bot: k, w: 3 }) +
    flat(ell(-5, -23, 5, 3.2), '#fff', 'opacity=".85"') + (o.over || '')
}

// Arrow head pointing right, tip at 0,0.
export const head = (x, y, rot, c, s = 1) => at(x, y, s, solid('M12 0L-9 -14V14Z', c), rot)

// Badges behind the glyphs. Powers sit on a chamfered plate (the same cut
// corners as the game's panels), a girl's passive sits in a round token.
const PLATE = 'M20 5H83L95 17V80L80 95H17L5 83V20Z'
const PLATE_IN = 'M22 10.5H80.5L89.5 19.5V78L78 89.5H19.5L10.5 80.5V22Z'
export const plate = (c, body) =>
  solid(PLATE, c, { fill: grad(light(c, 0.65), deep(c, 0.35), 'd'), w: 4 }) +
  flat(PLATE_IN, radial(mix(deep(c, 0.55), c, 0.15), mix(c, '#0C0520', 0.88), 0.5, 0.3, 0.8)) +
  `<g clip-path="${clip(PLATE_IN)}">${flat('M0 0H100V26L0 58Z', '#fff', 'opacity=".09"')}</g>` + body
export const token = (c, body) =>
  solid(circ(50, 50, 45), c, { fill: grad(light(c, 0.6), deep(c, 0.4)), w: 4 }) +
  flat(circ(50, 50, 39.5), radial(mix(deep(c, 0.6), c, 0.1), mix(c, '#0C0520', 0.9), 0.5, 0.3, 0.8)) +
  stroke(circ(50, 50, 35.5), c, 1.6, 'stroke-dasharray="1 6" opacity=".8"') + body
