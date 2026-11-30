import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["searchForm", "selected", "emptySelection", "emptyIdentity", "message", "count", "preview", "previewIdentity", "previewCard", "palette", "save"]

  connect() {
    this.updateSelection()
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
    const key = `${choice.targetType}:${choice.targetId}`
    const existing = Array.from(this.selectedTarget.querySelectorAll("input")).find(input => input.value === key)
    if (existing) {
      existing.nextElementSibling.focus()
      return
    }

    this.selectedTarget.append(event.currentTarget.nextElementSibling.content.cloneNode(true))
    this.updateSelection()
  }

  remove(event) {
    const chip = event.currentTarget.closest(".draft-target-chip")
    const nextChip = chip.nextElementSibling || chip.previousElementSibling
    chip.remove()
    const nextButton = nextChip?.querySelector("button") || this.searchFormTarget.querySelector("input[type=search]")
    nextButton.focus()
    this.updateSelection()
  }

  updateSelection() {
    const chips = Array.from(this.selectedTarget.children)
    this.emptySelectionTarget.hidden = chips.length > 0
    const identities = chips.map(chip => chip.querySelector("template").content.cloneNode(true))
    this.previewIdentityTarget.replaceChildren(...(identities.length ? identities : [this.emptyIdentityTarget.content.cloneNode(true)]))
    this.paletteTargets.forEach(element => element.setAttribute("style", chips[0]?.dataset.palette || ""))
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
    this.saveTarget.disabled = !this.selectedTarget.childElementCount || length === 0
  }
}
