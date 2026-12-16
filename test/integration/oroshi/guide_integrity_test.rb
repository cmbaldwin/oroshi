# frozen_string_literal: true

require "test_helper"

# Validates the REAL user guide (docs/guide) against its manifest and STYLE.md:
# files, H1s, parallel headings, links, anchors, media and videos. Pure file checks (no browser,
# no HTTP). Set GUIDE_SKIP_MEDIA=1 to skip media-file existence while videos are being recorded.
class Oroshi::GuideIntegrityTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  GUIDE = Oroshi::Guide
  SKIP_MEDIA = ENV["GUIDE_SKIP_MEDIA"].present?
  RESERVED_SLUGS = %w[search].freeze # /help/search is a route

  setup { GUIDE.root = nil }

  def locales = GUIDE.locales
  def entries = GUIDE.entries

  # Document for an existing file, nil otherwise (missing files are reported by their own test).
  def doc(slug, locale) = GUIDE.document_at(GUIDE.source_path(slug, locale), locale)

  def each_doc
    entries.each do |entry|
      locales.each do |locale|
        document = doc(entry.slug, locale) or next
        yield entry, locale, document
      end
    end
  end

  def split_href(href)
    path, anchor = href.split("#", 2)
    [ URI.decode_uri_component(path.to_s), anchor && URI.decode_uri_component(anchor) ]
  end

  test "manifest is well-formed" do
    slugs = entries.map(&:slug)
    assert_not_empty slugs, "guide.yml lists no pages"
    assert_equal slugs.uniq, slugs, "duplicate slugs"
    assert_includes slugs, "index"
    assert_empty slugs & RESERVED_SLUGS, "reserved slugs"
    assert_empty slugs.grep_v(/\A[a-z0-9-]+\z/), "slugs must match /[a-z0-9-]+/"
    GUIDE.sections.each do |section|
      locales.each { |locale| assert section.titles[locale].present?, "section #{section.key} has no #{locale} title" }
    end
    screens = entries.flat_map(&:screens)
    assert_empty screens.grep_v(%r{\A[a-z_/]+(#[a-z_]+)?\z}), "screens must be controller or controller#action"
    assert_empty screens.tally.select { |_, n| n > 1 }.keys, "a screen is claimed by two pages"
  end

  test "every manifest page has a file per locale with exactly one H1" do
    problems = entries.flat_map do |entry|
      locales.filter_map do |locale|
        document = doc(entry.slug, locale)
        next "#{locale}/#{entry.slug}.md is missing" unless document
        next "#{locale}/#{entry.slug}.md has #{document.h1_count} H1s" unless document.h1_count == 1
      end
    end
    assert_empty problems, problems.join("\n")
  end

  test "ja and en pages have the same H2/H3 structure" do
    problems = entries.filter_map do |entry|
      structures = locales.filter_map { |l| doc(entry.slug, l)&.headings&.select { |h| h[:level] <= 3 }&.map { |h| h[:level] } }
      next if structures.size < 2 || structures.uniq.size == 1

      "#{entry.slug}: " + locales.zip(structures).map { |l, s| "#{l}=#{s.map { |lv| "H#{lv}" }.join(',')}" }.join(" ")
    end
    assert_empty problems, "Heading structure differs:\n#{problems.join("\n")}"
  end

  test "relative links point to manifest pages and anchors exist" do
    problems = []
    each_doc do |entry, locale, document|
      document.links.each do |href|
        next if href.match?(%r{\A[a-z][a-z0-9+.-]*:}i) # external, mailto:

        path, anchor = split_href(href)
        where = "#{locale}/#{entry.slug}.md → #{path}#{"##{anchor}" if anchor}"
        if path.empty?
          problems << "#{where}: no heading ##{anchor}" unless document.anchors.include?(anchor)
        elsif path.start_with?(Oroshi::Guide::Renderer::ASSET_PREFIX)
          next # media test
        elsif (slug = path[Oroshi::Guide::Linker::PAGE_LINK, 1]) && GUIDE.entry(slug) && !path.start_with?("../")
          target = doc(slug, locale)
          problems << "#{where}: target page has no #{locale} file" unless target
          problems << "#{where}: no heading ##{anchor} in #{slug}.md" if target && anchor && !target.anchors.include?(anchor)
        else
          problems << "#{where}: not a page in guide.yml (use a relative link in the same language folder)"
        end
      end
    end
    assert_empty problems, problems.join("\n")
  end

  test "referenced media files exist" do
    skip "GUIDE_SKIP_MEDIA is set" if SKIP_MEDIA

    problems = []
    each_doc do |entry, locale, document|
      document.media.each do |logical|
        problems << "#{locale}/#{entry.slug}.md: missing #{logical}" unless GUIDE.asset_exist?(logical)
      end
    end
    GUIDE.manifest.diagrams.each do |name|
      locales.each do |locale|
        logical = "oroshi-guide/diagrams/#{name}.#{locale}.svg"
        problems << "diagram #{logical} is missing" unless GUIDE.asset_exist?(logical)
      end
    end
    assert_empty problems, problems.join("\n")
  end

  test "every manifest video is embedded in both locale pages" do
    problems = entries.select(&:video).flat_map do |entry|
      locales.filter_map do |locale|
        document = doc(entry.slug, locale) or next "#{locale}/#{entry.slug}.md is missing"
        video = document.video
        expected = "oroshi-guide/videos/#{entry.video}.#{locale}.mp4"
        poster = "oroshi-guide/posters/#{entry.video}.#{locale}.webp"
        next "#{locale}/#{entry.slug}.md: no video embed (poster image linking to #{expected})" unless video
        next "#{locale}/#{entry.slug}.md: video links #{video[:href]}, expected ../assets/#{expected}" unless
          Oroshi::Guide::Renderer.asset_logical_path(video[:href]) == expected
        next "#{locale}/#{entry.slug}.md: poster is #{video[:poster]}, expected ../assets/#{poster}" unless
          Oroshi::Guide::Renderer.asset_logical_path(video[:poster]) == poster
        next "#{locale}/#{entry.slug}.md: video embed needs alt text" if video[:alt].blank?
      end
    end
    pages_without_video = entries.reject(&:video).flat_map do |entry|
      locales.filter_map { |l| "#{l}/#{entry.slug}.md embeds a video but guide.yml has none" if doc(entry.slug, l)&.video }
    end
    problems += pages_without_video
    assert_empty problems, problems.join("\n")
  end

  test "no stray Markdown files outside the manifest" do
    known = entries.flat_map { |entry| locales.map { |locale| "#{locale}/#{entry.slug}.md" } }
    files = locales.flat_map do |locale|
      Dir.glob("**/*.md", base: GUIDE.root.join(locale)).map { |file| "#{locale}/#{file}" }
    end
    assert_empty files - known, "Not in guide.yml: #{(files - known).join(', ')}"
  end
end
