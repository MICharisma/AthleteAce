import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["amount", "suggestions", "suggestion", "reach"]

  connect() {
    if (this.hasReachTarget) {
      this.reachEstimate = JSON.parse(this.reachTarget.dataset.estimate)
      this.reachMessages = JSON.parse(this.reachTarget.dataset.messages)
    }
    this.syncSuggestions()
    if (this.hasSuggestionsTarget) this.suggestionsTarget.hidden = false
  }

  choose(event) {
    this.amountTarget.value = event.currentTarget.value
    this.syncSuggestions()
  }

  syncSuggestions() {
    this.suggestionTargets.forEach(button => {
      button.setAttribute("aria-pressed", Number(button.value) === this.amountTarget.valueAsNumber)
    })
    if (this.hasReachTarget) this.syncReach()
  }

  syncReach() {
    const input = this.amountTarget
    let message = this.reachTarget.dataset.prompt
    if (input.validity.valid) {
      const { audience, current_weight, base_weight, thresholds } = this.reachEstimate
      const addedWeight = base_weight + Math.sqrt(input.valueAsNumber)
      // The new weight wins a slot that the existing weight would have missed.
      const fraction = thresholds.length
        ? thresholds.reduce((sum, time) => sum + Math.exp(-current_weight * time) * -Math.expm1(-addedWeight * time), 0) / thresholds.length
        : Number(base_weight > 0)
      const count = Math.round(audience * fraction)
      const format = this.reachMessages[count === 1 ? "one" : "other"]
      message = format.replace("%{count}", count.toLocaleString(document.documentElement.lang || undefined))
    }
    if (this.reachTarget.textContent !== message) this.reachTarget.textContent = message
  }
}
