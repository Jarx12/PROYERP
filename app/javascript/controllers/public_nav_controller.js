import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "toggle"]

  toggle() {
    if (!this.hasMenuTarget) return

    const open = this.menuTarget.classList.toggle("is-open")
    if (this.hasToggleTarget) {
      this.toggleTarget.setAttribute("aria-expanded", open ? "true" : "false")
    }
  }

  close() {
    if (!this.hasMenuTarget) return

    this.menuTarget.classList.remove("is-open")
    if (this.hasToggleTarget) {
      this.toggleTarget.setAttribute("aria-expanded", "false")
    }
  }
}
