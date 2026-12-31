import { Controller } from "@hotwired/stimulus"

// Spreadsheet-like editor for an order sheet grid ("row:pair" => cell).
//
// IME safety: one real <input> always sits in the selected cell and keeps focus, so
// a Japanese composition starts in it directly and focus never moves mid-word. It is
// invisible until something is typed. Keys that belong to a composition are ignored.
export default class extends Controller {
  static targets = ["canvas", "panel", "position", "status", "errors", "rowsLabel", "pairsLabel", "name", "setting"]
  static values = { grid: Object, url: String, buyers: Array, errors: Array, limits: Object, text: Object }

  connect() {
    this.grid = structuredClone(this.gridValue)
    // An empty Ruby hash arrives as {}, never as an array.
    this.grid.cells ||= {}
    this.sel = { r: 1, q: 1 }
    this.editing = false
    this.dirty = false
    this.revision = 0
    this.settingTargets.forEach((select) => { select.value = this.grid[select.dataset.setting] })
    this.buildInput()
    this.guard = (event) => {
      if (!this.dirty) return
      if (event.type === "turbo:before-visit") {
        if (!window.confirm(this.textValue.leave)) event.preventDefault()
      } else {
        event.preventDefault()
        event.returnValue = ""
      }
    }
    window.addEventListener("beforeunload", this.guard)
    document.addEventListener("turbo:before-visit", this.guard)
    this.showErrors(this.errorsValue)
    this.render()
  }

  disconnect() {
    window.removeEventListener("beforeunload", this.guard)
    document.removeEventListener("turbo:before-visit", this.guard)
    this.moving = true
    this.input.remove()
    this.list.remove()
  }

  // ── geometry ──────────────────────────────────────────────────────────────
  key(r, q) { return `${r}:${q}` }
  cell(r, q) { return this.grid.cells[this.key(r, q)] }

  headers() {
    return Object.entries(this.grid.cells)
      .filter(([, c]) => c.type === "header")
      .map(([k, c]) => { const [r, q] = k.split(":").map(Number); return { r, q, c } })
      .sort((a, b) => a.r - b.r)
  }

  covers(header, p) { return p >= header.q && p < header.q + (header.c.span || 1) }

  // The header drawn over (r, p), or null.
  headerAt(r, p) { return this.headers().find((h) => h.r === r && this.covers(h, p)) || null }

  // Last row header h owns in pair p.
  sectionEnd(h, p) {
    const next = this.headers().find((other) => other.r > h.r && this.covers(other, p))
    const end = next ? next.r - 1 : this.grid.rows
    return h.c.rows_until ? Math.min(end, h.c.rows_until) : end
  }

  ownerOf(r, p) {
    const above = this.headers().filter((h) => h.r < r && this.covers(h, p)).pop()
    return above && r <= this.sectionEnd(above, p) ? above : null
  }

  // ── rendering ─────────────────────────────────────────────────────────────
  render() {
    const { rows, pairs } = this.grid
    this.rowsLabelTarget.textContent = this.fill("rows", { count: rows })
    this.pairsLabelTarget.textContent = this.fill("pairs", { count: pairs })

    const canvas = this.canvasTarget
    canvas.style.gridTemplateColumns = `2.2rem repeat(${pairs}, minmax(6rem, 1fr))`
    canvas.setAttribute("aria-rowcount", rows + 1)
    canvas.setAttribute("aria-colcount", pairs + 1)
    // Removing the focused input blurs it, and focus must come back after the redraw.
    const focused = canvas.contains(document.activeElement)
    this.moving = true
    canvas.replaceChildren()
    this.moving = false

    const head = this.element_("div", "layout-line", { role: "row" })
    head.append(this.element_("div", "layout-axis", { role: "columnheader" }))
    for (let q = 1; q <= pairs; q++) {
      head.append(this.element_("div", "layout-axis", { role: "columnheader" }, this.fill("column", { number: q })))
    }
    canvas.append(head)

    for (let r = 1; r <= rows; r++) {
      const line = this.element_("div", "layout-line", { role: "row" })
      line.append(this.element_("div", "layout-axis layout-row-axis", { role: "rowheader" }, r))
      for (let q = 1; q <= pairs; q++) {
        const header = this.headerAt(r, q)
        if (header && header.q !== q) continue // spanned by a wide header
        line.append(this.renderCell(r, q, header))
      }
      canvas.append(line)
    }
    this.renderPanel()
    this.placeInput(focused)
  }

