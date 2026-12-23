import { distance, dot, length, subtract } from "scene/math"
import { Camera } from "scene/camera"
import { DISPLAY, REACH, Structure } from "scene/structure"
import { COLUMNS, palette } from "scene/skin"
import { BLOOM, HULL, NODES } from "scene/shaders"

const NIGHT = "--scene-night"
const ACCENT = "--scene-glow"

// Draws a world in a skin and moves the viewer through it.
//
// A world is `{ parts, places }`. Each part is `{ name, options, build }` for
// Structure#part. Each place is `{ stand, look, exits, path }`: where the
// viewer's eyes are, the [yaw, pitch] they arrive facing, the zone that glows
// for each place they can go to next, and the points leading in from outside.
export class Stage {
  static open(canvas, options) {
    if (!window.WebGL2RenderingContext) return null
    const gl = canvas.getContext("webgl2", { antialias: true, alpha: false, powerPreference: "high-performance" })
    return gl && new Stage(gl, options)
  }

  constructor(gl, { world, place, skin, still = false, onFrame = () => {} }) {
    this.gl = gl
    this.canvas = gl.canvas
    this.world = world
    this.still = still
    this.onFrame = onFrame
    this.camera = new Camera()
    this.place = place
    this.camera.stand(this.#stop(place))
    this.time = 0
    this.wave = 0
    this.levels = new Float32Array(32)
    this.sizes = new ResizeObserver(() => this.resize())
    this.sizes.observe(this.canvas)
    this.listeners = new AbortController()
    this.canvas.addEventListener("webglcontextlost", event => {
      event.preventDefault() // asks the browser to give it back
      this.looks = null
    }, this.listeners)
    this.canvas.addEventListener("webglcontextrestored", () => this.#furnish(), this.listeners)
    this.skin = skin
    this.#furnish()
    this.frame = requestAnimationFrame(now => this.#tick(now))
  }

  // Make everything that lives on the graphics card. Phones take it back when
  // the browser is in the background, so this can happen more than once.
  #furnish() {
    const { gl } = this
    this.programs = { hull: program(gl, HULL), nodes: program(gl, NODES), bloom: program(gl, BLOOM) }
    this.empty = gl.createVertexArray()
    this.parts = []
    this.looks = this.tiles = this.glow = null
    this.resize()
    this.ready = this.wear(this.skin)
  }

  // Put on a skin and build the world for it. Each part appears when ready, so
  // the page stays responsive.
  async wear(skin) {
    const building = this.building = {}
    const { gl } = this
    const paint = await skin.paint(this.canvas.parentElement)
    await document.fonts.load(DISPLAY)
    if (this.building !== building) return

    this.#clear()
    this.skin = skin
    const colour = palette(this.canvas.parentElement)
    this.night = colour(NIGHT)
    this.accent = colour(ACCENT)
    this.looks = texture(gl, gl.TEXTURE_2D, gl.NEAREST)
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA32F, COLUMNS, paint.rows, 0, gl.RGBA, gl.FLOAT, paint.table)
    this.tiles = texture(gl, gl.TEXTURE_2D_ARRAY, gl.LINEAR, gl.LINEAR_MIPMAP_LINEAR)
    const levels = Math.floor(Math.log2(Math.max(paint.width, paint.height))) + 1
    gl.texStorage3D(gl.TEXTURE_2D_ARRAY, levels, gl.RGBA8, paint.width, paint.height, paint.tiles.length)
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true)
    paint.tiles.forEach((tile, i) => gl.texSubImage3D(gl.TEXTURE_2D_ARRAY, 0, 0, 0, i, paint.width, paint.height, 1, gl.RGBA, gl.UNSIGNED_BYTE, tile))
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false)
    gl.generateMipmap(gl.TEXTURE_2D_ARRAY)

    this.structure = new Structure({ materials: skin.names, aspect: skin.aspect,
      viewpoints: Object.values(this.world.places).map(place => place.stand) })
    this.wave = this.still ? 1e4 : 0
    this.source = [...this.camera.at]
    for (const { name, options = {}, build } of this.world.parts) {
      this.parts.push(this.#upload(this.structure.part(name, options, build)))
      this.dirty = true
      await new Promise(resolve => setTimeout(resolve))
      if (this.building !== building) return
    }
    this.building = null
  }

