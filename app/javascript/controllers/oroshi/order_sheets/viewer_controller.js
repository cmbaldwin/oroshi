import { Controller } from "@hotwired/stimulus"

// Zoom by width inside a scrolling pane; drag with the mouse to move (touch scrolls natively).
export default class extends Controller {
  static targets = ["pane", "image"]

  zoom = 1

  zoomIn() { this.show(this.zoom * 1.4) }
  zoomOut() { this.show(this.zoom / 1.4) }
  fit() { this.show(1) }

  // Keeps the middle of the view in place.
  show(zoom) {
    const pane = this.paneTarget
    const next = Math.min(8, Math.max(1, zoom))
    const ratio = next / this.zoom
    const x = (pane.scrollLeft + pane.clientWidth / 2) * ratio - pane.clientWidth / 2
    const y = (pane.scrollTop + pane.clientHeight / 2) * ratio - pane.clientHeight / 2
    this.zoom = next
    this.imageTarget.style.width = `${next * 100}%`
    pane.scrollTo(x, y)
  }

  grab(event) {
    if (event.pointerType !== "mouse" || event.button !== 0) return
    this.paneTarget.setPointerCapture(event.pointerId)
    this.held = true
  }

  drag(event) {
    if (this.held) this.paneTarget.scrollBy(-event.movementX, -event.movementY)
  }

  drop() { this.held = false }
}
