# frozen_string_literal: true

# Turns corrected buyers and variations into rules. One corrected sheet makes a proposal
# for a person, unless the host switched proposals off; the same correction on a second
# sheet switches the rule on. Either way the rule must first repair a row of the latest
# confirmed sheets and break none. A learned rule whose results keep being corrected is
# switched off. Only rules change here, never a scan or an order.
class Oroshi::OrderSheets::RuleLearner
  SHEETS_NEEDED = 2
  STRIKES = 2
  MAX_PROPOSALS = 3 # new ones per run
  PRIORITY = 200 # after the rules people write
  MAX_TEXT = 40
  TARGETS = { "buyer_alias" => "buyer_id", "product_mapping" => "product_variation_id" }.freeze
  Rule = Oroshi::OrderSheetRule
  Matcher = Oroshi::OrderSheets::Matcher

  def self.call = new.call

  def initialize
    @rows = Oroshi::OrderSheets::History.new.rows.select(&:settled?)
  end

  def call
    switch_off_failing_rules
    # Rules that a person deleted or switched off are not learned again.
    known = Rule.where.not(learned_key: nil).pluck(:learned_key).to_set
    proposals = Rule.proposals.index_by(&:learned_key)
    room = MAX_PROPOSALS

    lessons.each do |(condition, target_id), rows|
      key = condition.merge("target" => target_id).to_json
      rule = proposals.delete(key)
      next if rule.nil? && known.include?(key)

      rule ||= build(key, condition, target_id, rows.first.read)
      sheets = scan_ids(rows)
      active = sheets.size >= SHEETS_NEEDED
      next if rule.new_record? && !active && (room.zero? || !Oroshi.configuration.order_sheet_rule_proposals)
      if rule.valid? && safe?(rule)
        room -= 1 if rule.new_record? && !active
        save(rule, active, sheets)
      elsif rule.persisted?
        rule.destroy!
      end
    end
    proposals.each_value(&:destroy!) # no recent sheet supports these any more
  end

  private

  def scan_ids(rows) = rows.map { |row| row.scan.id }.uniq

  def switch_off_failing_rules
    Rule.in_effect.where(origin: "learned", category: TARGETS.keys).each do |rule|
      since = Time.zone.parse(rule.evidence["enabled_at"].to_s) || rule.created_at
      column = TARGETS.fetch(rule.category)
      wrong = @rows.select do |row|
        row.read["rule_ids"].to_a.include?(rule.id) && row.read_at >= since && row.read[column] != row.public_send(column)
      end
      next if wrong.size < STRIKES

      rule.active = false
      rule.evidence = rule.evidence.merge("switched_off_by" => scan_ids(wrong))
      rule.save!(validate: false) # its target may be gone
    end
  end

  # { [condition, target id] => rows it would have read right }, newest first.
  def lessons
    taught = @rows.group_by { |row| lesson(row) }.except(nil)
    # The same writing corrected to two different things: no rule can be right.
    targets = taught.keys.map(&:first).tally
    taught.select { |(condition, _), _| targets[condition] == 1 }
  end

  def lesson(row)
    read = row.read
    return unless read["section_key"]

    condition = { "section_key" => read["section_key"] }
    if read["buyer_id"] != row.buyer_id
      name = Matcher.normalize(read["buyer_label"])
      # A buyer's own name never becomes a name for another buyer.
      return if name.empty? || name.length > MAX_TEXT || buyer_names.include?(name)

      [ condition.merge("alias" => name), row.buyer_id ]
    elsif read["product_variation_id"] != row.product_variation_id
      mark = Matcher.normalize(read["variant_label"]).presence
      # Without a mark or pack size the rule would also catch the buyer's marked rows.
      return if (mark.nil? && read["pack_size"].nil?) || mark.to_s.length > MAX_TEXT

      [ condition.merge("buyer_id" => row.buyer_id, "variant" => mark, "pack_size" => read["pack_size"]).compact,
        row.product_variation_id ]
    end
  end

  def buyer_names
    @buyer_names ||= Oroshi::Buyer.active.pluck(:handle, :name).flatten.to_set { |name| Matcher.normalize(name) }
  end

  # The title is made of data only, so that it reads the same in every language.
  def build(key, condition, target_id, read)
    if condition["alias"]
      category = "buyer_alias"
      metadata = { "section_key" => condition["section_key"], "aliases" => [ read["buyer_label"].strip ], "buyer_id" => target_id }
      title = "#{read["buyer_label"].strip} → #{Oroshi::Buyer.find_by(id: target_id)&.handle}"
    else
      category = "product_mapping"
      metadata = condition.merge("product_variation_id" => target_id)
      marks = [ condition["variant"], ("×#{condition["pack_size"]}" if condition["pack_size"]) ].compact.join(" ")
      title = "#{Oroshi::Buyer.find_by(id: condition["buyer_id"])&.handle} #{marks} → " \
              "#{Oroshi::ProductVariation.find_by(id: target_id)&.handle}"
    end
    Rule.new(category: category, metadata: metadata, title: title.truncate(80), origin: "learned", learned_key: key,
             priority: PRIORITY, active: false)
  end

  def save(rule, active, sheets)
    rule.active = active
    rule.evidence = rule.evidence.merge("proposed" => !active, "scan_ids" => sheets)
    rule.save
  rescue ActiveRecord::RecordNotUnique
    nil # learned by a job running at the same time
  end

  # Matches the confirmed rows again with and without the rule; no AI call.
  def safe?(rule)
    others = Rule.in_effect.where(category: TARGETS.keys).to_a
    repaired = 0
    @rows.group_by { |row| row.scan.layout }.each do |layout, rows|
      next unless layout

      without, with = [ others, [ *others, rule ].sort_by { |r| [ r.priority, r.id || Float::INFINITY ] } ].map { |rules| matcher(layout, rules) }
      rows.each do |row|
        before, after = [ without, with ].map { |matcher| hits(matcher, row) }
        return false if (before - after).any?

        repaired += 1 if (after - before).any?
      end
    end
    repaired.positive?
  end

  def matcher(layout, rules)
    sections = Oroshi::OrderSheets::LayoutGrid.new(layout.grid).sections.map(&:deep_symbolize_keys)
    Matcher.new(sections: sections, rules: rules)
  end

  # Which of buyer and variation come out as confirmed.
  def hits(matcher, row)
    found = matcher.match(row.read.symbolize_keys)
    TARGETS.values.select { |column| found[column.to_sym] == row.public_send(column) }
  end
end
