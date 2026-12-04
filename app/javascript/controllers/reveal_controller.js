import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["item"]

  connect() {
    if (!("IntersectionObserver" in window)) {
      this.revealAll()
      return
    }

    document.documentElement.classList.add("ww-reveal-ready")

    this.observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible")
            this.observer.unobserve(entry.target)
          }
        })
      },
      { threshold: 0.12, rootMargin: "0px 0px -40px 0px" }
    )

    const items = this.hasItemTarget ? this.itemTargets : [this.element]
    items.forEach((el) => this.observer.observe(el))
  }

  disconnect() {
    if (this.observer) {
      this.observer.disconnect()
    }
  }

  revealAll() {
    const items = this.hasItemTarget ? this.itemTargets : [this.element]
    items.forEach((el) => el.classList.add("is-visible"))
  }
}
