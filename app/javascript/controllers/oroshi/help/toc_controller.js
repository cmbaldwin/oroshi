import { Controller } from "@hotwired/stimulus"

// Highlights the "On this page" entry for the heading currently in view; also hosts print().
export default class extends Controller {
  static targets = ["link"]

  connect() {
    if (!this.hasLinkTarget || !("IntersectionObserver" in window)) return
    const headings = this.linkTargets
      .map((link) => document.getElementById(decodeURIComponent(link.hash.slice(1))))
      .filter(Boolean)
    this.observer = new IntersectionObserver((entries) => {
      const visible = entries.filter((entry) => entry.isIntersecting)
      if (visible.length) this.activate(visible[0].target.id)
    }, { rootMargin: "0px 0px -70% 0px" })
    headings.forEach((heading) => this.observer.observe(heading))
  }

  disconnect() {
    this.observer?.disconnect()
  }

  activate(id) {
    this.linkTargets.forEach((link) => {
      link.classList.toggle("active", decodeURIComponent(link.hash.slice(1)) === id)
    })
  }

  print() {
    window.print()
  }
}
