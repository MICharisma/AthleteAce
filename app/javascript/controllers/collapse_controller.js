import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["content", "icon"]

  connect() {
    this.isOpen = !this.contentTarget.classList.contains("hidden")
  }

  toggle(event) {
    this.isOpen = !this.isOpen

    const content = this.contentTarget
    content.classList.toggle("hidden", !this.isOpen)
    if (this.isOpen && content.dataset.src && !content.src) content.src = content.dataset.src

    event.currentTarget.setAttribute("aria-expanded", String(this.isOpen))

    if (this.hasIconTarget) {
      this.iconTarget.style.transform = this.isOpen ? "rotate(180deg)" : ""
    }
  }
}
