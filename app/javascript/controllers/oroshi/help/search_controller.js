import { Controller } from "@hotwired/stimulus"

// Help Center instant search: debounced fetch to /help/search.json, keyboard navigation,
// "/" focuses the box. Server-escaped *_html fields carry only <mark> highlights.
export default class extends Controller {
  static targets = ["input", "results"]
  static values = { url: String, empty: String, all: String }

  connect() {
    this.index = -1
    this.onKey = (event) => {
      const typing = event.target.closest("input, textarea, select, [contenteditable]")
      if (event.key === "/" && !typing && this.element.offsetParent !== null) {
        event.preventDefault()
        this.inputTarget.focus()
      }
    }
    document.addEventListener("keydown", this.onKey)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKey)
    clearTimeout(this.timer)
    this.controller?.abort()
  }

  query() {
    clearTimeout(this.timer)
    const q = this.inputTarget.value.trim()
    if (!q) return this.close()
    this.timer = setTimeout(() => this.fetch(q), 200)
  }

  async fetch(q) {
    this.controller?.abort()
    this.controller = new AbortController()
    const url = new URL(this.urlValue, window.location.origin)
    url.searchParams.set("q", q)
    try {
      const response = await fetch(url, { headers: { Accept: "application/json" }, signal: this.controller.signal })
      if (!response.ok) return
      const data = await response.json()
      if (data.query === this.inputTarget.value.trim()) this.render(data.results, q)
    } catch (error) {
      if (error.name !== "AbortError") console.error(error)
    }
  }

  render(results, q) {
    this.index = -1
    const list = this.resultsTarget
    list.replaceChildren()
    if (results.length === 0) {
      const empty = document.createElement("div")
      empty.className = "oroshi-help-search-empty"
      empty.textContent = this.emptyValue
      list.append(empty)
    }
    results.forEach((result) => {
      const link = document.createElement("a")
      link.href = result.url
      link.className = "oroshi-help-search-option"
      link.setAttribute("role", "option")
      link.innerHTML = `<span class="title">${result.title_html}</span>` +
        (result.heading_html ? `<span class="heading">${result.heading_html}</span>` : "") +
        `<span class="snippet">${result.snippet_html}</span>`
      list.append(link)
    })
    const all = document.createElement("a")
    const url = new URL(this.urlValue.replace(/\.json(?=\?|$)/, ""), window.location.origin)
    url.searchParams.set("q", q)
    all.href = url.pathname + url.search
    all.className = "oroshi-help-search-all"
    all.textContent = this.allValue
    list.append(all)
    list.hidden = false
  }

  navigate(event) {
    const options = [...this.resultsTarget.querySelectorAll("a")]
    if (event.key === "Escape") return this.close()
    if (this.resultsTarget.hidden || options.length === 0) return
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      this.index = (this.index + (event.key === "ArrowDown" ? 1 : -1) + options.length) % options.length
      options.forEach((option, i) => option.classList.toggle("active", i === this.index))
      options[this.index].scrollIntoView({ block: "nearest" })
    } else if (event.key === "Enter" && this.index >= 0) {
      event.preventDefault()
      options[this.index].click()
    }
  }

  submit(event) {
    if (!this.inputTarget.value.trim()) event.preventDefault()
  }

  close() {
    this.resultsTarget.hidden = true
    this.resultsTarget.replaceChildren()
    this.index = -1
  }
}