  // Move to a place. Without motion, or when asked, arrive at once.
  async go(place, { instant = this.still } = {}) {
    const from = this.place, stop = this.#stop(place)
    this.place = place
    this.hovered = null
    this.dirty = true
    if (instant) return this.camera.stand(stop)
    const { path = [], stand } = this.world.places[place]
    const back = [...(this.world.places[from]?.path || [])].reverse()
    await this.camera.fly([...back, ...path, stand], stop.look)
  }

  get moving() {
    return Boolean(this.camera.flight)
  }

  // The zones that lead somewhere from here, as [place, zone] pairs.
  get exits() {
    return Object.entries(this.world.places[this.place].exits)
      .map(([place, name]) => [place, this.structure?.zones.get(name)]).filter(([, zone]) => zone)
  }

  light(place) {
    if (this.hovered !== place) this.dirty = true
    this.hovered = place
  }

  face(place) {
    const zone = this.exits.find(([name]) => name === place)?.[1]
    if (!zone) return
    if (this.still) {
      this.camera.face(middle(zone))
      ;[this.camera.yaw, this.camera.pitch] = this.camera.target
      this.camera.target = null
    } else {
      this.camera.face(middle(zone))
    }
    this.dirty = true
  }

  // The place whose zone is under a point on the canvas, in CSS pixels.
  placeAt(x, y) {
    const { from, along } = this.camera.ray(x, y)
    let best = null, nearest = Infinity
    for (const [place, { low, high }] of this.exits) {
      let enter = 0, leave = Infinity
      for (let i = 0; i < 3; i++) {
        const a = (low[i] - 0.3 - from[i]) / along[i], b = (high[i] + 0.3 - from[i]) / along[i]
        enter = Math.max(enter, Math.min(a, b))
        leave = Math.min(leave, Math.max(a, b))
      }
      if (enter <= leave && enter < nearest) [best, nearest] = [place, enter]
    }
    return best
  }

  // Where each exit's label belongs on the canvas.
  markers() {
    return this.exits.map(([place, { low, high }]) => {
      const spot = this.camera.project([(low[0] + high[0]) / 2, high[1], (low[2] + high[2]) / 2])
      const inside = spot.depth > 0 && spot.x > 0 && spot.x < this.camera.width && spot.y > 0 && spot.y < this.camera.height
      return { place, ...spot, inside }
    })
  }

