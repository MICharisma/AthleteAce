import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["value"]

  updateValue({ currentTarget }) {
    this.valueTarget.textContent = currentTarget.value
  }
}
