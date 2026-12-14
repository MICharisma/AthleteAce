import { Controller } from "@hotwired/stimulus"
import { nearestInDirection } from "lib/spatial"

const directions = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] }

export default class extends Controller {
  move(event) {
    const direction = directions[event.key]
    if (!direction || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return

    const controls = Array.from(this.element.querySelectorAll("button:enabled, input:enabled"))
    if (!controls.includes(event.target)) return

    const rect = control => (control.closest("label") || control).getBoundingClientRect()
    const items = controls.filter(control => control !== event.target)
      .map(control => ({ key: control, rect: rect(control) }))
    const next = nearestInDirection(rect(event.target), items, direction)
    if (next) {
      event.preventDefault()
      next.focus()
    }
  }
}
