import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["all", "item", "count", "submit"]

  connect() {
    this.itemTargets.forEach(item => { item.checked = false })
    this.update()
  }

  toggleAll() {
    const checked = this.allTarget.checked
    this.selectableItems().forEach(item => { item.checked = checked })
    this.update()
  }

  update() {
    const items = this.selectableItems()
    const count = items.filter(item => item.checked).length
    if (this.hasCountTarget) {
      this.countTarget.textContent = `${count} selected`
    }
    if (this.hasAllTarget) {
      this.allTarget.checked = count > 0 && count === items.length
      this.allTarget.indeterminate = count > 0 && count < items.length
      this.allTarget.disabled = items.length === 0
    }
    this.submitTargets.forEach(button => { button.disabled = count === 0 })
  }

  selectableItems() {
    return this.itemTargets.filter(item => !item.disabled)
  }
}
