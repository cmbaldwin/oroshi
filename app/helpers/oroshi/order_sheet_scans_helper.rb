# frozen_string_literal: true

module Oroshi
  # Scan list, review page and row dialog.
  module OrderSheetScansHelper
    # State of a written row => icon. Text always goes with the color.
    ORDER_SHEET_ROW_ICONS = {
      blocker: "exclamation-octagon-fill", check: "question-circle-fill", ok: "check-lg", skip: "slash-circle"
    }.freeze

    # Whether the signed-in user may still change this scan's rows, date and sections.
    def order_sheet_editable?(scan)
      oroshi_can_write? && !scan.archived? && (scan.ready_for_review? || scan.failed?)
    end

    def order_sheet_row_state(row)
      return :skip if row.skip || row.section_key.in?(row.scan.excluded_sections)
      return :blocker if row.problems.any?

      row.needs_review ? :check : :ok
    end

    def order_sheet_row_state_tag(state)
      tag.span(class: "sheet-state is-#{state}") do
        icon(ORDER_SHEET_ROW_ICONS.fetch(state)) + tag.span(t("oroshi.order_sheets.review.states.#{state}"), class: "visually-hidden")
      end
    end

    # What learning did to a row when it was read: the learned rules that matched it, and
    # whether its cell was flagged because of earlier corrections.
    def order_sheet_learned(row)
      read = order_sheet_read_rows(row.scan)[row.reading_uid] or return []
      notes = read["rule_ids"].to_a.filter_map { |id| order_sheet_learned_titles[id] }
                              .map { |rule| t("oroshi.order_sheets.learning.by_rule", rule: rule) }
      notes << t("oroshi.order_sheets.learning.misread_before") if read["misread_before"]
      notes
    end

    def order_sheet_read_rows(scan)
      (@order_sheet_read_rows ||= {})[scan.id] ||= scan.readings.order(:id).last&.rows.to_a.index_by { |read| read["uid"] }
    end

    def order_sheet_learned_titles
      @order_sheet_learned_titles ||= Oroshi::OrderSheetRule.where(origin: "learned").pluck(:id, :title).to_h
    end

    # 3 for 3.0, 1.5 for 1.5.
    def order_sheet_number(number)
      number && (number == number.to_i ? number.to_i : number.to_f)
    end

    def order_sheet_error(code)
      t("oroshi.order_sheets.errors.#{code.presence || :unexpected}", default: :"oroshi.order_sheets.errors.unexpected")
    end

    def order_sheet_unit(section)
      t("oroshi.order_sheets.review.units.#{section&.dig('quantity_unit') == 'item' ? 'item' : 'receptacle'}")
    end

    # Active variations by product, plus the row's own when it is no longer active.
    def order_sheet_row_variation_options(variations, row)
      list = [ *variations, row.product_variation ].compact.uniq.group_by(&:product)
      groups = list.map do |product, members|
        [ product.name, members.map { |v| [ v.default_per_box ? "#{v.handle}（#{v.default_per_box}）" : v.handle, v.id ] } ]
      end
      grouped_options_for_select(groups, row.product_variation_id)
    end
  end
end
