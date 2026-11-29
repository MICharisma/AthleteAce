import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["amount", "suggestions"]

  connect() {
    this.suggestionsTarget.hidden = false
  }

  choose(event) {
    this.amountTarget.value = event.currentTarget.value
  }
}