  element_(tag, className, attributes = {}, text = null) {
    const el = document.createElement(tag)
    el.className = className
    Object.entries(attributes).forEach(([name, value]) => el.setAttribute(name, value))
    if (text !== null) el.textContent = text
    return el
  }

  renderCell(r, q, header) {
    const c = this.cell(r, q)
    const el = this.element_("div", "layout-cell", { role: "gridcell", "data-r": r, "data-q": q, "aria-colindex": q + 1 })
    const owner = header || this.ownerOf(r, q)
    if (owner) el.style.setProperty("--layout-hue", this.hue(owner.c.key))
    el.classList.toggle("is-owned", !!owner && !header)

    if (header) {
      el.style.gridColumn = `span ${Math.max(1, Math.min(c.span || 1, this.grid.pairs - q + 1))}`
      el.classList.add("is-header")
      el.draggable = true
      el.addEventListener("dragstart", (e) => { this.dragging = { r, q }; e.dataTransfer.effectAllowed = "move" })
      el.addEventListener("dragend", () => { this.dragging = null })
    } else if (c) {
      el.classList.add(`is-${c.type}`)
      if (!owner) el.classList.add("is-orphan")
    }
    el.addEventListener("dragover", (e) => { if (this.dragging) { e.preventDefault(); el.classList.add("is-drop") } })
    el.addEventListener("dragleave", () => el.classList.remove("is-drop"))
    el.addEventListener("drop", (e) => { e.preventDefault(); this.dropAt(r, q) })
    el.addEventListener("mousedown", (e) => this.mousedown(e, r, q))
    el.addEventListener("dblclick", () => this.startEditing(true))

    if (c?.label !== undefined) el.append(this.element_("span", "layout-text", {}, c.label))
    if (c?.markers?.length) el.append(this.element_("span", "layout-markers", {}, c.markers.join(" ")))
    if (this.errorCells.has(this.key(r, q))) {
      el.classList.add("is-error")
      el.setAttribute("aria-invalid", "true")
    }
    el.setAttribute("aria-label", this.describe(r, q))
    el.setAttribute("aria-selected", this.sel.r === r && this.sel.q === q)
    return el
  }

  hue(key) {
    let n = 0
    for (const ch of String(key)) n = (n * 31 + ch.charCodeAt(0)) % 360
    return n
  }

  describe(r, q) {
    const c = this.cell(r, q)
    const what = c ? [this.textValue.types[c.type], c.label, ...(c.markers || [])].filter(Boolean).join(" ") : this.textValue.types.empty
    return `${this.fill("position", { row: r, column: q })} ${what}`
  }

  cellElement(r, q) { return this.canvasTarget.querySelector(`[data-r="${r}"][data-q="${q}"]`) }

  // ── the one input ─────────────────────────────────────────────────────────
  buildInput() {
    const input = this.element_("input", "layout-input", { type: "text", autocomplete: "off", maxlength: 40 })
    input.addEventListener("keydown", (e) => this.keydown(e))
    input.addEventListener("compositionstart", () => this.markEditing())
    input.addEventListener("input", () => this.markEditing())
    input.addEventListener("blur", () => { if (!this.moving) this.commit() })
    this.input = input

    const list = this.element_("datalist", "", { id: "layout-grid-buyers" })
    this.buyersValue.forEach((b) => list.append(this.element_("option", "", { value: b.handle }, b.name)))
    this.element.append(list)
    this.list = list
  }

