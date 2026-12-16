# frozen_string_literal: true

class Oroshi::ProductInventory < ApplicationRecord
  # Associations
  belongs_to :product_variation, class_name: "Oroshi::ProductVariation"
  has_many :orders, class_name: "Oroshi::Order"
  has_many :production_requests, class_name: "Oroshi::ProductionRequest"

  # Validations
  validates :quantity, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates_uniqueness_of :manufacture_date, scope: %i[product_variation_id expiration_date],
                                             message: ->(object, data) { I18n.t("activerecord.errors.models.oroshi/product_inventory.uniqueness_error") }
  validates :manufacture_date, :expiration_date, presence: true
  validate :expiration_date_after_manufacture_date
  validate :immutable_fields, on: :update

  # Scopes
  scope :by_manufacture_date, ->(query_dates) { where(manufacture_date: query_dates) }

  def to_s
    [ manufacture_date&.strftime("%m月%d日"), (to_short_s if expiration_date) ].compact.join(" ")
  end

  def to_short_s
    return "" unless manufacture_date && expiration_date

    "+#{(expiration_date - manufacture_date).to_i}日"
  end

  def freight_quantity
    # item quantity / items_per_box / freight_bundle_quantity
    quantity /
      product_variation.find_per_box_quantity /
      product_variation.default_shipping_receptacle.default_freight_bundle_quantity
  end

  # Requests production for whatever the unshipped orders need beyond the stock on hand and
  # the still-unfulfilled part of open requests. Fulfilled quantities are already in stock.
  def convert_outstanding_orders_to_requests
    request_amount = missing_quantity
    return unless request_amount.positive?

    production_requests.create!(product_inventory: self, request_quantity: request_amount)
  end

  def missing_quantity
    order_item_sum = orders.reject(&:shipped?).sum { |order| order.item_quantity.to_i }
    open_request_sum = production_requests.reject(&:completed?).sum do |production_request|
      [ production_request.request_quantity.to_i - production_request.fulfilled_quantity.to_i, 0 ].max
    end

    [ order_item_sum - quantity.to_i - open_request_sum, 0 ].max
  end

  private

  def expiration_date_after_manufacture_date
    return if manufacture_date.blank? || expiration_date.blank?

    return unless expiration_date <= manufacture_date

    errors.add(:expiration_date, :must_be_after_manufacture)
  end

  def immutable_fields
    return unless manufacture_date_changed? || expiration_date_changed? || product_variation_id_changed?

    errors.add(:base, :immutable_fields)
  end
end
