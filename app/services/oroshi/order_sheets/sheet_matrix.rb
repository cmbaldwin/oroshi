# frozen_string_literal: true

# A scan laid out like its printed sheet: `rows` for the table, and the rows of the
# scan that have no place on it.
class Oroshi::OrderSheets::SheetMatrix
  # kind: header | buyer | blank | none. A header covers `span` pairs.
  Cell = Struct.new(:address, :kind, :label, :markers, :buyer_id, :section, :span, :items, :total, keyword_init: true)

  # Section key => compiled section of a layout.
  def self.sections(layout)
    return {} unless layout

    Oroshi::OrderSheets::LayoutGrid.new(layout.grid).sections.map(&:deep_stringify_keys).index_by { |section| section["key"] }
  end

  attr_reader :sections, :rows, :not_placed

  def initialize(scan)
    grid = scan.layout&.grid.to_h
    @cells = grid.fetch("cells", {})
    @sections = self.class.sections(scan.layout)
    @places = @sections.values.flat_map { |section| section["rows"].map { |row| [ row["cell"], [ section, row ] ] } }.to_h
    items = scan.items.includes(:buyer, product_variation: :product).to_a
    @by_cell = items.group_by(&:cell)
    @not_placed = items.reject { |item| @places.key?(item.cell) }
    @totals = items.reject(&:skip).group_by(&:section_key).transform_values { |list| list.sum { |item| item.quantity || 0 } }
    @rows = (1..grid["rows"].to_i).map { |row| build_row(row, grid["pairs"].to_i) }
  end

  # The writing cell at an address, or nil.
  def cell(address)
    writing_cell(address) if @places.key?(address)
  end

  private

  def build_row(row, pairs)
    covered = 0
    (1..pairs).filter_map do |pair|
      next if pair <= covered

      address = "#{row}:#{pair}"
      next writing_cell(address) unless @cells.dig(address, "type") == "header"

      header = @cells[address]
      span = [ header["span"].to_i, 1 ].max
      covered = pair + span - 1
      Cell.new(address: address, kind: "header", label: header["label"], section: @sections[header["key"]],
               span: span, total: @totals[header["key"]])
    end
  end

  def writing_cell(address)
    section, row = @places[address]
    Cell.new(address: address, kind: section ? @cells.dig(address, "type") : "none", label: row&.dig("label"),
             markers: row&.dig("markers") || [], buyer_id: row&.dig("buyer_id"), section: section, span: 1,
             items: @by_cell.fetch(address, []))
  end
end
