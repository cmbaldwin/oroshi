# frozen_string_literal: true

# What the AI returned for a scan, with the first match. Written once, never changed;
# deleted only together with its scan.
class Oroshi::OrderSheetReading < ApplicationRecord
  belongs_to :scan, class_name: "Oroshi::OrderSheetScan", inverse_of: :readings

  attribute :rows, default: -> { [] }

  def readonly? = persisted?
end