  // Moving a focused input blurs it; `moving` keeps that from committing twice.
  placeInput(focus) {
    const el = this.cellElement(this.sel.r, this.sel.q)
    if (!el) return
    this.moving = true
    this.input.value = ""
    this.editing = false
    this.input.classList.remove("is-editing")
    this.input.removeAttribute("list")
    this.input.setAttribute("aria-label", this.describe(this.sel.r, this.sel.q))
    el.append(this.input)
    if (focus) this.input.focus({ preventScroll: true })
    this.moving = false
  }

  markEditing() {
    if (this.editing) return
    this.editing = true
    this.input.classList.add("is-editing")
    if (!this.headerAt(this.sel.r, this.sel.q)) this.input.setAttribute("list", "layout-grid-buyers")
  }

  startEditing(keepText) {
    const current = this.cell(this.sel.r, this.sel.q)?.label || ""
    this.markEditing()
    if (keepText) this.input.value = current
    this.input.focus()
    this.input.select()
  }

  // Writes the typed text into the selected cell.
  commit() {
    if (!this.editing) return
    const text = this.input.value.trim()
    this.editing = false
    const { r, q } = this.sel
    const current = this.cell(r, q)
    if (text === (current?.label || "")) return this.placeInput(this.canvasTarget.contains(document.activeElement))
    if (current?.type === "header") {
      if (text) current.label = text
    } else if (text) {
      const match = this.buyersValue.find((b) => b.handle === text || b.name === text)
      this.grid.cells[this.key(r, q)] = {
        type: "buyer", label: match ? match.handle : text, buyer_id: match ? match.id : null, markers: current?.markers || []
      }
    } else {
      this.grid.cells[this.key(r, q)] = { type: "blank" }
    }
    this.changed()
  }

  keydown(e) {
    // Enter, arrows and Escape belong to the IME while it is composing.
    if (e.isComposing || e.keyCode === 229) return
    const arrows = { ArrowUp: [-1, 0], ArrowDown: [1, 0], ArrowLeft: [0, -1], ArrowRight: [0, 1] }

    if (e.key === "Escape") {
      e.preventDefault()
      this.placeInput(true)
    } else if (e.key === "Enter") {
      e.preventDefault()
      if (this.editing) { this.commit(); this.move(1, 0) } else this.startEditing(true)
    } else if (e.key === "Tab" && this.editing) {
      e.preventDefault()
      this.commit()
      this.move(0, e.shiftKey ? -1 : 1)
    } else if (e.key === "F2") {
      e.preventDefault()
      this.startEditing(true)
    } else if (this.editing) {
      return
    } else if (arrows[e.key]) {
      e.preventDefault()
      if (e.altKey) this.shiftSection(...arrows[e.key])
      else this.move(...arrows[e.key])
    } else if (e.key === "Delete" || e.key === "Backspace") {
      e.preventDefault()
      this.clearCell()
    }
  }

  // ── selection ─────────────────────────────────────────────────────────────
  mousedown(e, r, q) {
    if (e.target === this.input && this.editing) return // caret placement
    // A panel field only fires "change" on blur: let it, while the old cell is still selected.
    if (this.panelTarget.contains(document.activeElement)) document.activeElement.blur()
    // Draggable headers need the default action; focus is restored right after.
    if (!this.headerAt(r, q)) e.preventDefault()
    this.select(r, q)
    requestAnimationFrame(() => this.input.focus({ preventScroll: true }))
  }

  select(r, q, focus = true) {
    this.commit()
    const header = this.headerAt(r, q)
    if (header) q = header.q
    this.sel = { r, q }
    this.canvasTarget.querySelectorAll("[aria-selected=true]").forEach((el) => el.setAttribute("aria-selected", "false"))
    this.cellElement(r, q)?.setAttribute("aria-selected", "true")
    this.renderPanel()
    this.placeInput(focus)
  }

