// Points and directions are [x, y, z] arrays in metres, with y up. Angles are
// in degrees. A turn of 0 faces -z and positive turns go right.
const RADIANS = Math.PI / 180

export const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
export const subtract = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
export const scale = (a, by) => [a[0] * by, a[1] * by, a[2] * by]
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
export const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
// Math.hypot guards against overflow and is many times slower.
export const length = a => Math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
export const distance = (a, b) => length(subtract(a, b))
export const normalize = a => scale(a, 1 / (length(a) || 1))
export const mix = (a, b, t) => a.map((value, i) => value + (b[i] - value) * t)
export const clamp = (value, low, high) => Math.min(high, Math.max(low, value))
export const smooth = (low, high, value) => {
  const t = clamp((value - low) / (high - low), 0, 1)
  return t * t * (3 - 2 * t)
}

// Rotate a local direction so that local -z points along the turn.
export function rotate([x, y, z], turn) {
  const cos = Math.cos(turn * RADIANS), sin = Math.sin(turn * RADIANS)
  return [x * cos - z * sin, y, x * sin + z * cos]
}

export function heading(yaw, pitch) {
  const flat = Math.cos(pitch * RADIANS)
  return [Math.sin(yaw * RADIANS) * flat, Math.sin(pitch * RADIANS), -Math.cos(yaw * RADIANS) * flat]
}

export function bearing([x, y, z]) {
  return [Math.atan2(x, -z) / RADIANS, Math.atan2(y, Math.hypot(x, z)) / RADIANS]
}

// The shortest way round from one bearing to another.
export const turnBetween = (from, to) => ((to - from) % 360 + 540) % 360 - 180

// A repeatable random sequence, so a structure looks the same on every visit.
export function sequence(seed = 1) {
  let state = seed >>> 0
  return () => {
    state = state + 0x6D2B79F5 >>> 0
    let t = Math.imul(state ^ state >>> 15, 1 | state)
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
    return ((t ^ t >>> 14) >>> 0) / 4294967296
  }
}

// A smooth curve through the points, sampled by arc length so that motion
// along it keeps an even pace.
export function curve(points) {
  const path = points.filter((point, i) => i === 0 || distance(point, points[i - 1]) > 0.01)
  if (path.length === 1) return { length: 0, at: () => path[0] }

  const samples = []
  for (let i = 0; i < path.length - 1; i++) {
    const [a, b, c, d] = [path[i - 1] || path[i], path[i], path[i + 1], path[i + 2] || path[i + 1]]
    for (let step = 0; step < 24; step++) {
      const t = step / 24
      samples.push(b.map((_, k) => 0.5 * (2 * b[k] + (c[k] - a[k]) * t +
        (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3)))
    }
  }
  samples.push(path[path.length - 1])
  const travelled = [0]
  for (let i = 1; i < samples.length; i++) travelled.push(travelled[i - 1] + distance(samples[i - 1], samples[i]))
  const total = travelled[travelled.length - 1]

  return {
    length: total,
    at(t) {
      const target = clamp(t, 0, 1) * total
      let i = travelled.findIndex(value => value >= target)
      if (i < 1) i = 1
      return mix(samples[i - 1], samples[i], (target - travelled[i - 1]) / (travelled[i] - travelled[i - 1] || 1))
    }
  }
}
