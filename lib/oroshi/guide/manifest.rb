# frozen_string_literal: true

module Oroshi
  module Guide
    # docs/guide/guide.yml: section and page order, icons, screens and video slugs.
    class Manifest
      Section = Data.define(:key, :titles, :icon, :entries) do
        def title(locale) = titles[locale.to_s] || titles.values.first || key
      end

      Entry = Data.define(:slug, :icon, :screens, :video, :section_key)

      attr_reader :locales, :default_locale, :sections, :entries, :diagrams

      def self.load(path) = new(YAML.safe_load_file(path) || {})

      def initialize(data)
        @locales = Array(data["locales"]).map(&:to_s).presence || %w[ja en]
        @default_locale = (data["default_locale"] || @locales.first).to_s
        @sections = Array(data["sections"]).map { |section| build_section(section) }.freeze
        @entries = @sections.flat_map(&:entries).freeze
        @by_slug = @entries.index_by(&:slug)
        @diagrams = Array(data["diagrams"]).filter_map { |diagram| diagram["name"] if diagram.is_a?(Hash) }
        @screens = @entries.each_with_object({}) do |entry, index|
          entry.screens.each { |screen| index[screen] ||= entry.slug }
        end
      end

      def entry(slug) = @by_slug[slug.to_s]

      def section(key) = @sections.find { |section| section.key == key }

      # [previous, next] entries in manifest order.
      def neighbors(slug)
        index = @entries.index { |entry| entry.slug == slug.to_s } or return [ nil, nil ]
        [ index.positive? ? @entries[index - 1] : nil, @entries[index + 1] ]
      end

      # Exact "controller#action" wins over "controller"; nil when no page explains the screen.
      def slug_for_screen(controller_path, action_name = nil)
        @screens["#{controller_path}##{action_name}"] || @screens[controller_path.to_s]
      end

      private

      def build_section(data)
        key = data["key"].to_s
        entries = Array(data["pages"]).map do |page|
          Entry.new(slug: page["slug"].to_s, icon: page["icon"].presence || "file-earmark-text",
                    screens: Array(page["screens"]).map(&:to_s), video: page["video"].presence, section_key: key)
        end
        Section.new(key: key, titles: (data["title"] || {}).transform_keys(&:to_s), icon: data["icon"].presence || "book",
                    entries: entries.freeze)
      end
    end
  end
end
