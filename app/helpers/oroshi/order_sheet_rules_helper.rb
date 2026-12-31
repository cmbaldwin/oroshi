# frozen_string_literal: true

module Oroshi
  module OrderSheetRulesHelper
    # A rule's conditions as "label: value" text, with names in place of ids.
    def order_sheet_rule_conditions(metadata)
      metadata.to_h.stringify_keys.compact_blank.map do |key, value|
        shown = case key
        when "buyer_id" then order_sheet_buyer_names[value.to_i] || "##{value}"
        when "product_variation_id" then order_sheet_variation_names[value.to_i] || "##{value}"
        when "section_key" then order_sheet_sections[value] || value
        when "aliases" then Array(value).join("、")
        else value
        end
        "#{t("oroshi.order_sheets.rules.fields.#{key}")}: #{shown}"
      end.join(" / ")
    end

    # Links to the sheets behind a learned rule; deleted sheets are left out.
    def order_sheet_links(scan_ids)
      dates = Oroshi::OrderSheetScan.where(id: scan_ids).order(:id).pluck(:id, :shipping_date)
      safe_join(dates.map { |id, date|
        link_to(date ? l(date, format: :short) : "##{id}", oroshi.order_sheet_scan_path(id))
      }, t("oroshi.order_sheets.learning.comma"))
    end

    def order_sheet_sections
      @order_sheet_sections ||= Oroshi::OrderSheetRule.section_labels
    end

    def order_sheet_buyer_names
      @order_sheet_buyer_names ||= Oroshi::Buyer.all.to_h { |b| [ b.id, b.name ] }
    end

    def order_sheet_variation_names
      @order_sheet_variation_names ||= Oroshi::ProductVariation.includes(:product).to_h do |v|
        [ v.id, "#{v.product.name} #{v.name}" ]
      end
    end

    def order_sheet_variation_options(selected)
      groups = Oroshi::ProductVariation.includes(:product).order(:product_id, :id)
                                       .select { |v| v.active || v.id == selected }.group_by { |v| v.product.name }
      grouped_options_for_select(groups.transform_values { |list| list.map { |v| [ v.name, v.id ] } }, selected)
    end

    def order_sheet_buyer_options(selected)
      buyers = Oroshi::Buyer.order(:id).select { |b| b.active || b.id == selected }
      options_for_select(buyers.map { |b| [ b.name, b.id ] }, selected)
    end
  end
end
