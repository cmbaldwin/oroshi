# frozen_string_literal: true

module Oroshi
  module Guide
    # Case-insensitive substring search (NFKC-normalized, so it works for Japanese without
    # tokenizing and treats full-width "ＰＤＦ" like "PDF"). Ranking: title > heading > body.
    class Search
      Result = Data.define(:slug, :title, :title_html, :section_title, :heading, :heading_html, :anchor,
                           :snippet_html, :score, :fallback)

      SNIPPET_RADIUS = 45

      # Normalized text plus, for each normalized character, its index in the original text.
      class Text
        attr_reader :original, :normalized

        def initialize(original)
          @original = original.to_s
          @normalized = +""
          @map = []
          @original.each_char.with_index do |char, index|
            norm = char.ascii_only? ? char.downcase : char.unicode_normalize(:nfkc).downcase
            @normalized << norm
            norm.length.times { @map << index }
          end
        end

        # [start, end) in the original text of the first match, or nil.
        def find(needle)
          start = @normalized.index(needle) or return
          [ @map[start], @map[start + needle.length - 1] + 1 ]
        end

        def count(needle) = @normalized.scan(needle).size
      end

      Entry = Data.define(:page, :title, :sections) do
        def self.build(page)
          sections = page.document.sections.map do |section|
            section.merge(heading_text: section[:heading] && Text.new(section[:heading]), body: Text.new(section[:text]))
          end
          new(page: page, title: Text.new(page.title), sections: sections)
        end
      end

      def self.normalize(query) = Text.new(query.to_s.squish).normalized

      def self.highlight(text, range)
        return CGI.escapeHTML(text.to_s) unless range

        CGI.escapeHTML(text[0...range[0]]) + "<mark>#{CGI.escapeHTML(text[range[0]...range[1]])}</mark>" +
          CGI.escapeHTML(text[range[1]..])
      end

      def initialize(guide)
        @guide = guide
      end

      def call(query, locale, limit: 20)
        needle = self.class.normalize(query)
        return [] if needle.empty?

        @guide.entries.each_with_index.filter_map do |entry, position|
          page = @guide.page(entry.slug, locale) or next
          result = match(@guide.search_entry(page), needle) or next
          [ result, position ]
        end.sort_by { |result, position| [ -result.score, position ] }.first(limit).map(&:first)
      end

      private

      def match(entry, needle)
        title_range = entry.title.find(needle)
        heading_hits = entry.sections.select { |s| s[:heading_text]&.find(needle) }
        body_hits = entry.sections.select { |s| s[:body].find(needle) }
        return if title_range.nil? && heading_hits.empty? && body_hits.empty?

        score = (title_range ? 100 : 0) + (heading_hits.size.clamp(0, 3) * 20) +
                body_hits.sum { |s| s[:body].count(needle) }.clamp(0, 10)
        section = heading_hits.first || body_hits.first || entry.sections.first
        page = entry.page
        Result.new(
          slug: page.slug, title: page.title, title_html: self.class.highlight(page.title, title_range),
          section_title: page.section&.title(page.locale),
          heading: section&.dig(:heading),
          heading_html: section&.dig(:heading_text) && self.class.highlight(section[:heading], section[:heading_text].find(needle)),
          anchor: section&.dig(:anchor), snippet_html: section ? snippet(section[:body], needle) : "",
          score: score, fallback: page.fallback?
        )
      end

      def snippet(text, needle)
        original = text.original
        range = text.find(needle)
        return CGI.escapeHTML(original.truncate(SNIPPET_RADIUS * 2)) unless range

        from = [ range[0] - SNIPPET_RADIUS, 0 ].max
        to = [ range[1] + SNIPPET_RADIUS, original.length ].min
        html = self.class.highlight(original[from...to], [ range[0] - from, range[1] - from ])
        "#{'…' if from.positive?}#{html}#{'…' if to < original.length}"
      end
    end
  end
end
