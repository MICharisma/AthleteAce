import { Controller } from "@hotwired/stimulus"

const key = "athleteace.compactNavigation"

export default class extends Controller {
  static targets = ["toggle"]

  connect() {
    try {
      this.compact = localStorage.getItem(key) === "true"
    } catch {
      this.compact = false
    }
  }

  toggle() {
    this.compact = !this.element.hasAttribute("data-compact")
    try {
      localStorage.setItem(key, this.toggleTarget.getAttribute("aria-pressed"))
    } catch {
      // Keep the current page usable when storage is disabled.
    }
  }

  set compact(value) {
    this.element.toggleAttribute("data-compact", value)
    this.toggleTarget.setAttribute("aria-pressed", value)
  }
}
