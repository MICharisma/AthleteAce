import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["choice", "confirmation"]
  static values = { preference: String }

  preferenceValueChanged() {
    document.documentElement.dataset.theme = this.preferenceValue
    this.choiceTargets.forEach(choice => choice.setAttribute("aria-pressed", choice.value === this.preferenceValue))
  }

  confirmationTargetConnected(confirmation) {
    const apply = () => {
      this.preferenceValue = confirmation.dataset.preference
      this.element.querySelector("#shell-account").close()
    }
    if (document.startViewTransition && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      document.startViewTransition(apply)
    } else {
      apply()
    }
    this.timer = setTimeout(() => confirmation.remove(), 2400)
  }

  confirmationTargetDisconnected() {
    clearTimeout(this.timer)
  }
}
