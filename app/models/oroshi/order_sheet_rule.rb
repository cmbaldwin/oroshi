# frozen_string_literal: true

# How this company writes its sheets, in three kinds:
#   extraction       instruction added to the reading prompt
#   buyer_alias      written names that mean one buyer
#   product_mapping  a mark, pack size, section or buyer that means one product variation
class Oroshi::OrderSheetRule < ApplicationRecord
  include Oroshi::Activatable

  # Category => metadata keys it may hold.
  METADATA_KEYS = {
    "extraction" => [],
    "buyer_alias" => %w[section_key aliases buyer_id],
    "product_mapping" => %w[section_key buyer_id variant pack_size product_variation_id]
  }.freeze
  MAPPING_CONDITIONS = %w[section_key buyer_id variant pack_size].freeze

  belongs_to :created_by, class_name: "::User", optional: true

  attribute :instruction, default: ""
  attribute :metadata, default: -> { {} }
  attribute :evidence, default: -> { [] }

  validates :category, inclusion: { in: METADATA_KEYS.keys }
  validates :title, presence: true, length: { maximum: 80 }
  validates :instruction, length: { maximum: 2000 }
  validates :instruction, presence: true, if: -> { category == "extraction" }
  validates :origin, inclusion: { in: %w[manual learned] }
  validates :priority, numericality: { only_integer: true, in: 0..999 }
  validates :learned_key, uniqueness: true, allow_nil: true
  validate :metadata_fits_category, if: -> { METADATA_KEYS.key?(category) }

  # Deleting a learned rule only hides it, so it is not learned again.
  scope :visible, -> { where(hidden_at: nil) }
  scope :in_effect, -> { active.visible.order(:priority, :id) }

  # Section key => printed label, from the active layout.
  def self.section_labels
    cells = Oroshi::OrderSheetLayout.current&.grid&.dig("cells") || {}
    cells.values.select { |cell| cell["type"] == "header" }.to_h { |cell| [ cell["key"], cell["label"] ] }
  end

  # True when the buyer or variation the rule points at is gone or switched off; the
  # matcher then ignores the rule.
  def inactive_target?(buyer_ids, variation_ids)
    data = metadata.stringify_keys
    (data["buyer_id"].present? && !buyer_ids.include?(data["buyer_id"].to_i)) ||
      (data["product_variation_id"].present? && !variation_ids.include?(data["product_variation_id"].to_i))
  end

  # ApplicationRecord mixes in ApplicationHelper, whose #title(page_title) hides the column.
  def title = self[:title]

  private

  def metadata_fits_category
    data = metadata.is_a?(Hash) ? metadata.stringify_keys.compact_blank : nil
    return errors.add(:metadata, :invalid) if data.nil? || (data.keys - METADATA_KEYS[category]).any?

    case category
    when "buyer_alias"
      aliases = data["aliases"]
      errors.add(:metadata, :aliases_missing) unless aliases.is_a?(Array) && aliases.all?(String) && aliases.any?(&:present?)
      errors.add(:metadata, :buyer_missing) unless Oroshi::Buyer.exists?(id: data["buyer_id"])
    when "product_mapping"
      errors.add(:metadata, :condition_missing) if data.slice(*MAPPING_CONDITIONS).empty?
      unless Oroshi::ProductVariation.exists?(id: data["product_variation_id"])
        errors.add(:metadata, :product_variation_missing)
      end
    end
  end
end
