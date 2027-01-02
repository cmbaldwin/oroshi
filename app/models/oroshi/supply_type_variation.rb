# frozen_string_literal: true

class Oroshi::SupplyTypeVariation < ApplicationRecord
  include Oroshi::Activatable
  include Oroshi::Positionable

  # Callbacks

  # Associations
  belongs_to :supply_type, class_name: "Oroshi::SupplyType"
  has_and_belongs_to_many :suppliers,
                          class_name: "Oroshi::Supplier",
                          join_table: "oroshi_suppliers_oroshi_supply_type_variations"
  has_and_belongs_to_many :product_variations,
                          class_name: "Oroshi::ProductVariation",
                          join_table: "oroshi_product_variation_supply_type_variations"
  has_many :supplies, class_name: "Oroshi::Supply"
  has_many :supply_date_supply_type_variations, class_name: "Oroshi::SupplyDate::SupplyTypeVariation"
  has_many :supply_dates, through: :supply_date_supply_type_variations
  has_many :supplies, through: :supply_dates, class_name: "Oroshi::Supply"

  # Validations
  validates :supply_type_id, presence: true
  validates :name, presence: true
  validates :default_container_count, presence: true

  normalizes :units, with: ->(units) { units.strip.presence }

  # Display order everywhere (entry grid, 受入チェック表, 仕切り): the
  # 供給種類 position, then the 変種 position set in the settings screen.
  def self.in_display_order(variations)
    variations.uniq.sort_by { |v| [v.supply_type&.position.to_i, v.position.to_i, v.id] }
  end

  def to_s
    "#{supply_type.name} (#{name})"
  end

  def to_var
    "variation_#{id}"
  end

  # Blank means the variation is counted like the rest of its supply type.
  def units
    super || supply_type&.units
  end
end
