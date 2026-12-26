# frozen_string_literal: true

# What earlier corrections add to the reading prompt: recent examples from cells that were
# misread. Learned rules stay out of it: Matcher applies them, and their text comes from sheets.
class Oroshi::OrderSheets::LearnedNotes
  MAX_CELLS = 10
  MAX_EXAMPLES = 3
  MAX_TEXT = 40

  # address => examples, newest first
  attr_reader :cells

  # sections: the symbol-keyed sections that will be read. Trouble here never stops a read.
  def self.for(sections)
    new(cells: cell_notes(sections))
  rescue StandardError => error
    Rails.logger.error("[order_sheets] reading without learned notes: #{error.class}")
    new
  end

  def initialize(cells: {}) = @cells = cells

  # What the reading was told, kept with the scan.
  def trace = { "cells" => cells.keys }

  class << self
    private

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