  resize() {
    const { gl, canvas } = this
    const { clientWidth: width, clientHeight: height } = canvas
    if (!width || !height) return
    this.density = Math.min(2, devicePixelRatio || 1)
    canvas.width = Math.round(width * this.density)
    canvas.height = Math.round(height * this.density)
    this.camera.resize(width, height)
    this.glow ||= [0, 1, 2].map(() => ({ image: texture(gl, gl.TEXTURE_2D, gl.LINEAR), buffer: gl.createFramebuffer() }))
    this.glow.forEach((step, i) => {
      step.width = i ? Math.ceil(canvas.width / 4) : canvas.width
      step.height = i ? Math.ceil(canvas.height / 4) : canvas.height
      gl.bindTexture(gl.TEXTURE_2D, step.image)
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB8, step.width, step.height, 0, gl.RGB, gl.UNSIGNED_BYTE, null)
      gl.bindFramebuffer(gl.FRAMEBUFFER, step.buffer)
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, step.image, 0)
    })
    gl.bindFramebuffer(gl.FRAMEBUFFER, null)
    this.dirty = true
  }

  close() {
    this.building = null
    this.listeners.abort()
    cancelAnimationFrame(this.frame)
    this.sizes.disconnect()
    this.#clear()
    this.gl.getExtension("WEBGL_lose_context")?.loseContext()
  }

  #stop(place) {
    const { stand: at, look } = this.world.places[place]
    return { at, look }
  }

  #tick(now) {
    this.frame = requestAnimationFrame(next => this.#tick(next))
    const seconds = Math.min(0.05, (now - (this.last || now)) / 1000)
    if (this.camera.step(seconds)) this.dirty = true
    const idle = !this.dirty && this.wave > 400
    if (this.still ? !this.dirty : idle && now - this.last < 32) return
    this.last = now
    this.dirty = false
    this.time += this.still ? 0 : seconds
    this.wave += seconds * (18 + this.wave * 1.6)
    this.draw()
    this.onFrame(this)
  }

  draw() {
    const { gl, camera, canvas } = this
    if (!this.looks) return
    this.levels.fill(0)
    if (!this.moving) {
      for (const [place, { index }] of this.exits) {
        const pulse = this.still ? 0.65 : 0.6 + 0.25 * Math.sin(this.time * 2.4 - index)
        this.levels[index] = this.hovered === place ? 1 : pulse
      }
    }

    const drift = this.still || this.moving ? 0 : 0.05
    const view = camera.view([Math.sin(this.time * 0.5) * drift, Math.sin(this.time * 0.8) * drift * 0.6, Math.cos(this.time * 0.4) * drift])
    gl.bindFramebuffer(gl.FRAMEBUFFER, null)
    gl.viewport(0, 0, canvas.width, canvas.height)
    gl.clearColor(...this.night, 1)
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)
    gl.enable(gl.DEPTH_TEST)
    gl.depthFunc(gl.LEQUAL)

    this.#use(this.programs.hull, view)
    gl.disable(gl.BLEND)
    for (const { hull } of this.parts) {
      if (!hull.count) continue
      gl.bindVertexArray(hull.array)
      gl.drawArrays(gl.TRIANGLES, 0, hull.count)
    }

    const { uniforms } = this.#use(this.programs.nodes, view)
    gl.enable(gl.BLEND)
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
    gl.activeTexture(gl.TEXTURE1)
    gl.bindTexture(gl.TEXTURE_2D_ARRAY, this.tiles)
    gl.uniform1i(uniforms.u_tiles, 1)
    gl.uniform3fv(uniforms.u_right, view.right)
    gl.uniform3fv(uniforms.u_top, view.up)
    gl.uniform1f(uniforms.u_focal, camera.focal * this.density)
    gl.uniform1f(uniforms.u_reach, REACH)
    gl.uniform1f(uniforms.u_aspect, this.skin.aspect)
    gl.uniform1f(uniforms.u_time, this.time)
    for (const part of this.parts) this.#nodes(part, view)
    gl.bindVertexArray(this.empty)
    this.#bloom()
  }

  // Draw the chunks that can be seen, joining neighbours into one call.
  #nodes({ nodes, chunks }, view) {
    const { gl, camera } = this
    const sides = camera.width / 2 / camera.focal, tops = camera.height / 2 / camera.focal
    gl.bindVertexArray(nodes.array)
    gl.bindBuffer(gl.ARRAY_BUFFER, nodes.buffer)
    let start = 0, count = 0
    const flush = () => {
      if (!count) return
      point(gl, start)
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, count)
    }
    for (const chunk of chunks) {
      const ray = subtract(chunk.middle, view.eye), far = length(ray)
      const depth = dot(ray, view.forward), spare = chunk.radius
      const seen = depth > -spare &&
        Math.abs(dot(ray, view.right)) < depth * sides + spare * Math.hypot(1, sides) + 0.1 &&
        Math.abs(dot(ray, view.up)) < depth * tops + spare * Math.hypot(1, tops) + 0.1 &&
        (chunk.coarsest || REACH * chunk.size > (far - spare) * 0.85) &&
        (chunk.finest || REACH * chunk.size < (far + spare) * 2.2)
      if (!seen) continue
      if (chunk.start !== start + count) {
        flush()
        ;[start, count] = [chunk.start, 0]
      }
      count += chunk.count
    }
    flush()
  }

  #use(shader, view) {
    const { gl } = this
    gl.useProgram(shader.program)
    gl.activeTexture(gl.TEXTURE0)
    gl.bindTexture(gl.TEXTURE_2D, this.looks)
    gl.uniform1i(shader.uniforms.u_looks, 0)
    gl.uniformMatrix4fv(shader.uniforms.u_matrix, false, view.matrix)
    gl.uniform3fv(shader.uniforms.u_eye, view.eye)
    gl.uniform3fv(shader.uniforms.u_night, this.night)
    gl.uniform3fv(shader.uniforms.u_accent, this.accent)
    gl.uniform4f(shader.uniforms.u_wave, ...this.source, this.wave)
    gl.uniform1fv(shader.uniforms.u_zones, this.levels)
    return shader
  }

  #bloom() {
    const { gl } = this
    const { program: bloom, uniforms } = this.programs.bloom
    const [whole, a, b] = this.glow
    gl.disable(gl.DEPTH_TEST)
    gl.disable(gl.BLEND)
    gl.useProgram(bloom)
    gl.activeTexture(gl.TEXTURE0)
    gl.uniform1i(uniforms.u_image, 0)
    gl.bindTexture(gl.TEXTURE_2D, whole.image)
    gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 0, 0, whole.width, whole.height)
    const pass = (from, to, blur, { floor = -1, gain = 1 } = {}) => {
      gl.bindFramebuffer(gl.FRAMEBUFFER, to?.buffer || null)
      gl.viewport(0, 0, to?.width || whole.width, to?.height || whole.height)
      gl.bindTexture(gl.TEXTURE_2D, from.image)
      gl.uniform2f(uniforms.u_blur, ...blur)
      gl.uniform1f(uniforms.u_floor, floor)
      gl.uniform1f(uniforms.u_gain, gain)
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4)
    }
    pass(whole, a, [0, 0], { floor: 0.66 })
    for (const spread of [1, 2.2]) {
      pass(a, b, [spread / a.width, 0])
      pass(b, a, [0, spread / a.height])
    }
    gl.enable(gl.BLEND)
    gl.blendFunc(gl.ONE, gl.ONE)
    pass(a, null, [0, 0], { gain: 0.9 })
  }

  #upload({ name, nodeData, nodeCount, chunks, hullData, hullCount }) {
    const { gl } = this
    const load = data => {
      const buffer = gl.createBuffer()
      gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
      gl.bufferData(gl.ARRAY_BUFFER, data, gl.STATIC_DRAW)
      return buffer
    }
    const hull = { array: gl.createVertexArray(), count: hullCount }
    gl.bindVertexArray(hull.array)
    hull.buffer = load(hullData)
    gl.enableVertexAttribArray(0)
    gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 16, 0)
    gl.enableVertexAttribArray(1)
    gl.vertexAttribIPointer(1, 4, gl.UNSIGNED_BYTE, 16, 12)

    const nodes = { array: gl.createVertexArray(), count: nodeCount }
    gl.bindVertexArray(nodes.array)
    nodes.buffer = load(nodeData)
    for (let i = 0; i < 5; i++) {
      gl.enableVertexAttribArray(i)
      gl.vertexAttribDivisor(i, 1)
    }
    gl.bindVertexArray(null)
    return { name, hull, nodes, chunks }
  }

  #clear() {
    const { gl } = this
    for (const { hull, nodes } of this.parts) {
      for (const { array, buffer } of [hull, nodes]) {
        gl.deleteVertexArray(array)
        gl.deleteBuffer(buffer)
      }
    }
    this.parts = []
    gl.deleteTexture(this.looks || null)
    gl.deleteTexture(this.tiles || null)
    this.looks = this.tiles = null
  }
}

