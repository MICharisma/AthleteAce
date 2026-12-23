import { Controller } from "@hotwired/stimulus"

const DRAG = 6 // pixels a pointer can wander and still count as a tap
const TURNS = { ArrowLeft: [-18, 0], ArrowRight: [18, 0], ArrowUp: [0, 10], ArrowDown: [0, -10] }

export default class extends Controller {
  static targets = ["canvas", "marker", "place", "name", "skin"]
  static values = { place: String, skin: String }

  async connect() {
    const [{ Stage }, { stadium }, { skins }] = await Promise.all([
      import("scene/stage"), import("stadium/stadium"), import("stadium/skins")
    ])
    if (!this.element.isConnected) return

    this.skins = skins
    this.stage = Stage.open(this.canvasTarget, {
      world: stadium, place: this.placeValue, skin: skins[this.skinValue],
      still: matchMedia("(prefers-reduced-motion: reduce)").matches,
      onFrame: () => this.label()
    })
    this.element.toggleAttribute("data-drawn", Boolean(this.stage))
  }

  disconnect() {
    this.stage?.close()
    this.stage = null
  }

  async go({ currentTarget }) {
    await this.move(currentTarget.dataset.place)
  }

  async move(place) {
    if (!place || place === this.placeValue || this.stage?.moving) return
    this.placeValue = place
    await this.stage?.go(place)
  }

  placeValueChanged() {
    this.placeTargets.forEach(button => {
      const here = button.dataset.place === this.placeValue
      button.toggleAttribute("aria-current", here)
      if (here) this.nameTarget.textContent = button.textContent.trim()
    })
  }

  face({ currentTarget }) {
    if (!currentTarget.matches(":focus-visible")) return
    this.stage?.face(currentTarget.dataset.place)
    this.stage?.light(currentTarget.dataset.place)
  }

  point({ currentTarget }) {
    this.stage?.light(currentTarget.dataset.place)
  }

  rest() {
    this.stage?.light(null)
  }

  turn({ key }) {
    this.stage?.camera.turn(...TURNS[key])
  }

  grab(event) {
    if (!this.stage || this.stage.moving || event.button) return
    this.canvasTarget.setPointerCapture(event.pointerId)
    this.held = { x: event.clientX, y: event.clientY, wandered: 0 }
    this.stage.camera.held = true
  }

  drag(event) {
    if (!this.stage) return
    if (!this.held) return this.hover(event)
    const [dx, dy] = [event.clientX - this.held.x, event.clientY - this.held.y]
    this.held = { x: event.clientX, y: event.clientY, wandered: this.held.wandered + Math.hypot(dx, dy) }
    if (this.held.wandered < DRAG) return
    this.stage.camera.drag(dx, dy)
    this.stage.dirty = true
  }

  release(event) {
    const { held } = this
    if (!held || !this.stage) return
    this.held = null
    this.stage.camera.held = false
    if (event.type === "pointerup" && held.wandered < DRAG) this.move(this.placeUnder(event))
  }

  async wear({ currentTarget }) {
    this.skinValue = currentTarget.value
    await this.stage?.wear(this.skins[this.skinValue])
  }

  skinValueChanged() {
    this.skinTargets.forEach(button => button.setAttribute("aria-pressed", button.value === this.skinValue))
  }

  hover(event) {
    const place = this.stage.moving ? null : this.placeUnder(event)
    this.stage.light(place)
    this.canvasTarget.toggleAttribute("data-over", Boolean(place))
  }

  placeUnder({ clientX, clientY }) {
    const { left, top } = this.canvasTarget.getBoundingClientRect()
    return this.stage.placeAt(clientX - left, clientY - top)
  }

  // Keep each exit's name above its glowing zone.
  label() {
    const spots = this.stage.moving ? [] : this.stage.markers()
    this.markerTargets.forEach(marker => {
      const spot = spots.find(({ place, inside }) => inside && place === marker.dataset.place)
      marker.hidden = !spot
      if (spot) ["x", "y"].forEach(axis => marker.style.setProperty(`--${axis}`, `${spot[axis].toFixed(1)}px`))
      marker.toggleAttribute("data-lit", this.stage.hovered === marker.dataset.place)
    })
  }
}
