import { Controller } from "@hotwired/stimulus"

// Scope same-page filters, tabs and Pagy links. Record links and mutations
// keep their normal destinations, including controls inside a nested frame.
export default class extends Controller {
  // A promoted GET snapshots the old list while the new filters are submitting.
  connect() {
    if (!this.element.matches("[busy]:not([src]), [busy][complete]")) return

    this.element.removeAttribute("busy")
    this.element.removeAttribute("aria-busy")
    for (const form of this.element.querySelectorAll("form[data-turbo-frame]")) {
      if (form.method === "get" && form.dataset.turboFrame === this.element.id) form.reset()
    }
  }

  route(event) {
    const control = event.type === "submit" ? event.target : event.target.closest("a[href]")
    if (control?.closest("turbo-frame") !== this.element) return
    if (control.matches('[data-turbo="false"], [target], [download], [data-turbo-frame], [data-turbo-method], [data-turbo-stream]')) return
    if (control.method && control.method !== "get") return
    if (event.submitter?.matches("[formaction], [formmethod], [formtarget], [data-turbo-frame]")) return

    const url = new URL(control.href || control.action)
    // Mounted indexes generate /saved/ even if the fan opened /saved.
    const samePath = url.pathname.replace(/\/$/, "") === location.pathname.replace(/\/$/, "")
    if (url.origin !== location.origin || !samePath || url.hash) return
    control.dataset.turboFrame = this.element.id
    this.paging = Boolean(control.closest(".pagy"))
  }

  prepare(event) {
    const active = document.activeElement
    const id = this.element.contains(active) && active.id
    const render = event.detail.render
    event.detail.render = (current, incoming) => {
      render(current, incoming)
      if (incoming.dataset.title) document.title = incoming.dataset.title
      if (id) document.getElementById(id)?.focus({ preventScroll: true })
      if (this.paging && current.getBoundingClientRect().top < 0) current.scrollIntoView({ block: "start" })
      this.paging = false
    }
  }
}
