# frozen_string_literal: true

# Reads one sheet: asks the model, bounds and matches what comes back, and (for a scan)
# saves the rows together with an unchangeable Reading.
class Oroshi::OrderSheets::Extract
  MAX_ROWS = 500
  Client = Oroshi::OrderSheets::GeminiClient

  Result = Struct.new(:layout, :json, :rows, :model, :usage, :elapsed_ms, :stamp, :unknown_stamp, :learned)

  def self.call(scan, token, client: Client.new) = new(client: client).call(scan, token)

  def initialize(client: Client.new)
    @client = client
  end

  def call(scan, token)
    layout = scan.layout || Oroshi::OrderSheetLayout.current
    raise Client::Error.new(:no_layout) unless layout

    result = read(scan.file.download, scan.file.content_type, layout: layout,
                  excluded: scan.excluded_sections, pinned: scan.layout_pinned)
    raise Client::Error.new(:no_items, model: result.model) if result.rows.empty?

    save(scan, token, result)
  rescue ActiveStorage::FileNotFoundError
    raise Client::Error.new(:file_missing), cause: nil
  end

  # Saves nothing. When the printed stamp names another layout (and none was chosen by
  # hand), reads once more with that one.
  def read(data, mime_type, layout:, excluded: [], pinned: false)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    response, sections, ignored, learned = ask(data, mime_type, layout, excluded)

    stamp = text(response.json["sheet_stamp"])
    version = stamp.to_s.unicode_normalize(:nfkc)[/v[1-9]\d*/i]&.downcase
    stamped = version && Oroshi::OrderSheetLayout.find_by(version: version)
    if stamped && stamped != layout && !pinned
      layout = stamped
      response, sections, ignored, learned = ask(data, mime_type, layout, excluded)
    end

    elapsed = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round
    Result.new(layout, response.json, rows(response.json, sections, ignored, learned.cells), response.model,
               response.usage, elapsed, stamp, version.present? && stamped.nil?, learned.trace)
  end

  private

  def ask(data, mime_type, layout, excluded)
    sections = Oroshi::OrderSheets::LayoutGrid.new(layout.grid).sections.map { |s| s.to_h.deep_symbolize_keys }
    ignored = sections.select { |s| s[:skip] }.pluck(:key) | excluded
    learned = Oroshi::OrderSheets::LearnedNotes.for(sections.reject { |section| ignored.include?(section[:key]) })
    prompt = Oroshi::OrderSheets::Prompt.build(
      sections: sections, excluded: ignored, learned: learned,
      rules: Oroshi::OrderSheetRule.in_effect.where(category: "extraction").to_a
    )
    response = @client.call(prompt: prompt, data: data, mime_type: mime_type,
                            schema: Oroshi::OrderSheets::Prompt::SCHEMA)
    [ response, sections, ignored, learned ]
  end

  # The model's output is untrusted: bounded here, and ids come only from the matcher.
  def rows(json, sections, ignored, misread_cells)
    matcher = Oroshi::OrderSheets::Matcher.new(sections: sections)
    items = json["items"].is_a?(Array) ? json["items"].grep(Hash).first(MAX_ROWS) : []

    items.map.with_index(1) do |item, number|
      row = {
        uid: "r#{number}",
        cell: text(item["cell"]), section_key: text(item["section_key"]),
        buyer_label: text(item["buyer_label"]), variant_label: text(item["variant_label"]),
        raw_handwriting: text(item["raw_handwriting"]), review_note: text(item["review_note"]),
        quantity: number(item["quantity"], 0..99_999)&.round(2),
        pack_size: number(item["pack_size"], 1..999)&.then { |n| n.to_i if n == n.to_i },
        confidence: number(item["confidence"], 0..1)&.round(3),
        bundled: item["bundled"] == true, needs_review: item["needs_review"] == true
      }
      row.merge!(matcher.match(row))
      again = misread_cells.key?(row[:cell])
      row.merge(skip: ignored.include?(row[:section_key]), needs_review: row[:needs_review] || again, misread_before: again)
    end
  end

  def text(value)
    value.to_s.scrub.delete("\u0000").strip.first(200).presence if value.is_a?(String) || value.is_a?(Numeric)
  end

  def number(value, range)
    number = Float(value.to_s, exception: false)
    number if number && range.cover?(number)
  end

  # Returns false when the scan was re-read or changed state in the meantime.
  def save(scan, token, result)
    Oroshi::OrderSheetScan.transaction do
      # Claims the scan before anything is replaced (row locks do nothing on SQLite).
      current = Oroshi::OrderSheetScan.where(id: scan.id, extraction_token: token, status: "processing")
      next false unless current.update_all(status: "ready_for_review", updated_at: Time.current) == 1

      scan.reload
      scan.items.destroy_all
      result.rows.each.with_index(1) do |row, position|
        scan.items.create!(row.except(:uid, :rule_ids, :misread_before).merge(reading_uid: row[:uid], position: position))
      end
      scan.readings.create!(model: result.model, rows: result.rows.map(&:stringify_keys))
      scan.update!(
        layout: result.layout, raw_extraction: result.json, error_code: nil, **date_for(scan, result.json),
        meta: { "model" => result.model, "elapsed_ms" => result.elapsed_ms, "usage" => result.usage,
                "stamp" => result.stamp, "stamp_unknown" => result.unknown_stamp, "learned" => result.learned }
      )
      true
    end
  end

  # A date typed by a person wins, then the one on the sheet, then one in the file name.
  def date_for(scan, json)
    return {} if scan.date_source == "manual"

    written = parse_date(json["date_iso"].to_s)
    return { shipping_date: written, date_source: "sheet" } if written

    named = parse_date(scan.file.filename.to_s[/(?<!\d)20\d\d(-?)\d\d\1\d\d(?!\d)/].to_s)
    { shipping_date: named, date_source: ("filename" if named) }
  end

  # Only dates within a year of today: a misread year must not pass quietly.
  def parse_date(value)
    return unless value.match?(/\A20\d\d(-?)\d\d\1\d\d\z/)

    date = Date.iso8601(value)
    date if (date - Time.zone.today).abs <= 366
  rescue Date::Error
    nil
  end
end
