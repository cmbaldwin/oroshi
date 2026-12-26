# frozen_string_literal: true

# A first layout drawn from the shop's own data: one section per product variation
# ordered in the last 90 days or kept as an order template (all active ones when
# there are none), each listing the buyers who take it.
class Oroshi::OrderSheets::DefaultLayout
  SECTION_ROWS = 12
  ROWS = 24
  MAX_PAIRS = Oroshi::OrderSheets::LayoutGrid::PAIRS.max
  MAX_SECTIONS = MAX_PAIRS * (ROWS / SECTION_ROWS)
  RECENT = 90.days

  Result = Struct.new(:grid, :left_out)

  # nil when there is no active product variation to put on a sheet.
  def self.call = new.call

  def call
    variations = chosen_variations
    return if variations.empty?

    sections = variations.first(MAX_SECTIONS)
    pairs = sections.size.fdiv(ROWS / SECTION_ROWS).ceil.clamp(2, MAX_PAIRS)
    cells = {}
    sections.each_with_index do |variation, index|
      pair, block = index.divmod(ROWS / SECTION_ROWS)
      add_section(cells, variation, block * SECTION_ROWS + 1, pair + 1)
    end

    grid = { "rows" => ROWS, "pairs" => pairs, "paper" => "a4", "orientation" => "landscape", "cells" => cells }
    Result.new(Oroshi::OrderSheets::LayoutGrid.new(grid).to_h, variations.size - sections.size)
  end

  private

  def add_section(cells, variation, top, pair)
    cells["#{top}:#{pair}"] = {
      "type" => "header", "key" => Oroshi::OrderSheets::LayoutGrid.new_key,
      "label" => variation.handle.truncate(Oroshi::OrderSheets::LayoutGrid::MAX_LABEL),
      "rows_until" => top + SECTION_ROWS - 1,
      "product_id" => variation.product_id, "product_variation_id" => variation.id
    }
    buyers = buyers_for(variation)
    (1...SECTION_ROWS).each do |offset|
      buyer = buyers[offset - 1]
      cells["#{top + offset}:#{pair}"] =
        if buyer
          { "type" => "buyer", "label" => buyer.handle.truncate(Oroshi::OrderSheets::LayoutGrid::MAX_LABEL),
            "buyer_id" => buyer.id }
        else
          { "type" => "blank" }
        end
    end
  end

  # [variation_id, buyer_id] => recent orders (templates count 0).
  def usage
    @usage ||= begin
      counts = Oroshi::Order.non_template.where(shipping_date: RECENT.ago.to_date..)
                            .group(:product_variation_id, :buyer_id).count
      templates = Oroshi::Order.where(id: Oroshi::OrderTemplate.unscoped.select(:order_id))
                               .pluck(:product_variation_id, :buyer_id)
      templates.to_h { |pair| [ pair, 0 ] }.merge(counts)
    end
  end

  def chosen_variations
    active = Oroshi::ProductVariation.active.joins(:product).merge(Oroshi::Product.active).order(:id).to_a
    totals = usage.each_with_object(Hash.new(0)) { |((variation_id, _), n), sum| sum[variation_id] += n }
    used = active.select { |v| totals.key?(v.id) }
    (used.presence || active).sort_by { |v| [ -totals.fetch(v.id, 0), v.id ] }
  end

  # Those who ordered this variation, most often first, then everyone else.
  def buyers_for(variation)
    @buyers ||= Oroshi::Buyer.active.order(:handle, :id).to_a
    @buyers.sort_by.with_index { |b, i| [ -usage.fetch([ variation.id, b.id ], -1), i ] }
  end
end
