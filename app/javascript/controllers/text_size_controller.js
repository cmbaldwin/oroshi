import { Controller } from "@hotwired/stimulus"

// Navbar A−/A＋ buttons. Scales the root font size (rem-based UI scales with
// it) and remembers the choice per browser. The layout <head> applies the
// saved value before first paint.
const STEPS = [100, 112.5, 125, 137.5]
const KEY = "fk-font-scale"

export default class extends Controller {
  connect() { this.apply(this.current) }

  larger() { this.apply(STEPS[Math.min(this.index + 1, STEPS.length - 1)]) }
  smaller() { this.apply(STEPS[Math.max(this.index - 1, 0)]) }

  get current() {
    const saved = parseFloat(localStorage.getItem(KEY))
    return STEPS.includes(saved) ? saved : 100
  }

  get index() { return STEPS.indexOf(this.current) }

  apply(step) {
    localStorage.setItem(KEY, step)
    document.documentElement.style.setProperty("--fk-font-scale", `${step}%`)
    this.element.dataset.scale = step
  }
}
