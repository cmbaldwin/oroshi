# frozen_string_literal: true

module Oroshi
  module Documents
    # 注文票: the printable grid of one layout. The stamp (OROSHI-SHEET:v3) tells the
    # reader which layout a scanned sheet came from.
    class OrderSheet < Base
      def initialize(layout, paper: nil)
        @layout = layout
        @grid = Oroshi::OrderSheets::LayoutGrid.new(layout.grid)
        super(paper: paper || @grid.paper)
      end

      def orientation
        Oroshi::TypstRenderer.normalize_orientation(@grid.orientation, default: defaults[:orientation])
      end

      private

      def template
        "order_sheet"
      end

      def build_data
        { title: [ doc_t(:title), @layout.name ].compact_blank.join("  "),
          stamp: "OROSHI-SHEET:#{@layout.version}", draft: !@layout.locked?,
          rows: @grid.rows, pairs: @grid.pairs, row_height: @grid.row_height_mm,
          cells: @grid.entries.filter_map { |row, pair, cell| cell_data(row, pair, cell) } }
      end

      def cell_data(row, pair, cell)
        return if row > @grid.rows || pair > @grid.pairs

        { row: row, pair: pair, type: cell["type"], label: cell["label"].to_s,
          markers: Array(cell["markers"]).join(" "), span: cell.fetch("span", 1).clamp(1, @grid.pairs - pair + 1) }
      end
    end
  end
end