const middle = ({ low, high }) => low.map((value, i) => (value + high[i]) / 2)

// Read node attributes starting from one instance.
function point(gl, start) {
  const from = start * 32
  gl.vertexAttribPointer(0, 4, gl.FLOAT, false, 32, from)
  gl.vertexAttribPointer(1, 3, gl.BYTE, true, 32, from + 16)
  gl.vertexAttribPointer(2, 3, gl.BYTE, true, 32, from + 20)
  gl.vertexAttribIPointer(3, 4, gl.UNSIGNED_BYTE, 32, from + 24)
  gl.vertexAttribIPointer(4, 2, gl.UNSIGNED_BYTE, 32, from + 28)
}

function texture(gl, target, magnify, minify = magnify) {
  const made = gl.createTexture()
  gl.bindTexture(target, made)
  gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, magnify)
  gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, minify)
  gl.texParameteri(target, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
  gl.texParameteri(target, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
  return made
}

function program(gl, { vertex, fragment, attributes }) {
  const made = gl.createProgram()
  for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
    const shader = gl.createShader(type)
    gl.shaderSource(shader, source)
    gl.compileShader(shader)
    gl.attachShader(made, shader)
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader))
  }
  attributes.forEach((name, i) => gl.bindAttribLocation(made, i, name))
  gl.linkProgram(made)
  if (!gl.getProgramParameter(made, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(made))
  const uniforms = {}
  for (let i = 0; i < gl.getProgramParameter(made, gl.ACTIVE_UNIFORMS); i++) {
    const { name } = gl.getActiveUniform(made, i)
    uniforms[name.replace("[0]", "")] = gl.getUniformLocation(made, name)
  }
  return { program: made, uniforms }
}
