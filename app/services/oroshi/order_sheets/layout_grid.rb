# frozen_string_literal: true

# The order sheet grid: the only stored form of a layout. `new` keeps whitelisted
# keys only, so `to_h` is safe to save whatever the browser sent; `errors` says what
# is wrong cell by cell, and `sections` compiles the grid for the reader.
#
#   { "rows" => 24, "pairs" => 5, "paper" => "a4", "orientation" => "landscape",
#     "cells" => { "row:pair" => { "type" => "header" | "buyer" | "blank", ... } } }
#
# A pair is a narrow label cell plus a writing cell. A header owns the cells below it
# in its pair(s), until the next header or its `rows_until` row.
class Oroshi::OrderSheets::LayoutGrid
  ROWS = (4..44)
  PAIRS = (1..7)
  MAX_CELLS = 400
  MAX_BYTES = 64.kilobytes
  MAX_LABEL = 40
  MAX_MARKERS = 6
  MAX_MARKER = 12
  # Short and long side in mm.
  PAPERS = { "a4" => [ 210, 297 ], "b4" => [ 257, 364 ], "a3" => [ 297, 420 ] }.freeze
  ORIENTATIONS = %w[landscape portrait].freeze
  QUANTITY_UNITS = %w[receptacle item].freeze
  # Printed height taken by margins, title band and notes band (order_sheet.typ).
  CHROME_MM = 32
  MIN_ROW_MM = 6.0
  MAX_ROW_MM = 12.0

  attr_reader :rows, :pairs, :paper, :orientation, :cells

  def self.new_key = "s_#{SecureRandom.hex(4)}"

  def initialize(raw)
    raw = hash(raw)
    @rows = integer(raw["rows"]).to_i
    @pairs = integer(raw["pairs"]).to_i
    @paper = raw["paper"].presence || "a4"
    @orientation = raw["orientation"].presence || "landscape"
    @parse_errors = []
    @cells = clean_cells(hash(raw["cells"]))
  end

  def to_h
    { "rows" => rows, "pairs" => pairs, "paper" => paper, "orientation" => orientation, "cells" => cells }
  end

  # Height of one printed row, or nil when the paper is unknown.
  def row_height_mm
    short, long = PAPERS[paper]
    return unless short && rows.positive?

    [ ((orientation == "portrait" ? long : short) - CHROME_MM).fdiv(rows), MAX_ROW_MM ].min
  end

  def valid? = errors.empty?

  # [{ "cell" => "3:1" or nil, "code" => "orphan", "message" => "..." }]
  def errors
    @errors ||= begin
      @found = @parse_errors.dup
      check_size
      if @found.none? { |e| e["cell"].nil? }
        check_cells
        check_sections
        check_records
      end
      @found
    end
  end

  # One entry per header, in reading order. Never queries the database.
  def sections
    headers.map do |row, pair, header|
      span = header["span"]
      body = body_cells.select { |r, p, _| owner(r, p)&.first(2) == [ row, pair ] }.sort_by { |r, p, _| [ p, r ] }
      header.slice("key", "label", "product_id", "product_variation_id", "quantity_unit", "skip").merge(
        "column_pair" => pair, "span" => span,
        "rows" => body.map do |r, p, cell|
          { "cell" => "#{r}:#{p}", "label" => cell["label"], "buyer_id" => cell["buyer_id"],
            "markers" => cell["markers"] || [] }
        end
      )
    end
  end

  # [row, pair, cell] for every cell at a well-formed address.
  def entries
    @entries ||= cells.map { |address, cell| [ *address.split(":").map(&:to_i), cell ] }.sort_by { |r, p, _| [ r, p ] }
  end

  private

  def headers = @headers ||= entries.select { |_, _, c| c["type"] == "header" }
  def body_cells = @body_cells ||= entries.reject { |_, _, c| c["type"] == "header" }

  def covers?(header_pair, header, pair) = pair >= header_pair && pair < header_pair + header["span"]

  # The header whose section holds (row, pair), or nil.
  def owner(row, pair)
    found = headers.reverse_each.find { |r, p, h| r < row && covers?(p, h, pair) }
    return unless found

    until_row = found[2]["rows_until"]
    found if until_row.nil? || row <= until_row
  end

  # --- Whitelist ---------------------------------------------------------------

  def hash(value)
    value = value.to_unsafe_h if value.respond_to?(:to_unsafe_h)
    value.is_a?(Hash) ? value.stringify_keys : {}
  end

  def string(value)
    value.is_a?(String) || value.is_a?(Numeric) ? value.to_s.strip : ""
  end

  def integer(value)
    return value if value.is_a?(Integer)

    value.to_i if value.is_a?(String) && value.match?(/\A\d{1,18}\z/)
  end

  def clean_cells(raw)
    if raw.size > MAX_CELLS
      parse_error(nil, :too_many_cells, max: MAX_CELLS)
      return {}
    end

    raw.each_with_object({}) do |(address, value), cells|
      next parse_error(nil, :out_of_bounds) unless address.match?(/\A[1-9]\d?:[1-9]\z/)

      cell = clean_cell(hash(value))
      cell ? cells[address] = cell : parse_error(address, :cell_type)
    end
  end

  def clean_cell(value)
    case value["type"]
    when "header"
      key = string(value["key"])
      { "type" => "header", "key" => key.match?(/\A[\w-]{1,40}\z/) ? key : self.class.new_key,
        "label" => string(value["label"]), "span" => integer(value["span"]) || 1,
        "rows_until" => integer(value["rows_until"]),
        "product_id" => integer(value["product_id"]),
        "product_variation_id" => integer(value["product_variation_id"]),
        "quantity_unit" => value["quantity_unit"].presence || "receptacle",
        "skip" => [ true, "true", "1" ].include?(value["skip"]) }
    when "buyer"
      markers = value["markers"].is_a?(Array) ? value["markers"].map { |m| string(m) }.compact_blank : []
      { "type" => "buyer", "label" => string(value["label"]), "buyer_id" => integer(value["buyer_id"]),
        "markers" => markers }
    when "blank"
      { "type" => "blank" }
    end
  end

  # --- Checks ------------------------------------------------------------------

  def error(cell, code, **options)
    { "cell" => cell, "code" => code.to_s,
      "message" => I18n.t("oroshi.order_sheets.layouts.errors.#{code}", **options) }
  end

  def parse_error(cell, code, **) = @parse_errors << error(cell, code, **)

  def add(cell, code, **) = @found << error(cell, code, **)

  def check_size
    add(nil, :rows_range, min: ROWS.min, max: ROWS.max) unless ROWS.cover?(rows)
    add(nil, :pairs_range, min: PAIRS.min, max: PAIRS.max) unless PAIRS.cover?(pairs)
    return add(nil, :paper) unless PAPERS.key?(paper) && ORIENTATIONS.include?(orientation)

    add(nil, :no_fit, rows: rows) if ROWS.cover?(rows) && row_height_mm < MIN_ROW_MM
  end

  def check_cells
    entries.each do |row, pair, cell|
      address = "#{row}:#{pair}"
      add(address, :out_of_bounds) if row > rows || pair > pairs
      next if cell["type"] == "blank"

      add(address, :label_required) if cell["label"].blank?
      add(address, :label_too_long, max: MAX_LABEL) if cell["label"].length > MAX_LABEL
      next check_header(address, row, pair, cell) if cell["type"] == "header"

      markers = cell["markers"]
      if markers.size > MAX_MARKERS || markers.any? { |m| m.length > MAX_MARKER }
        add(address, :markers, max: MAX_MARKERS, length: MAX_MARKER)
      end
    end
  end

  def check_header(address, row, pair, header)
    span = header["span"]
    add(address, :span) if span < 1 || pair + span - 1 > pairs
    add(address, :rows_until) if header["rows_until"] && !header["rows_until"].between?(row, rows)
    add(address, :quantity_unit) unless QUANTITY_UNITS.include?(header["quantity_unit"])
    (pair + 1...pair + span.clamp(1, PAIRS.max)).each do |q|
      add("#{row}:#{q}", :overlap, label: header["label"]) if cells.key?("#{row}:#{q}")
    end
  end

  def check_sections
    seen = {}
    body_cells.each do |row, pair, cell|
      section = owner(row, pair)
      next add("#{row}:#{pair}", :orphan) unless section
      next unless cell["type"] == "buyer"

      identity = [ section.first(2), cell["buyer_id"] || cell["label"], cell["markers"].sort ]
      add("#{row}:#{pair}", :duplicate_row, label: cell["label"]) if seen[identity]
      seen[identity] = true
    end

    headers.group_by { |_, _, h| h["key"] }.each_value do |group|
      group.drop(1).each { |row, pair, _| add("#{row}:#{pair}", :duplicate_key) }
    end
  end

  # Every referenced record must exist and still be active.
  def check_records
    buyers = records(Oroshi::Buyer, "buyer_id")
    products = records(Oroshi::Product, "product_id")
    variations = records(Oroshi::ProductVariation.includes(:product), "product_variation_id")

    entries.each do |row, pair, cell|
      address = "#{row}:#{pair}"
      check_record(address, :buyer, cell["buyer_id"], buyers)
      check_record(address, :product, cell["product_id"], products)
      variation = check_record(address, :variation, cell["product_variation_id"], variations)
      next unless variation

      add(address, :inactive_product) unless variation.product.active
      add(address, :variation_mismatch) if cell["product_id"] && variation.product_id != cell["product_id"]
    end
  end

  def records(scope, field)
    ids = cells.values.filter_map { |c| c[field] }.uniq
    ids.empty? ? {} : scope.where(id: ids).index_by(&:id)
  end

  def check_record(address, kind, id, found)
    return unless id

    record = found[id]
    add(address, :"unknown_#{kind}") unless record
    add(address, :"inactive_#{kind}") if record && !record.active
    record
  end
end
