# frozen_string_literal: true

# One written order on a scanned sheet (staging row; not an order until confirmed).
class Oroshi::OrderSheetScanItem < ApplicationRecord
  OVERRIDE_KEYS = %w[shipping_method_id shipping_receptacle_id expiration_date sale_price_per_item].freeze

  belongs_to :scan, class_name: "Oroshi::OrderSheetScan", inverse_of: :items
  belongs_to :buyer, class_name: "Oroshi::Buyer", optional: true
  belongs_to :product_variation, class_name: "Oroshi::ProductVariation", optional: true
  belongs_to :order, class_name: "Oroshi::Order", optional: true

  attribute :order_overrides, default: -> { {} }

  # The limits also bound whatever the AI returns.
  validates :cell, format: { with: /\A[1-9]\d?:[1-9]\z/ }, allow_nil: true
  validates :buyer_label, :variant_label, :raw_handwriting, :review_note, length: { maximum: 200 }
  validates :quantity, numericality: { in: 0..99_999 }, allow_nil: true
  validates :pack_size, numericality: { only_integer: true, in: 1..999 }, allow_nil: true
  validates :confidence, numericality: { in: 0..1 }, allow_nil: true
  validate :known_overrides
  validate :usable_overrides

  # What the operator set for the order, without empty values.
  def overrides
    order_overrides.is_a?(Hash) ? order_overrides.stringify_keys.compact_blank : {}
  end

  # What keeps this row from becoming an order, whatever the rest of the sheet says.
  def problems
    [
      (:buyer_missing unless buyer_id),
      (:variation_missing unless product_variation_id),
      (:quantity_missing if quantity.nil?),
      (:quantity_invalid if quantity && !(quantity.positive? && quantity == quantity.to_i))
    ].compact
  end

  private

  def usable_overrides
    price = overrides["sale_price_per_item"]
    number = BigDecimal(price.to_s, exception: false) if price
    errors.add(:order_overrides, :price_invalid) if price && !(number&.finite? && number.between?(0, 99_999_999))

    Date.iso8601(overrides["expiration_date"].to_s) if overrides["expiration_date"]
  rescue Date::Error
    errors.add(:order_overrides, :expiration_invalid)
  end

  def known_overrides
    return if order_overrides.is_a?(Hash) && (order_overrides.keys.map(&:to_s) - OVERRIDE_KEYS).empty?

    errors.add(:order_overrides, :invalid)
  end
end