  move(dr, dq) {
    let { r, q } = this.sel
    const header = this.headerAt(r, q)
    if (dq > 0 && header) q = header.q + (header.c.span || 1) - 1
    r = Math.min(Math.max(r + dr, 1), this.grid.rows)
    q = Math.min(Math.max(q + dq, 1), this.grid.pairs)
    this.select(r, q)
    this.cellElement(this.sel.r, this.sel.q)?.scrollIntoView({ block: "nearest", inline: "nearest" })
  }

  goto(e) {
    const [r, q] = e.params.cell.split(":").map(Number)
    if (r <= this.grid.rows && q <= this.grid.pairs) this.select(r, q)
  }

  // ── panel ─────────────────────────────────────────────────────────────────
  renderPanel() {
    const { r, q } = this.sel
    const c = this.cell(r, q)
    const type = c?.type || "empty"
    const owner = this.ownerOf(r, q)
    const panel = this.panelTarget
    this.positionTarget.textContent = this.fill("position", { row: r, column: q }) + (owner && type !== "header" ? ` · ${owner.c.label}` : "")
    panel.querySelectorAll("[name=cell_type]").forEach((radio) => { radio.checked = radio.value === type })
    panel.querySelector("[data-panel=buyer]").hidden = type !== "buyer"
    panel.querySelector("[data-panel=header]").hidden = type !== "header"
    panel.querySelector("[data-panel=rows]").hidden = type === "header" || !owner
    if (!c) return

    const fields = panel.querySelector(`[data-panel="${type}"]`)
    if (!fields) return
    const set = (name, value) => { fields.querySelector(`[name=${name}]`).value = value }
    set("label", c.label || "")
    if (type === "buyer") {
      set("buyer_id", c.buyer_id || "")
      set("markers", (c.markers || []).join(" "))
    } else {
      set("product", c.product_variation_id ? `v:${c.product_variation_id}` : c.product_id ? `p:${c.product_id}` : "")
      set("quantity_unit", c.quantity_unit || "receptacle")
      set("span", c.span || 1)
      set("height", this.sectionEnd({ r, q, c }, q) - r)
      fields.querySelector("[name=skip]").checked = !!c.skip
    }
  }

  type(e) {
    const { r, q } = this.sel
    const type = e.target.value
    const current = this.cell(r, q)
    const key = this.key(r, q)
    if (type === (current?.type || "empty")) return
    if (current?.type === "header" && !window.confirm(this.fill("delete_header", { label: current.label }))) return this.renderPanel()

    if (type === "empty") delete this.grid.cells[key]
    if (type === "blank") this.grid.cells[key] = { type: "blank" }
    if (type === "buyer") this.grid.cells[key] = { type: "buyer", label: current?.label || "", buyer_id: null, markers: [] }
    if (type === "header") {
      this.grid.cells[key] = {
        type: "header", key: `s_${Math.random().toString(36).slice(2, 10)}`, label: current?.label || this.textValue.new_section,
        span: 1, rows_until: Math.min(r + 10, this.grid.rows), product_id: null, product_variation_id: null,
        quantity_unit: "receptacle", skip: false
      }
    }
    this.changed()
  }

  field(e) {
    const { r, q } = this.sel
    const c = this.cell(r, q)
    if (!c) return
    const { name, value } = e.target

    if (name === "label") c.label = value.trim()
    if (name === "markers") c.markers = value.split(/[\s,、]+/).filter(Boolean)
    if (name === "buyer_id") {
      const buyer = this.buyersValue.find((b) => String(b.id) === value)
      c.buyer_id = buyer ? buyer.id : null
      if (buyer) c.label = buyer.handle
    }
    if (name === "product") {
      const option = e.target.selectedOptions[0]
      c.product_id = value ? Number(option.dataset.product) : null
      c.product_variation_id = value.startsWith("v:") ? Number(value.slice(2)) : null
    }
    if (name === "quantity_unit") c.quantity_unit = value
    if (name === "skip") c.skip = e.target.checked
    if (name === "height") c.rows_until = Math.min(r + Math.max(parseInt(value, 10) || 0, 0), this.grid.rows)
    if (name === "span" && !this.widen(c, parseInt(value, 10) || 1)) return this.renderPanel()
    this.changed()
  }

