import { Controller } from "@hotwired/stimulus"

const ADVANCE_DELAY = 1200

export default class extends Controller {
  static targets = ["choice", "next", "heading", "feedback"]

  connect() {
    this.busy = false
  }

  headingTargetConnected(element) {
    element.focus({ preventScroll: true })
    if (element.matches(".roll-prompt") && !this.hasFeedbackTarget) {
      this.element.querySelector(".round-game-bar").scrollIntoView?.({ block: "nearest" })
    }
  }
  feedbackTargetConnected(element) { element.focus({ preventScroll: true }) }

  nextTargetConnected(element) {
    const elapsed = this.selectedAt === undefined ? 0 : performance.now() - this.selectedAt
    this.advanceTimer = setTimeout(() => element.click(), Math.max(0, ADVANCE_DELAY - elapsed))
  }

  nextTargetDisconnected() { clearTimeout(this.advanceTimer) }
  disconnect() { clearTimeout(this.advanceTimer) }

  submitting() {
    this.busy = true
    this.selectedAt = performance.now()
    clearTimeout(this.advanceTimer)
  }
  submitted() { this.busy = false }

  key(event) {
    if (this.busy || event.repeat || event.altKey || event.ctrlKey || event.metaKey) return
    if (event.target.closest("input, select, textarea, a, button")) return
    if (/^[1-6]$/.test(event.key)) {
      const choice = this.choiceTargets[Number(event.key) - 1]
      if (choice && !choice.disabled) {
        event.preventDefault()
        choice.click()
      }
    } else if (event.key === "Enter" && this.hasNextTarget) {
      event.preventDefault()
      this.nextTarget.click()
    }
  }
}
