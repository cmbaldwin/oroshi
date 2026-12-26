# frozen_string_literal: true

# What earlier corrections add to the reading prompt: the learned rules in effect, and
# recent examples from cells that were misread. Hints only, with names instead of ids.
class Oroshi::OrderSheets::LearnedNotes
  MAX_CELLS = 10
  MAX_EXAMPLES = 3
  MAX_RULES = 50
  MAX_TEXT = 40

  # rules: rule id => note; cells: address => examples, newest first
  attr_reader :rules, :cells

  # sections: the symbol-keyed sections that will be read. Trouble here never stops a read.
  def self.for(sections)
    new(rules: rule_notes(sections), cells: cell_notes(sections))
  rescue StandardError => error
    Rails.logger.error("[order_sheets] reading without learned notes: #{error.class}")
    new
  end

  def initialize(rules: {}, cells: {})
    @rules = rules
    @cells = cells
  end

  # What the reading was told, kept with the scan.
  def trace = { "rule_ids" => rules.keys, "cells" => cells.keys }

  class << self
    private

    def rule_notes(sections)
      buyers = Oroshi::Buyer.active.pluck(:id, :handle).to_h
      variations = Oroshi::ProductVariation.active.pluck(:id, :handle).to_h
      keys = [ nil, *sections.pluck(:key) ]
      rules = Oroshi::OrderSheetRule.in_effect.where(origin: "learned").where.not(category: "extraction").to_a
      rules = rules.select { |rule| keys.include?(rule.metadata["section_key"].presence) && !rule.inactive_target?(buyers, variations) }
      rules.last(MAX_RULES).to_h { |rule| [ rule.id, rule_note(rule.metadata, buyers, variations) ] }
    end

    def rule_note(data, buyers, variations)
      buyer = buyers[data["buyer_id"]]
      return { section_key: data["section_key"], written: data["aliases"], means: buyer }.compact if data["aliases"]

      { section_key: data["section_key"], buyer: buyer, mark: data["variant"], pack_size: data["pack_size"],
        means: variations[data["product_variation_id"]] }.compact
    end

    def cell_notes(sections)
      places = sections.flat_map { |s| s[:rows].map { |row| [ [ s[:key], row[:buyer_id] ], row[:cell] ] } }
                       .group_by(&:first).transform_values { |list| list.map(&:last) }
      notes = {}
      Oroshi::OrderSheets::History.new.rows.select(&:settled?).each do |row|
        before, after = row.changed_figures
        next if after.empty?

        # The same buyer may have several cells in a section; the layout may have changed since.
        cells = places[[ row.read["section_key"], row.buyer_id ]].to_a
        cells &= [ row.read["cell"] ] if cells.include?(row.read["cell"])
        cells.each { |cell| add_example(notes, cell, row, before, after) }
      end
      notes
    end

    def add_example(notes, cell, row, before, after)
      return if notes.size >= MAX_CELLS && !notes.key?(cell)

      examples = notes[cell] ||= []
      return if examples.size >= MAX_EXAMPLES

      texts = ->(figures) { figures.transform_values { |value| value.is_a?(String) ? value.first(MAX_TEXT) : value } }
      examples << { handwriting: row.read["raw_handwriting"].to_s.first(MAX_TEXT), read: texts[before], correct: texts[after] }
    end
  end
end