  widen(header, span) {
    const { r, q } = this.sel
    span = Math.min(Math.max(span, 1), this.grid.pairs - q + 1)
    for (let p = q + 1; p < q + span; p++) {
      const other = this.headerAt(r, p)
      if ((other && other.q !== q) || (!other && this.cell(r, p))) {
        this.flash(this.fill("cannot_widen", { row: r, column: p }))
        return false
      }
    }
    header.span = span
    return true
  }

  // ── edits ─────────────────────────────────────────────────────────────────
  touch() {
    this.dirty = true
    this.revision += 1
    this.say(this.textValue.unsaved, "text-warning")
  }

  changed() {
    this.touch()
    this.render()
  }

  setting(e) {
    this.grid[e.target.dataset.setting] = e.target.value
    this.changed()
  }

  clearCell() {
    const c = this.cell(this.sel.r, this.sel.q)
    if (!c) return
    if (c.type === "header" && !window.confirm(this.fill("delete_header", { label: c.label }))) return
    delete this.grid.cells[this.key(this.sel.r, this.sel.q)]
    this.changed()
  }

  insertRow() { this.shiftRows(1) }
  deleteRow() { this.shiftRows(-1) }

  // Insert or remove one row in this section's pair; the rows below it shift.
  shiftRows(direction) {
    const { r, q } = this.sel
    const owner = this.ownerOf(r, q)
    if (!owner || this.headerAt(r, q)) return this.flash(this.textValue.pick_row)
    const end = this.sectionEnd(owner, q)
    if (direction > 0 && this.cell(end, q)) return this.flash(this.textValue.section_full)

    const moved = {}
    for (let row = r; row <= end; row++) {
      const c = this.cell(row, q)
      if (!c) continue
      delete this.grid.cells[this.key(row, q)]
      if (direction > 0 || row !== r) moved[this.key(row + direction, q)] = c
    }
    Object.assign(this.grid.cells, moved)
    this.changed()
  }

  // ── moving sections ───────────────────────────────────────────────────────
  moveSection(e) {
    const directions = { up: [-1, 0], down: [1, 0], left: [0, -1], right: [0, 1] }
    this.shiftSection(...directions[e.params.dir])
  }

  shiftSection(dr, dq) {
    const header = this.headerAt(this.sel.r, this.sel.q)
    if (header) this.relocate(header, header.r + dr, header.q + dq)
  }

  dropAt(r, q) {
    if (!this.dragging) return
    const header = this.headerAt(this.dragging.r, this.dragging.q)
    this.dragging = null
    if (header) this.relocate(header, r, q)
    else this.render()
  }

