import { add, bearing, clamp, cross, curve, dot, heading, length, normalize, scale, smooth, subtract, turnBetween } from "scene/math"

const RADIANS = Math.PI / 180
const NEAR = 0.08
const FAR = 700

// Stands at a point, looks along a yaw and pitch, and flies along curves.
export class Camera {
  constructor() {
    this.at = [0, 1.7, 0]
    this.yaw = this.pitch = 0
    this.spin = [0, 0]
    this.resize(1, 1)
  }

  // Tall screens need a wider vertical angle to show enough to either side.
  resize(width, height) {
    this.width = width
    this.height = height
    const field = clamp(62 + 26 * (1 - width / height), 58, 80)
    this.focal = height / 2 / Math.tan(field / 2 * RADIANS)
  }

  stand({ at, look: [yaw, pitch] }) {
    this.flight = this.target = null
    this.spin = [0, 0]
    Object.assign(this, { at, yaw, pitch })
  }

  // Dragging moves the scene with the pointer, like turning your head.
  drag(dx, dy) {
    this.target = null
    const degrees = 1 / this.focal / RADIANS
    this.spin = [-dx * degrees, dy * degrees]
    this.#turn(...this.spin)
  }

  turn(yaw, pitch) {
    const from = this.target || [this.yaw, this.pitch]
    this.target = [from[0] + yaw, clamp(from[1] + pitch, -70, 75)]
  }

  face(point) {
    const [yaw, pitch] = bearing(subtract(point, this.at))
    this.target = [this.yaw + turnBetween(this.yaw, yaw), clamp(pitch, -60, 60)]
  }

  fly(points, look) {
    const path = curve([this.at, ...points])
    this.target = null
    this.spin = [0, 0]
    return new Promise(resolve => {
      this.flight = { path, look, from: [this.yaw, this.pitch], time: 0, resolve, seconds: clamp(1.1 + path.length / 45, 1.4, 3.4) }
    })
  }

  // Advance by some seconds. Returns whether anything moved.
  step(seconds) {
    if (this.flight) return this.#glide(seconds)
    if (this.target) {
      const pull = 1 - Math.exp(-seconds * 7)
      const [yaw, pitch] = [this.target[0] - this.yaw, this.target[1] - this.pitch]
      this.#turn(yaw * pull, pitch * pull)
      if (Math.hypot(yaw, pitch) < 0.05) this.target = null
      return true
    }
    if (!this.held && Math.hypot(...this.spin) > 0.01) {
      this.spin = this.spin.map(value => value * Math.exp(-seconds * 5))
      this.#turn(...this.spin)
      return true
    }
    return false
  }

  #turn(yaw, pitch) {
    this.yaw = (this.yaw + yaw) % 360
    this.pitch = clamp(this.pitch + pitch, -70, 75)
  }

  // Look where the path leads, then settle on the view the place asks for.
  #glide(seconds) {
    const { flight } = this
    flight.time = Math.min(1, flight.time + seconds / flight.seconds)
    const t = flight.time, eased = t < 0.5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2
    this.at = flight.path.at(eased)
    const ahead = subtract(flight.path.at(Math.min(1, eased + 0.12)), this.at)
    if (length(ahead) > 0.4) flight.ahead = bearing(ahead)
    const toward = (from, to, by) => [from[0] + turnBetween(from[0], to[0]) * by, from[1] + (to[1] - from[1]) * by]
    const leaving = toward(flight.from, flight.ahead || flight.look, smooth(0, 0.35, t))
    ;[this.yaw, this.pitch] = toward(leaving, flight.look, smooth(0.5, 1, t))
    if (t === 1) {
      this.flight = null
      flight.resolve()
    }
    return true
  }

  // The axes and combined matrix for the current view, with an optional offset.
  view(sway = [0, 0, 0]) {
    const eye = add(this.at, sway)
    const forward = heading(this.yaw, this.pitch)
    const right = normalize(cross(forward, [0, 1, 0])), up = cross(right, forward)
    const [sx, sy] = [2 * this.focal / this.width, 2 * this.focal / this.height]
    const depth = (FAR + NEAR) / (NEAR - FAR), shift = 2 * FAR * NEAR / (NEAR - FAR)
    const row = (axis, by) => [...scale(axis, by), -dot(axis, eye) * by]
    const [x, y, w] = [row(right, sx), row(up, sy), row(forward, 1)]
    const z = w.map((value, i) => -depth * value + (i === 3 ? shift : 0))
    const matrix = new Float32Array(16)
    ;[x, y, z, w].forEach((values, r) => values.forEach((value, c) => { matrix[c * 4 + r] = value }))
    return this.last = { eye, forward, right, up, matrix }
  }

  // Where a point lands on screen, in CSS pixels, and whether it is in front.
  project(point) {
    const { eye, forward, right, up } = this.last || this.view()
    const ray = subtract(point, eye), depth = dot(ray, forward)
    const by = this.focal / Math.max(depth, 0.01)
    return { x: this.width / 2 + dot(ray, right) * by, y: this.height / 2 - dot(ray, up) * by, depth }
  }

  ray(x, y) {
    const { eye, forward, right, up } = this.last || this.view()
    return { from: eye, along: normalize(add(scale(forward, this.focal),
      add(scale(right, x - this.width / 2), scale(up, this.height / 2 - y)))) }
  }
}
