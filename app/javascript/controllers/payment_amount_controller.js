import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["amount", "suggestions", "suggestion"]

  connect() {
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
  }
}
