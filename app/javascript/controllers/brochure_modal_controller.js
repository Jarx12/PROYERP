import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["modal", "frame", "closeButton"]
  static values = { url: String }

  open(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey || event.button !== 0) {
      return
    }
    if (!this.hasModalTarget || !this.hasUrlValue) return

    event.preventDefault()

    if (this.hasFrameTarget && !this.frameTarget.getAttribute("src")) {
      this.frameTarget.setAttribute("src", this.urlValue)
    }

    this.lastFocused = document.activeElement
    this.modalTarget.classList.add("is-open")
    this.modalTarget.setAttribute("aria-hidden", "false")
    document.body.style.overflow = "hidden"

    if (this.hasCloseButtonTarget) {
      this.closeButtonTarget.focus()
    }
  }

  close() {
    if (!this.hasModalTarget || !this.modalTarget.classList.contains("is-open")) return

    this.modalTarget.classList.remove("is-open")
    this.modalTarget.setAttribute("aria-hidden", "true")
    document.body.style.overflow = ""

    if (this.lastFocused && typeof this.lastFocused.focus === "function") {
      this.lastFocused.focus()
      this.lastFocused = null
    }
  }

  backdropClick(event) {
    if (event.target === this.modalTarget) {
      this.close()
    }
  }

  disconnect() {
    if (this.hasModalTarget && this.modalTarget.classList.contains("is-open")) {
      document.body.style.overflow = ""
    }
  }
}
