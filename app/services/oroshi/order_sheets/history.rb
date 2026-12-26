# frozen_string_literal: true

# What was read on the latest confirmed sheets, next to what it turned out to be. Worked
# out from the unchangeable readings each time, so corrections need no table of their own
# and those of a deleted sheet no longer count. Rules already in use stay.
# ponytail: loads up to SHEETS sheets with their rows; keep corrections in a table if that gets slow.
class Oroshi::OrderSheets::History
  SHEETS = 60

  # read: the stored row of the reading; item: the confirmed row, nil when it was deleted.
  Row = Struct.new(:scan, :read, :item, :read_at) do
    # Rows left out of the orders prove nothing about how they should have been read.
    def settled? = item.present? && !item.skip && scan.excluded_sections.exclude?(item.section_key)

    # The order may have been put right after the sheet was confirmed.
    def buyer_id = (item.order || item).buyer_id
    def product_variation_id = (item.order || item).product_variation_id

    # Figures the operator changed: [as read, as confirmed].
    def changed_figures
      before, after = [ read, item.attributes ].map do |values|
        { "quantity" => values["quantity"]&.to_f, "pack_size" => values["pack_size"], "mark" => values["variant_label"].presence }
      end
      changed = after.keys.reject { |key| before[key] == after[key] }
      [ before.slice(*changed), after.slice(*changed) ]
    end

    def corrected?
      return item.nil? unless settled?

      read["buyer_id"] != buyer_id || read["product_variation_id"] != product_variation_id || changed_figures.last.any?
    end
  end

  # Newest sheet first.
  def rows
    @rows ||= Oroshi::OrderSheetScan.confirmed.order(confirmed_at: :desc, id: :desc).limit(SHEETS)
                                    .preload(:layout, :readings, items: :order).flat_map { |scan| rows_of(scan) }
  end

  # How much had to be corrected, by the week the sheets were confirmed in; newest first.
  def weekly
    rows.group_by { |row| row.scan.confirmed_at.to_date.beginning_of_week }.map do |week, list|
      { week: week, sheets: list.map(&:scan).uniq.size, rows: list.size, corrected: list.count(&:corrected?) }
    end
  end

  private

  # A repeated read replaced the rows, so only the last reading belongs to them.
  def rows_of(scan)
    reading = scan.readings.max_by(&:id) or return []
    items = scan.items.index_by(&:reading_uid)
    reading.rows.reject { |row| row["skip"] }.map { |row| Row.new(scan, row, items[row["uid"]], reading.created_at) }
  end
end
