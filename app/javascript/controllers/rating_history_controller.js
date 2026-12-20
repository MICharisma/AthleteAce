import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["entry", "status"]

  editorLoaded({ target: editor }) {
    this.statusTarget.textContent = ""
    if (!editor.firstElementChild) this.focusEntry(editor.closest("li"))
  }

  deleting({ target: form }) {
    this.removing = form.closest("li")
    this.position = this.entryTargets.indexOf(this.removing)
  }

  entryTargetDisconnected(entry) {
    if (entry !== this.removing || !this.element.isConnected || document.activeElement !== document.body) return
    this.focusEntry(this.entryTargets[this.position] || this.entryTargets.at(-1))
  }

  focusEntry(entry) {
    const destination = entry?.querySelector(".rating-history-actions a") || this.statusTarget
    destination.focus({ preventScroll: true })
    destination.scrollIntoView?.({ block: "nearest" })
  }
}
