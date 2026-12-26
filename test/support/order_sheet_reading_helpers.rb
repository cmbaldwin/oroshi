# frozen_string_literal: true

require "webmock/minitest"

# Batch 1 writes LayoutGrid; until it is on this branch, tests use this minimal reading of
# the contract (one column per header). Delete once the real class is merged.
unless Rails.root.join("../../app/services/oroshi/order_sheets/layout_grid.rb").exist?
  module Oroshi::OrderSheets
    class LayoutGrid
      def initialize(grid) = @grid = grid.deep_stringify_keys

      def sections
        columns = @grid["cells"].map { |address, cell| [ *address.split(":").map(&:to_i), address, cell ] }
                                .sort_by { |row, pair| [ pair, row ] }.group_by { |_, pair| pair }
        columns.values.flat_map do |cells|
          cells.slice_before { |*, cell| cell["type"] == "header" }.filter_map do |(*, header), *rows|
            next unless header["type"] == "header"

            header.slice("key", "label", "product_id", "product_variation_id", "quantity_unit", "skip")
                  .merge("rows" => rows.map { |*, address, cell| { "cell" => address }.merge(cell.slice("label", "buyer_id", "markers")) })
                  .deep_symbolize_keys
          end
        end
      end
    end
  end
end

module OrderSheetReadingHelpers
  KEY = "test-secret-key"
  MODEL_URL = %r{generativelanguage\.googleapis\.com/v1beta/models/}

  def use_gemini_key
    Oroshi.configure { |c| c.gemini_api_key = KEY }
  end

  def reply_body(items, finish: "STOP", **top)
    { candidates: [ { finishReason: finish, content: { parts: [ { text: { items: items, **top }.to_json } ] } } ],
      usageMetadata: { totalTokenCount: 12 } }.to_json
  end

  def stub_reading(items = [ written_row ], **top)
    stub_request(:post, MODEL_URL).to_return(status: 200, body: reply_body(items, **top))
  end

  def written_row(**attributes)
    { cell: "2:1", section_key: "s_test1", buyer_label: "卸先A", quantity: 3, raw_handwriting: "3",
      confidence: 0.97, needs_review: false }.merge(attributes)
  end
end
