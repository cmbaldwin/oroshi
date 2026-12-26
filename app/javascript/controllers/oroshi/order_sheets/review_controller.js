import { Controller } from "@hotwired/stimulus"

// Review page of a scanned sheet: the row dialog, the "needs a look" filter and the plan.
// Turbo prefetches the dialog's links on hover, so a click usually shows the form at once.
export default class extends Controller {
  static targets = ["dialog", "dialogTitle", "grid", "filtered", "filterButton", "plan"]
  static values = { planUrl: String }

  // --- Dialog ---------------------------------------------------------------------

  // On a link that targets the dialog's frame; Turbo loads the form.
  open({ currentTarget: link }) {
    this.lastId = link.id
    this.dialogTitleTarget.textContent = link.dataset.label
    this.frame.replaceChildren()
    if (!this.dialogTarget.open) this.dialogTarget.showModal()
  }

  close() { this.dialogTarget.close() }

  // A click on the backdrop reaches the dialog element itself.
  backdrop(event) {
    if (event.target === this.dialogTarget) this.close()
  }

  closed() {
    this.frame.removeAttribute("src")
    this.frame.replaceChildren()
    this.focusLast()
  }

  focusField() {
    const field = this.frame.querySelector("[data-sheet-autofocus]")
    field?.focus()
    field?.select()
  }

  saved({ detail }) {
    if (!detail.success) return
    this.close()
    this.refreshPlan()
  }

  // The grid is replaced after a save; keep the keyboard where it was.
  gridTargetConnected() {
    this.showFilter()
    this.focusLast()
  }

  focusLast() {
    if (this.hasDialogTarget && this.dialogTarget.open) return
    if (this.lastId) document.getElementById(this.lastId)?.focus({ preventScroll: true })
  }

  // A pack size that belongs to one variation picks it, until one is picked by hand.
  predict({ target }) {
    const fields = target.closest("fieldset[data-packs]")
    if (!fields) return
    if (target.name.endsWith("[product_variation_id]")) fields.dataset.picked = "true"
    if (!target.name.endsWith("[pack_size]") || fields.dataset.picked) return
    const variation = JSON.parse(fields.dataset.packs)[target.value]
    if (variation) fields.querySelector("select[name$='[product_variation_id]']").value = variation
  }

  get frame() { return this.dialogTarget.querySelector("turbo-frame") }

  // --- Rows that need a look ----------------------------------------------------------

  // Blockers first, then checks; starts after the row opened last.
  next() {
    for (const state of ["blocker", "check"]) {
      const links = [...this.gridTarget.querySelectorAll(`a[data-state='${state}']`)]
      if (!links.length) continue
      const last = this.lastId && document.getElementById(this.lastId)
      const after = last && links.find((link) => last.compareDocumentPosition(link) & Node.DOCUMENT_POSITION_FOLLOWING)
      const link = after || links[0]
      link.scrollIntoView({ block: "center", inline: "center" })
      link.click()
      return
    }
  }

  toggleFilter() {
    this.filteredTarget.dataset.filter = this.filteredTarget.dataset.filter === "on" ? "off" : "on"
    this.showFilter()
  }

  showFilter() {
    if (this.hasFilterButtonTarget) this.filterButtonTarget.setAttribute("aria-pressed", this.filteredTarget.dataset.filter === "on")
  }

  // --- Date, sections and plan ------------------------------------------------------------

  submitForm({ currentTarget }) { currentTarget.requestSubmit() }

  // Works the plan out again with the choices made so far.
  refreshPlan() {
    if (!this.hasPlanTarget) return
    const choices = new URLSearchParams()
    this.planTarget.querySelectorAll("select[data-choice]").forEach((select) => choices.set(select.name, select.value))
    this.planTarget.querySelector("button[type='submit']")?.setAttribute("disabled", "")
    this.planTarget.src = `${this.planUrlValue}?${choices}`
  }
}
