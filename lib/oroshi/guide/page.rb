# frozen_string_literal: true

module Oroshi
  module Guide
    # A manifest entry rendered in a locale (possibly from another locale's file, see #fallback?).
    class Page
      attr_reader :entry, :locale, :document, :path

      delegate :slug, :icon, :screens, :video, to: :entry
      delegate :title, :summary, :toc, to: :document

      def initialize(entry:, locale:, document:, path:)
        @entry = entry
        @locale = locale.to_s
        @document = document
        @path = path
      end

      def content_locale = document.locale
      def fallback? = content_locale != locale
      def video? = video.present?
      def section = Guide.manifest.section(entry.section_key)

      # Path of the Markdown file relative to the guide root, e.g. "ja/orders.md".
      def source = "#{content_locale}/#{slug}.md"

      def html(linker) = Guide.html_for(self, linker)
    end
  end
end
