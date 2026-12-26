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

  private

  def known_overrides
    return if order_overrides.is_a?(Hash) && (order_overrides.keys.map(&:to_s) - OVERRIDE_KEYS).empty?

    errors.add(:order_overrides, :invalid)
  end
end
