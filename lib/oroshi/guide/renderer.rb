# frozen_string_literal: true

module Oroshi
  module Guide
    # Markdown → Document. Pure: knows nothing about requests, routes or the asset pipeline
    # (Linker rewrites links and media per request).
    class Renderer
      OPTIONS = {
        parse: { smart: false },
        render: { unsafe: false, hardbreaks: false, github_pre_lang: true },
        extension: { table: true, strikethrough: true, autolink: true, tasklist: true, footnotes: true,
                     alerts: true, header_ids: "", tagfilter: true }
      }.freeze

      ALERT_ICONS = { "note" => "info-circle", "tip" => "lightbulb", "important" => "exclamation-square",
                      "warning" => "exclamation-triangle", "caution" => "exclamation-octagon" }.freeze

      BLOCKS = %w[p li td th tr div pre blockquote table ul ol h1 h2 h3 h4 h5 h6 figure figcaption section br].freeze
      SEARCH_SKIP = ".markdown-alert-title, .oroshi-guide-anchor, sup.footnote-ref, .footnote-backref"
      WIDE = "\\p{Han}\\p{Hiragana}\\p{Katakana}ー　-〿！-｠"
      CJK_BREAK = /(?<=[#{WIDE}])\n(?=[#{WIDE}])/
      ASSET_PREFIX = "../assets/"

      # title: first H1 (removed from body); toc: [{level:, id:, text:}] for H2/H3;
      # sections: search text per heading; links/media/anchors: for link rewriting and integrity checks.
      Document = Data.define(:locale, :title, :summary, :body_html, :toc, :sections, :links, :media,
                             :anchors, :h1_count, :headings, :video)

      def self.render(markdown, locale:) = new(markdown, locale).document

      def self.video_link?(paragraph)
        elements = paragraph.element_children
        return false unless elements.size == 1 && paragraph.children.all? { |n| n.element? || n.text.strip.empty? }

        link = elements.first
        link.name == "a" && link["href"].to_s.split("#").first.to_s.end_with?(".mp4") &&
          link.element_children.size == 1 && link.element_children.first.name == "img" && link.text.strip.empty?
      end

      def initialize(markdown, locale)
        @locale = locale.to_s
        @fragment = Nokogiri::HTML5.fragment(Commonmarker.to_html(markdown.to_s, options: OPTIONS))
      end

      def document
        h1s = @fragment.css("h1")
        title = h1s.first && clean_heading_text(h1s.first)
        h1s.first&.remove
        video = find_video
        Document.new(
          locale: @locale, title: title.to_s, summary: summary, body_html: nil, toc: [], sections: [],
          links: @fragment.css("a[href]").map { |a| a["href"] }, media: [], anchors: [], h1_count: h1s.size,
          headings: [], video: video
        ).then { |doc| finish(doc) }
      end

      private

      def finish(doc)
        headings = process_headings
        process_alerts
        process_tables
        process_images
        process_task_lists
        join_cjk_lines
        doc.with(
          body_html: @fragment.to_html,
          toc: headings.select { |h| h[:level].between?(2, 3) },
          headings: headings,
          sections: search_sections,
          media: media_refs,
          anchors: @fragment.css("[id]").map { |node| node["id"] }
        )
      end

      def clean_heading_text(heading)
        heading.css("a.anchor").each(&:remove)
        heading.text.strip
      end

      def process_headings
        @fragment.css("h2, h3, h4, h5, h6").filter_map do |heading|
          text = clean_heading_text(heading)
          id = heading["id"] or next
          heading.add_child(%(<a class="oroshi-guide-anchor" href="##{CGI.escapeHTML(id)}" aria-hidden="true" tabindex="-1"><i class="bi bi-link-45deg"></i></a>))
          { level: heading.name.delete("h").to_i, id: id, text: text }
        end
      end

      def process_alerts
        @fragment.css("div.markdown-alert").each do |alert|
          type = alert["class"][/markdown-alert-(\w+)/, 1].to_s
          alert["role"] = "note"
          title = alert.at_css(".markdown-alert-title") or next
          label = I18n.t("oroshi.help.alerts.#{type}", locale: @locale, default: title.text)
          title.inner_html = %(<i class="bi bi-#{ALERT_ICONS.fetch(type, 'info-circle')}" aria-hidden="true"></i> #{CGI.escapeHTML(label)})
        end
      end

      def process_tables
        @fragment.css("table").each do |table|
          table["class"] = "table table-sm table-hover align-middle"
          table.wrap(%(<div class="table-responsive oroshi-guide-table"></div>))
        end
      end

      def process_images
        @fragment.css("img").each do |img|
          img["class"] = [ img["class"], "img-fluid" ].compact.join(" ")
          img["loading"] = "lazy"
          img["decoding"] = "async"
        end
        @fragment.css("p").each do |p|
          next if self.class.video_link?(p)
          next unless p.element_children.size == 1 && p.element_children.first.name == "img" && p.text.strip.empty?

          kind = p.element_children.first["src"].to_s.include?("/diagrams/") ? "oroshi-guide-diagram" : "oroshi-guide-figure"
          p.name = "figure"
          p["class"] = kind
        end
      end

      def process_task_lists
        @fragment.css("li > input[type=checkbox]").each do |box|
          box["class"] = "form-check-input me-1"
          box.parent["class"] = "task-list-item"
          box.parent.parent["class"] = "contains-task-list"
        end
      end

      # Soft line breaks between Japanese characters would render as stray spaces.
      def join_cjk_lines
        @fragment.xpath(".//text()[not(ancestor::pre) and not(ancestor::code)]").each do |node|
          node.content = node.content.gsub(CJK_BREAK, "") if node.content.include?("\n")
        end
      end

      def summary
        paragraph = @fragment.children.find do |node|
          node.name == "p" && !self.class.video_link?(node) && node.text.strip.present?
        end
        paragraph&.text.to_s.squish
      end

      def find_video
        paragraph = @fragment.css("p").find { |p| self.class.video_link?(p) } or return
        link = paragraph.at_css("a")
        img = link.at_css("img")
        { href: link["href"], poster: img["src"], alt: img["alt"].to_s }
      end

      def media_refs
        urls = @fragment.css("a[href]").map { |a| a["href"] } + @fragment.css("img[src], source[src]").map { |n| n["src"] }
        urls.filter_map { |url| self.class.asset_logical_path(url) }.uniq
      end

      def self.asset_logical_path(url)
        path = url.to_s.split(/[?#]/).first.to_s
        return unless path.start_with?(ASSET_PREFIX)

        URI.decode_uri_component(path.delete_prefix(ASSET_PREFIX))
      rescue ArgumentError
        nil
      end

      # [{heading:, anchor:, level:, text:}] — the part before the first H2 has no heading.
      def search_sections
        @skip = @fragment.css(SEARCH_SKIP).to_set(&:pointer_id)
        sections = [ { heading: nil, anchor: nil, level: 1, text: +"" } ]
        @fragment.children.each do |node|
          if node.element? && node.name.match?(/\Ah[2-6]\z/)
            sections << { heading: plain_text(node).squish, anchor: node["id"], level: node.name[1].to_i, text: +"" }
          else
            sections.last[:text] << " " << plain_text(node)
          end
        end
        sections.each { |section| section[:text] = section[:text].squish }
                .reject { |section| section[:heading].nil? && section[:text].empty? }
      end

      def plain_text(node, out = +"")
        return out << node.text if node.text?
        return out unless node.element? || node.fragment?
        return out if node.element? && @skip.include?(node.pointer_id)

        block = node.element? && BLOCKS.include?(node.name)
        out << " " if block
        node.children.each { |child| plain_text(child, out) }
        out << " " if block
        out
      end
    end
  end
end
