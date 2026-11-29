import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["searchForm", "selected", "type", "id", "message", "count", "preview", "previewIdentity", "previewCard", "palette", "save"]

  connect() {
    this.update()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  search() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.searchFormTarget.requestSubmit(), 250)
  }

  choose(event) {
    const choice = event.currentTarget.dataset
    this.typeTarget.value = choice.targetType
    this.idTarget.value = choice.targetId
    this.selectedTarget.textContent = choice.targetName
    this.previewIdentityTarget.outerHTML = choice.targetIdentity
    this.paletteTargets.forEach(element => element.setAttribute("style", choice.targetPalette))
    this.messageTarget.focus()
    this.update()
  }

  restyle({ params: { kind }, currentTarget }) {
    this.previewCardTarget.dataset[kind] = currentTarget.value
  }

  emoji(event) {
    const message = this.messageTarget
    message.setRangeText(event.currentTarget.dataset.emoji, message.selectionStart, message.selectionEnd, "end")
    message.focus()
    this.update()
  }

  update() {
    const message = this.messageTarget.value.replace(/^\p{White_Space}+|\p{White_Space}+$/gu, "")
    const length = Array.from(message).length
    this.countTarget.textContent = `${length} ${length === 1 ? "character" : "characters"}`
    this.previewTargets.forEach(preview => preview.textContent = message || "Your message will appear here.")
    this.saveTarget.disabled = !this.idTarget.value || length === 0
  }
}
