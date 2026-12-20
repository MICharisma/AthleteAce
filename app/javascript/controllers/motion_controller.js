import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  get reduced() {
    return window.matchMedia?.("(prefers-reduced-motion: reduce)").matches
  }

  reveal({ target: frame }) {
    if (this.reduced || frame.querySelector(".round-feedback")) return
    const rows = frame.querySelectorAll(
      ".index-record, .shout-out-card, .feed-team-card, .search-result, .round-choice, .roll-mode, tbody tr, " +
      ".wallet-history > li, .engagements-saved-item, .engagements-empty, .quest-detail .browse-header, " +
      "#content-reports .moderation-row, .following-list > li, " +
      ".quest-achievements li, .goal-card, .goals-empty-state"
    )
    const items = rows.length ? Array.from(rows).slice(0, 8) : [frame.querySelector("section, .round-panel, [role=status]")]
    items.forEach((item, index) => {
      item?.animate?.([
        { opacity: 0.25, transform: "translateX(-16px) scale(.985)" },
        { opacity: 1, transform: "translateX(0) scale(1)" }
      ], { duration: 320, delay: index * 32, easing: "cubic-bezier(.16, 1, .3, 1)", fill: "backwards" })
    })
  }

  highlight(event) {
    const stream = event.target
    if (this.reduced || !stream.target || !["replace", "update", "append", "prepend"].includes(stream.action)) return
    const render = event.detail.render
    event.detail.render = async element => {
      await render(element)
      const target = document.getElementById(element.target)
      const item = element.action === "append" ? target?.lastElementChild :
        element.action === "prepend" ? target?.firstElementChild : target
      item?.animate?.([
        { boxShadow: "inset 4px 0 var(--color-accent-text)", backgroundColor: "var(--color-accent-tint)" },
        { boxShadow: "inset 0 0 transparent", backgroundColor: "transparent" }
      ], { duration: 620, easing: "ease-out" })
    }
  }

  redirect(event) {
    const { response } = event.detail
    if (!response.redirected || new URL(response.url).origin !== location.origin) return
    event.preventDefault()
    Turbo.visit(response.url)
  }
}
