# frozen_string_literal: true

module Oroshi
  module Guide
    # Turns a Document body into the HTML served by the Help Center:
    #   foo.md / foo.md#x / index.md   → Help Center URLs (page_url.call(slug, anchor))
    #   ../assets/oroshi-guide/...      → asset URLs (asset_url.call(logical_path)); missing → degraded
    #   poster image linking to an MP4 → <figure class="oroshi-guide-video"><video>…
    #   other relative paths           → the file on GitHub; external links open in a new tab
    class Linker
      GITHUB_BLOB = "https://github.com/cmbaldwin/oroshi/blob/master/docs/guide"
      PAGE_LINK = %r{\A(?:\./|\.\./(?:ja|en)/)?([a-z0-9-]+)\.md\z}

      attr_reader :cache_key

      def initialize(page_url:, asset_url:, cache_key:)
        @page_url = page_url
        @asset_url = asset_url
        @cache_key = cache_key
      end

      def render(document)
        @locale = document.locale
        fragment = Nokogiri::HTML5.fragment(document.body_html)
        fragment.css("p").each { |p| embed_video(p) if Renderer.video_link?(p) }
        fragment.css("img[src]").each { |img| rewrite_image(img) }
        fragment.css("a[href]").each { |a| rewrite_link(a) }
        fragment.to_html
      end

      # URL for a logical asset path, or nil when the file is missing or cannot be resolved.
      def asset(logical_path)
        return unless logical_path && Guide.asset_exist?(logical_path)

        @asset_url.call(logical_path)
      rescue StandardError => e
        Rails.logger&.warn("[Oroshi::Guide] asset #{logical_path}: #{e.class}: #{e.message}") if defined?(Rails)
        nil
      end

      private

      def t(key, **) = I18n.t("oroshi.help.#{key}", locale: @locale, **)

      def rewrite_link(link)
        href = link["href"].to_s
        return if href.start_with?("#", "/")

        if href.match?(%r{\A[a-z][a-z0-9+.-]*:}i)
          if href.match?(%r{\Ahttps?://}i)
            link["target"] = "_blank"
            link["rel"] = "noopener noreferrer"
          elsif !href.match?(/\Amailto:/i)
            link.replace(link.children)
          end
          return
        end

        path, anchor = href.split("#", 2)
        path = decode_component(path.to_s)
        anchor = decode_component(anchor) if anchor
        if (slug = path[PAGE_LINK, 1]) && Guide.entry(slug)
          link["href"] = @page_url.call(slug, anchor.presence)
        elsif (logical = Renderer.asset_logical_path(href))
          url = asset(logical)
          url ? link["href"] = url : link.replace(link.children)
        else
          link["href"] = github_url(href)
          link["target"] = "_blank"
          link["rel"] = "noopener noreferrer"
        end
      end

      def decode_component(str)
        URI.decode_uri_component(str)
      rescue ArgumentError
        str
      end

      def github_url(href)
        URI.join("#{GITHUB_BLOB}/#{@locale}/", href).to_s
      rescue URI::Error
        "#{GITHUB_BLOB}/#{@locale}/#{href}"
      end

      def rewrite_image(img)
        logical = Renderer.asset_logical_path(img["src"]) or return
        if (url = asset(logical))
          img["src"] = url
        else
          img.replace(%(<span class="oroshi-guide-missing-media"><i class="bi bi-image" aria-hidden="true"></i> #{CGI.escapeHTML(img['alt'].to_s)}</span>))
        end
      end

      def embed_video(paragraph)
        link = paragraph.at_css("a")
        img = link.at_css("img")
        caption = img["alt"].to_s.sub(/\A[▶►]\s*/, "").strip
        video = asset(Renderer.asset_logical_path(link["href"]))
        poster = asset(Renderer.asset_logical_path(img["src"]))
        escaped_caption = CGI.escapeHTML(caption)

        media =
          if video
            poster_attr = poster ? %( poster="#{CGI.escapeHTML(poster)}") : ""
            %(<video controls preload="metadata" playsinline#{poster_attr} aria-label="#{escaped_caption}">) +
              %(<source src="#{CGI.escapeHTML(video)}" type="video/mp4">) +
              %(<a href="#{CGI.escapeHTML(video)}">#{CGI.escapeHTML(t('video.open'))}</a></video>)
          elsif poster
            %(<div class="oroshi-guide-video-pending"><img src="#{CGI.escapeHTML(poster)}" alt="#{escaped_caption}" class="img-fluid" loading="lazy">) +
              %(<span class="oroshi-guide-video-badge"><i class="bi bi-hourglass-split" aria-hidden="true"></i> #{CGI.escapeHTML(t('video.coming_soon'))}</span></div>)
          else
            %(<div class="oroshi-guide-video-placeholder"><i class="bi bi-camera-video" aria-hidden="true"></i>) +
              %(<span>#{CGI.escapeHTML(t('video.coming_soon'))}</span></div>)
          end
        state = video ? "" : " is-pending"
        paragraph.replace(%(<figure class="oroshi-guide-video#{state}">#{media}<figcaption><i class="bi bi-play-circle" aria-hidden="true"></i> #{escaped_caption}</figcaption></figure>))
      end
    end
  end
end
