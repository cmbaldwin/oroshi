# frozen_string_literal: true

# Turns what was written into a buyer and a product variation, using operator rules, the
# layout and past orders. No AI. Anything guessed or unusual is flagged for a person.
class Oroshi::OrderSheets::Matcher
  MIN_CONFIDENCE = 0.85
  HISTORY_DAYS = 90
  HISTORY_SHARE = 0.8
  UNUSUAL_FACTOR = 3

  def initialize(sections:, today: Time.zone.today,
                 rules: Oroshi::OrderSheetRule.in_effect.where(category: %w[buyer_alias product_mapping]).to_a)
    @sections = sections.index_by { |section| section[:key] }
    @cells = sections.flat_map { |section| section[:rows].map { |row| [ row[:cell], [ section, row ] ] } }.to_h
    @alias_rules, @mapping_rules = rules.partition { |rule| rule.category == "buyer_alias" }
    @today = today
  end

  # row: :cell, :section_key, :buyer_label, :variant_label, :pack_size, :quantity, :confidence, :needs_review
  # Returns those keys that matching decides, and the ids of the rules that decided.
  def match(row)
    @used = []
    section, cell = @cells[row[:cell]]
    section ||= @sections[row[:section_key]]
    buyer, buyer_flag = match_buyer(row, section, cell)
    variation, variation_flag = match_variation(row, section, cell, buyer)

    flag = row[:needs_review] || buyer_flag || variation_flag || cell.nil? || buyer.nil? || variation.nil? ||
           row[:quantity].nil? || row[:confidence].to_f < MIN_CONFIDENCE ||
           unusual_quantity?(row[:quantity], buyer, variation, section)

    { cell: cell && row[:cell], section_key: section && section[:key], buyer_id: buyer&.id,
      product_variation_id: variation&.id, needs_review: !!flag,
      rule_ids: @used }
  end

  def self.normalize(text)
    text.to_s.unicode_normalize(:nfkc).downcase.gsub(/[\s()\[\]{}「」『』【】〔〕<>〈〉《》]/, "")
  end

  private

  def normalize(text) = self.class.normalize(text)

  def use(rule, target)
    @used << rule.id if target
    target
  end

  def buyers = @buyers ||= Oroshi::Buyer.active.order(:id).index_by(&:id)

  def variations = @variations ||= Oroshi::ProductVariation.active.order(:id).index_by(&:id)

  # Returns [buyer, flag].
  def match_buyer(row, section, cell)
    label = normalize(row[:buyer_label])
    aliased = buyer_from_rules(label, section)
    return [ aliased, false ] if aliased

    printed = cell && buyers[cell[:buyer_id]]
    return [ printed, false ] if printed && (label.empty? || label == normalize(cell[:label]))

    written = buyer_named(label)
    return [ written, !printed.nil? && written != printed ] if written

    [ printed, !printed.nil? ]
  end

  def buyer_from_rules(label, section)
    return if label.empty?

    @alias_rules.each do |rule|
      data = rule.metadata.stringify_keys
      next if data["section_key"].present? && data["section_key"] != section&.dig(:key)
      next unless Array(data["aliases"]).any? { |name| normalize(name) == label }

      buyer = use(rule, buyers[data["buyer_id"].to_i])
      return buyer if buyer
    end
    nil
  end

  # Exact handle or name, else the only buyer whose handle or name starts with it.
  def buyer_named(label)
    return if label.empty?

    names = buyers.values.map { |buyer| [ buyer, [ normalize(buyer.handle), normalize(buyer.name) ] ] }
    found = names.select { |_, keys| keys.include?(label) }
    found = names.select { |_, keys| keys.any? { |key| key.start_with?(label) } } if found.empty? && label.length > 1
    found.first.first if found.one?
  end

  # Returns [variation, flag].
  def match_variation(row, section, cell, buyer)
    marks = [ row[:variant_label], *cell&.dig(:markers) ].map { |mark| normalize(mark) }.compact_blank
    pack = row[:pack_size]
    mapped = variation_from_rules(marks, pack, section, buyer)
    return [ mapped, false ] if mapped

    fixed = section && variations[section[:product_variation_id]]
    return [ fixed, false ] if fixed && marks.empty? && pack.nil?

    product_id = section && (section[:product_id] || fixed&.product_id)
    candidates = product_id ? variations.values.select { |v| v.product_id == product_id } : []
    found = only_marked(candidates, marks) || only_packed(candidates, pack)
    return [ found, false ] if found
    return [ fixed, true ] if fixed

    [ usual_variation(buyer, candidates), true ]
  end

  # Every condition a rule states must hold; the first by priority wins.
  def variation_from_rules(marks, pack, section, buyer)
    @mapping_rules.each do |rule|
      data = rule.metadata.stringify_keys.compact_blank
      next if data["section_key"] && data["section_key"] != section&.dig(:key)
      next if data["buyer_id"] && data["buyer_id"].to_i != buyer&.id
      next if data["variant"] && marks.exclude?(normalize(data["variant"]))
      next if data["pack_size"] && data["pack_size"].to_i != pack

      variation = use(rule, variations[data["product_variation_id"].to_i])
      return variation if variation
    end
    nil
  end

  def only_marked(candidates, marks)
    marks.each do |mark|
      found = candidates.select { |v| [ v.handle, v.name ].any? { |name| normalize(name) == mark } }
      # "500g" must not match "1500g".
      found = candidates.select { |v| [ v.handle, v.name ].any? { |name| normalize(name).match?(/(?<!\d)#{Regexp.escape(mark)}/) } } if found.empty?
      return found.first if found.one?
    end
    nil
  end

  def only_packed(candidates, pack)
    found = candidates.select { |v| pack && v.default_per_box == pack }
    found.first if found.one?
  end

  def usual_variation(buyer, candidates)
    return unless buyer

    counts = candidates.to_h { |v| [ v, history.dig([ buyer.id, v.id ], :count).to_i ] }
    variation, count = counts.max_by(&:last)
    variation if count.to_i.positive? && count > counts.values.sum * HISTORY_SHARE
  end

  def unusual_quantity?(quantity, buyer, variation, section)
    return false unless buyer && variation

    past = history[[ buyer.id, variation.id ]]
    most = past && past[section&.dig(:quantity_unit) == "item" ? :items : :receptacles]
    most.to_i.positive? && quantity > most * UNUSUAL_FACTOR
  end

  # [buyer_id, variation_id] => order count and largest quantities, in one query.
  def history
    @history ||= Oroshi::Order.non_template.where(shipping_date: (@today - HISTORY_DAYS)..)
                              .group(:buyer_id, :product_variation_id)
                              .pluck(:buyer_id, :product_variation_id, Arel.sql("COUNT(*)"),
                                     Arel.sql("MAX(item_quantity)"), Arel.sql("MAX(receptacle_quantity)"))
                              .to_h { |b, v, count, items, boxes| [ [ b, v ], { count: count, items: items, receptacles: boxes } ] }
  end
end
