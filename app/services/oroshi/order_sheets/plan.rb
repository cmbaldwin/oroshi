# frozen_string_literal: true

# What confirming a scan would do, worked out without writing anything. The review page
# shows it and Confirm saves the same thing; `digest` proves that both saw one plan.
#
#   plan = Oroshi::OrderSheets::Plan.new(scan, choices: { "12-34-5-n" => "skip" })
#
# A line is one order: the active rows of one buyer, variation, receptacle and bundling.
class Oroshi::OrderSheets::Plan
  QUANTITIES = %w[item_quantity receptacle_quantity freight_quantity].freeze
  MAX_QUANTITY = 2_147_483_647 # integer columns

  # action       create | add | replace | skip, or nil when the operator has to choose
  # order        the new order (unsaved); for a replacement see #target
  # bundle_with  the Line or saved Order whose shipment this one joins
  Line = Struct.new(:key, :items, :fill, :receptacle, :existing, :options, :action, :order, :quantities,
                    :bundle_with, :blockers, :warnings, keyword_init: true) do
    def buyer = items.first.buyer
    def product_variation = items.first.product_variation
    def bundled? = items.first.bundled
    def creates? = action.in?(%w[create add])
    def replaces? = action == "replace"
    def skips? = action == "skip"
    # The order this line ends up in; nil when skipped.
    def target = replaces? ? existing.first : (order if creates?)
    def before = existing.first.attributes.slice(*QUANTITIES)
  end

  attr_reader :scan, :lines, :sections, :unchecked_count

  def initialize(scan, choices: {})
    @scan = scan
    @date = scan.shipping_date
    @choices = choices.to_h.stringify_keys
    @sections = Oroshi::OrderSheets::SheetMatrix.sections(scan.layout)
    build_lines(active_rows)
    @lines.each { |line| bundle(line) if line.fill && line.bundled? && line.creates? }
    @lines.each { |line| check(line) }
  end

  # Problems of the sheet as a whole.
  def blockers
    [ (:date_missing unless @date), (:no_rows if lines.empty?) ].compact
  end

  def blockers? = blockers.any? || lines.any? { |line| line.blockers.any? }

  def summary
    @summary ||= {
      create: lines.count(&:creates?), replace: lines.count(&:replaces?), skip: lines.count(&:skips?),
      boxes: lines.reject(&:skips?).sum { |line| line.quantities["receptacle_quantity"].to_i }
    }
  end

  def digest
    Digest::SHA256.hexdigest([ @date, blockers, lines.map { |line| fingerprint(line) } ].to_json)
  end

  # Orders made from an earlier sheet of this date that this sheet does not mention.
  # Listed only, never changed.
  def missing_orders
    @missing_orders ||= begin
      mentioned = lines.map { |line| [ line.buyer&.id, line.product_variation&.id ] }
      ids = Oroshi::OrderSheetScanItem.where(scan_id: confirmed_scans.map(&:id)).where.not(order_id: nil).select(:order_id)
      Oroshi::Order.non_template.where(id: ids, shipping_date: @date).includes(:buyer, :product_variation).order(:id)
                   .reject { |order| mentioned.include?([ order.buyer_id, order.product_variation_id ]) }
    end
  end

  # Other confirmed sheets for this date.
  def confirmed_scans
    @confirmed_scans ||= if @date
                           Oroshi::OrderSheetScan.confirmed.where(shipping_date: @date).where.not(id: scan.id).order(:id).to_a
    else
      []
    end
  end

  # Other scans of the very same file.
  def same_file_scans
    @same_file_scans ||= begin
      blobs = ActiveStorage::Blob.where(checksum: scan.file.blob&.checksum).where.not(checksum: nil)
      files = ActiveStorage::Attachment.where(record_type: scan.class.polymorphic_name, name: "file", blob_id: blobs.select(:id))
      Oroshi::OrderSheetScan.where(id: files.select(:record_id)).where.not(id: scan.id).order(:id).to_a
    end
  end

  private

  def active_rows
    rows = scan.items.includes(buyer: :shipping_methods, product_variation: %i[product default_shipping_receptacle])
               .reject { |row| row.skip || row.section_key.in?(scan.excluded_sections) }
    @unchecked_count = rows.count(&:needs_review)
    rows
  end

  def build_lines(rows)
    complete, incomplete = rows.partition { |row| row.buyer && row.product_variation }
    defaults = Oroshi::OrderSheets::OrderDefaults.new(complete)
    fills = complete.index_with { |row| defaults.for(row) }
    receptacles = fills.transform_values(&:shipping_receptacle)
    groups = complete.group_by { |row| [ row.buyer_id, row.product_variation_id, receptacles[row]&.id, row.bundled ] }
    @lines_per_pair = groups.keys.map { |key| key.first(2) }.tally

    @lines = incomplete.map { |row| incomplete_line(row) }
    @lines += groups.map { |key, items| build_line(key, items, fills[items.first], receptacles[items.first]) }
    @lines.sort_by! { |line| [ line.items.first.position, line.items.first.id ] }
  end

  def incomplete_line(row)
    Line.new(key: "row-#{row.id}", items: [ row ], existing: [], options: [ "create" ], action: "create",
             quantities: {}, blockers: row_blockers([ row ]), warnings: [])
  end

  def build_line(key, items, fill, receptacle)
    buyer_id, variation_id, receptacle_id, bundled = key
    existing = same_day.select { |order| order.buyer_id == buyer_id && order.product_variation_id == variation_id }
    options, default = options_for(existing, alone: @lines_per_pair[key.first(2)] == 1)
    name = [ buyer_id, variation_id, receptacle_id.to_i, bundled ? "b" : "n" ].join("-")
    action = options.include?(@choices[name]) ? @choices[name] : default

    line = Line.new(key: name, items: items, fill: fill, receptacle: receptacle, existing: existing, options: options,
                    action: action, blockers: [], warnings: [])
    # A replaced order keeps its receptacle, so its boxes hold what that one holds.
    line.quantities = quantities(line, line.replaces? ? existing.first.shipping_receptacle : receptacle)
    line.order = new_order(line)
    line
  end

  # [offered actions, default]. Two lines must never replace the same order, and a
  # shipped or billed order is never touched.
  def options_for(existing, alone:)
    return [ %w[create], "create" ] if existing.empty?
    return [ %w[add skip], nil ] unless alone && existing.one? && !existing.first.shipped? && existing.first.payment_receipt_id.nil?

    [ %w[replace add skip], "replace" ]
  end

  # Every order those buyers have on the date, oldest first.
  def same_day
    @same_day ||= if @date
                    Oroshi::Order.non_template.where(shipping_date: @date, buyer_id: scan.items.map(&:buyer_id).compact.uniq)
                                 .includes(:shipping_receptacle, :shipping_method).order(:id).to_a
    else
      []
    end
  end

  def new_order(line)
    fill = line.fill
    order = Oroshi::Order.new(
      buyer: line.buyer, product_variation: line.product_variation, shipping_receptacle: line.receptacle,
      shipping_method: fill.shipping_method, status: :confirmed, adjustment: 0,
      sale_price_per_item: fill.sale_price_per_item, add_buyer_optional_cost: fill.add_buyer_optional_cost,
      bundled_shipping_receptacle: fill.bundled_shipping_receptacle(bundled: line.bundled?), **line.quantities
    )
    if @date
      order.assign_attributes(
        shipping_date: @date, arrival_date: fill.arrival_date(@date), manufacture_date: fill.manufacture_date(@date),
        expiration_date: fill.expiration_date(@date)
      )
    end
    order
  end

  # --- Quantities ----------------------------------------------------------------

  # Boxes and items of all rows together; {} while a row cannot be counted yet.
  def quantities(line, receptacle)
    return {} if receptacle.nil? || line.items.any? { |row| row.problems.any? || !sections.key?(row.section_key) }

    boxes = 0
    items = 0
    loose = Hash.new(0) # items per box => items written as items
    line.items.each do |row|
      per_box = per_box(row, receptacle) or return {}
      count = row.quantity.to_i
      if sections[row.section_key]["quantity_unit"] == "item"
        items += count
        loose[per_box] += count
      else
        items += count * per_box
        boxes += count
      end
    end
    boxes += loose.sum { |per_box, count| count.ceildiv(per_box) }
    freight = [ boxes.ceildiv([ receptacle.default_freight_bundle_quantity.to_i, 1 ].max), 1 ].max
    { "item_quantity" => items, "receptacle_quantity" => boxes, "freight_quantity" => freight }
  end

  # nil when nothing says how many fit. A pack size equal to the variation's own only
  # chose the variation; any other is what this row was packed with.
  def per_box(row, receptacle)
    variation = row.product_variation
    return row.pack_size if row.pack_size && row.pack_size != variation.default_per_box

    known = receptacle.id == variation.default_shipping_receptacle_id && variation.default_per_box.to_i.positive?
    sizes = %i[interior_height interior_width interior_depth].map { |side| receptacle[side] } +
            %i[exterior_height exterior_width exterior_depth].map { |side| variation.product[side] }
    return unless known || sizes.all? { |size| size.to_f.positive? }

    [ variation.find_per_box_quantity(receptacle), 1 ].max
  end

  # --- Bundling -------------------------------------------------------------------

  # Joins the buyer's largest order that ships on its own that day by the same method:
  # one from this sheet first, then one that already exists.
  def bundle(line)
    method_id = line.order.shipping_method_id or return
    own = lines.select { |other| other.fill && other.target && ships_alone?(other) && joins?(other.target, line, method_id) }
    line.bundle_with = own.max_by { |other| other.quantities["freight_quantity"].to_i } ||
                       same_day.select { |order| order.bundled_with_order_id.nil? && joins?(order, line, method_id) }
                               .max_by(&:freight_quantity)
    return if line.bundle_with

    line.warnings << :bundle_target_missing
    line.order.bundled_shipping_receptacle = line.fill.bundled_shipping_receptacle(bundled: false)
  end

  def ships_alone?(line)
    line.replaces? ? line.existing.first.bundled_with_order_id.nil? : !line.bundled?
  end

  def joins?(order, line, method_id)
    order.buyer_id == line.buyer.id && order.shipping_method_id == method_id
  end

  # --- Checks ---------------------------------------------------------------------

  def check(line)
    return if line.fill.nil? || line.skips?

    line.blockers.concat(row_blockers(line.items))
    line.blockers.concat(count_blockers(line)) if line.blockers.empty?
    line.blockers << :choose_action if line.action.nil?
    if line.replaces?
      line.warnings << :overrides_ignored if line.items.any? { |row| row.overrides.any? }
    else
      check_new_order(line)
    end
  end

  def row_blockers(rows)
    problems = rows.flat_map(&:problems)
    problems << :section_unknown if rows.any? { |row| !sections.key?(row.section_key) }
    problems.uniq
  end

  def count_blockers(line)
    return [ line.receptacle ? :per_box_unknown : :pick_receptacle ] if line.quantities.empty?

    line.quantities.values.max > MAX_QUANTITY ? [ :quantity_invalid ] : []
  end

  def check_new_order(line)
    order = line.order
    # The receptacle is part of what makes a line, so only the other settings can differ.
    line.blockers << :conflicting_rows if line.items.map { |row| row.overrides.except("shipping_receptacle_id") }.uniq.many?
    line.blockers << :pick_shipping_method unless order.shipping_method
    if order.shipping_date
      line.blockers << :pick_expiration unless order.expiration_date
      line.blockers << :expires_too_early if order.expiration_date && order.expiration_date <= order.manufacture_date
    end
    line.warnings << :no_price unless order.sale_price_per_item.positive?
  end

  # --- Digest ---------------------------------------------------------------------

  def fingerprint(line)
    order = line.order if line.creates?
    [ line.key, line.items.map(&:id), line.action, line.quantities, line.blockers,
      line.existing.map { |found| [ found.id, found.updated_at.iso8601(6) ] },
      order && [ order.attributes.compact, order.manufacture_date, order.expiration_date, line.fill.order_categories.map(&:id) ],
      line.bundle_with.is_a?(Line) ? line.bundle_with.key : line.bundle_with&.id ]
  end
end
