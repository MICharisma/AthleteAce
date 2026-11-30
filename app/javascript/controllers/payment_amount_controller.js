import { Controller } from "@hotwired/stimulus"
import { estimatedViews } from "shout-outs/reach-estimate"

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
      const count = estimatedViews(this.reachEstimate, input.valueAsNumber)
      const format = this.reachMessages[count === 1 ? "one" : "other"]
      message = format.replace("%{count}", count.toLocaleString(document.documentElement.lang || undefined))
    }
    if (this.reachTarget.textContent !== message) this.reachTarget.textContent = message
  }
}
