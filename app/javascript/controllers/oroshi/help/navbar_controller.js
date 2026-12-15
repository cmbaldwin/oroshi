import { Controller } from "@hotwired/stimulus"

// The navbar is data-turbo-permanent, so links that depend on the current page would go stale
// after Turbo visits. On every turbo:load, point the "?" button at the help page the layout put on
// <body data-oroshi-help-url> and make the language links reload the current page in that locale.
export default class extends Controller {
  static targets = ["help", "locale"]

  connect() {
    this.refresh()
  }

  refresh() {
    const helpUrl = document.body.dataset.oroshiHelpUrl
    if (this.hasHelpTarget && helpUrl) this.helpTarget.href = helpUrl

    this.localeTargets.forEach((link) => {
      const url = new URL(window.location.href)
      url.searchParams.set("locale", link.dataset.locale)
      url.hash = ""
      link.href = url.pathname + url.search
    })
  }
}
