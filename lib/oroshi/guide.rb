# frozen_string_literal: true

require "commonmarker"
require "nokogiri"
require "yaml"
require "monitor"

module Oroshi
  # The user guide behind the Help Center (/help). Single-source Markdown in docs/guide:
  #
  #   guide.yml                 manifest: sections → pages (slug, icon, screens, video)
  #   ja/<slug>.md, en/<slug>.md one page per locale (missing en falls back to ja)
  #   assets/oroshi-guide/**     media, on the asset load path as "oroshi-guide/..."
  #
  # Pages are rendered with commonmarker (comrak, GitHub's GFM dialect) so heading anchors and
  # `> [!TIP]` alerts match GitHub. Renders are memoized per file mtime/size, so edits show up in
  # development without a restart. All caches are guarded by a monitor (thread-safe).
  module Guide
    LOCK = Monitor.new
    private_constant :LOCK

    class << self
      def root
        @root ||= Oroshi::Engine.root.join("docs/guide")
      end

      # Point the guide at another directory (tests use a fixture mini-guide); nil restores the default.
      def root=(path)
        LOCK.synchronize do
          @root = path && Pathname.new(path)
          reset!
        end
      end

      def reset!
        LOCK.synchronize do
          @manifest = @manifest_stamp = nil
          @documents = {}
          @html = {}
          @search_index = {}
        end
      end

      # --- Manifest -------------------------------------------------------------------------

      def manifest
        path = root.join("guide.yml")
        stamp = stamp(path)
        LOCK.synchronize do
          unless @manifest && @manifest_stamp == stamp
            @manifest = stamp ? Manifest.load(path) : Manifest.new({})
            @manifest_stamp = stamp
          end
          @manifest
        end
      end

      delegate :sections, :entries, :entry, :neighbors, :locales, :default_locale, to: :manifest

      # Guide page for the screen being shown ("controller#action" wins over "controller"), or nil.
      def slug_for_screen(controller_path, action_name = nil)
        manifest.slug_for_screen(controller_path, action_name)
      end

      def locale_for(locale)
        locales.include?(locale.to_s) ? locale.to_s : default_locale
      end

      # --- Pages ----------------------------------------------------------------------------

      # The page in `locale`, falling back to another locale's file (Page#fallback?), or nil.
      def page(slug, locale)
        entry = entry(slug) or return
        locale = locale_for(locale)
        [ locale, default_locale, *locales ].uniq.each do |content_locale|
          path = source_path(entry.slug, content_locale)
          doc = document_at(path, content_locale) or next
          return Page.new(entry: entry, locale: locale, document: doc, path: path)
        end
        nil
      end

      # True when the manifest lists the page and at least one locale file exists.
      def available?(slug)
        entry(slug).present? && locales.any? { |l| source_path(slug, l).file? }
      end

      def source_path(slug, locale)
        root.join(locale.to_s, "#{slug}.md")
      end

      # Rendered Markdown for one file (nil when missing), memoized per mtime/size.
      def document_at(path, locale)
        stamp = stamp(path) or return
        key = path.to_s
        cached = LOCK.synchronize { @documents[key] }
        return cached.last if cached && cached.first == stamp

        doc = Renderer.render(File.read(path, encoding: "UTF-8"), locale: locale)
        LOCK.synchronize { @documents[key] = [ stamp, doc ] }
        doc
      end

      # Final HTML of a page for a request context (URLs depend on mount path / locale).
      def html_for(page, linker)
        doc = page.document
        signature = [ doc.object_id, doc.media.map { |m| stamp(asset_file(m)) } ]
        key = [ page.path.to_s, linker.cache_key ]
        cached = LOCK.synchronize { @html[key] }
        return cached.last if cached && cached.first == signature

        html = linker.render(doc)
        LOCK.synchronize { @html[key] = [ signature, html ] }
        html
      end

      # --- Media ----------------------------------------------------------------------------

      # File for a logical asset path such as "oroshi-guide/videos/tour.ja.mp4" (nil if unsafe).
      def asset_file(logical_path)
        return unless logical_path.to_s.match?(%r{\Aoroshi-guide/[\w\-./]+\z}) && !logical_path.include?("..")

        root.join("assets", logical_path)
      end

      def asset_exist?(logical_path)
        asset_file(logical_path)&.file? || false
      end

      # --- Search ---------------------------------------------------------------------------

      def search(query, locale, limit: 20)
        Search.new(self).call(query, locale_for(locale), limit: limit)
      end

      def search_entry(page)
        key = [ page.path.to_s, page.locale ]
        cached = LOCK.synchronize { @search_index[key] }
        return cached.last if cached && cached.first.equal?(page.document)

        entry = Search::Entry.build(page)
        LOCK.synchronize { @search_index[key] = [ page.document, entry ] }
        entry
      end

      private

      def stamp(path)
        stat = File.stat(path)
        stat.file? ? [ stat.mtime.to_r, stat.size ] : nil
      rescue SystemCallError, TypeError
        nil
      end
    end

    reset!
  end
end