  // Moves a header with every cell of its section to (r, q), unless something is in the way.
  relocate(h, r, q) {
    const span = h.c.span || 1
    const dr = r - h.r
    const dq = q - h.q
    if (dr === 0 && dq === 0) return this.render()

    const block = { [this.key(h.r, h.q)]: h.c }
    let height = 0
    for (let p = h.q; p < h.q + span; p++) {
      const end = this.sectionEnd(h, p)
      // An open-ended section only needs room for the rows it actually uses.
      if (h.c.rows_until) height = Math.max(height, end - h.r)
      for (let row = h.r + 1; row <= end; row++) {
        if (!this.cell(row, p)) continue
        block[this.key(row, p)] = this.cell(row, p)
        height = Math.max(height, row - h.r)
      }
    }
    if (r < 1 || q < 1 || q + span - 1 > this.grid.pairs || r + height > this.grid.rows) return this.flash(this.textValue.outside)

    const rest = { ...this.grid.cells }
    Object.keys(block).forEach((key) => delete rest[key])
    for (let p = q; p < q + span; p++) {
      for (let row = r; row <= r + height; row++) {
        const blocked = rest[this.key(row, p)] ||
          this.headers().some((o) => o.r === row && this.covers(o, p) && rest[this.key(o.r, o.q)])
        if (blocked) return this.flash(this.fill("occupied", { row, column: p }))
      }
    }

    const moved = {}
    for (const [key, c] of Object.entries(block)) {
      const [row, p] = key.split(":").map(Number)
      moved[this.key(row + dr, p + dq)] = c
    }
    if (h.c.rows_until) h.c.rows_until = Math.min(h.c.rows_until + dr, this.grid.rows)
    this.grid.cells = { ...rest, ...moved }
    this.sel = { r, q }
    this.changed()
  }

  // ── grid size ─────────────────────────────────────────────────────────────
  // Shrinking is refused while something sits in the row or column to remove.
  resize(e) {
    const { which, delta } = e.params
    const [min, max] = this.limitsValue[which]
    const size = this.grid[which] + delta
    if (size < min || size > max) return
    if (delta < 0 && this.occupied(which, this.grid[which])) return this.flash(this.textValue.not_empty)

    this.grid[which] = size
    if (delta < 0 && which === "rows") {
      this.headers().forEach((h) => { if (h.c.rows_until > size) h.c.rows_until = size })
    }
    this.sel = { r: Math.min(this.sel.r, this.grid.rows), q: Math.min(this.sel.q, this.grid.pairs) }
    this.changed()
  }

  occupied(which, last) {
    return Object.entries(this.grid.cells).some(([key, c]) => {
      const [r, q] = key.split(":").map(Number)
      return which === "rows" ? r >= last : q + (c.span || 1) - 1 >= last
    })
  }

  // ── save ──────────────────────────────────────────────────────────────────
  async save() {
    this.commit()
    const revision = this.revision
    this.say(this.textValue.saving, "text-muted")
    let response, body
    try {
      response = await fetch(this.urlValue, {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json", Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content || ""
        },
        body: JSON.stringify({ name: this.nameTarget.value, grid: this.grid })
      })
      body = await response.json()
    } catch {
      return this.flash(this.textValue.save_failed)
    }

    if (response.ok) {
      this.showErrors([])
      // Keep edits made while the request was in flight.
      if (revision === this.revision) {
        this.grid = body.grid
        this.dirty = false
        this.say(this.fill("saved", { count: body.sections }), "text-success")
      }
    } else {
      this.showErrors(body.errors || [])
      this.flash(body.errors?.length ? this.textValue.not_saved : this.textValue.save_failed)
    }
    this.render()
  }

  showErrors(errors) {
    this.errorCells = new Set(errors.map((e) => e.cell).filter(Boolean))
    this.errorsTarget.replaceChildren(...errors.slice(0, 20).map((error) => {
      const item = document.createElement("li")
      if (!error.cell) {
        item.textContent = error.message
        return item
      }
      const [row, column] = error.cell.split(":")
      item.append(this.element_("button", "btn btn-link btn-sm p-0 text-danger", {
        type: "button",
        "data-action": "oroshi--order-sheets--layout-grid#goto",
        "data-oroshi--order-sheets--layout-grid-cell-param": error.cell
      }, `${this.fill("position", { row, column })}: ${error.message}`))
      return item
    }))
  }

  fill(name, values) {
    return Object.entries(values).reduce((s, [k, v]) => s.replace(`%{${k}}`, v), this.textValue[name])
  }

  say(message, tone) {
    this.statusTarget.textContent = message
    this.statusTarget.className = `small fw-bold ${tone}`
  }

  flash(message) {
    this.say(message, "text-danger")
  }
}
