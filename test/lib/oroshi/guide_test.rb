# frozen_string_literal: true

require "test_helper"

class Oroshi::GuideTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  FIXTURE = Oroshi::Engine.root.join("test/fixtures/files/guide")

  setup do
    Oroshi::Guide.root = FIXTURE
    @linker = Oroshi::Guide::Linker.new(
      page_url: ->(slug, anchor) { "/help/#{slug}#{"##{anchor}" if anchor}" },
      asset_url: ->(path) { "/assets/#{path}" },
      cache_key: "test"
    )
  end

  teardown { Oroshi::Guide.root = nil }

  def html(slug, locale = "ja") = Nokogiri::HTML5.fragment(Oroshi::Guide.page(slug, locale).html(@linker))

  test "loads sections and pages in manifest order" do
    assert_equal %w[start more], Oroshi::Guide.sections.map(&:key)
    assert_equal %w[index alpha beta ghost], Oroshi::Guide.entries.map(&:slug)
    assert_equal "Getting started", Oroshi::Guide.sections.first.title(:en)
    assert_equal %w[ja en], Oroshi::Guide.locales
  end

  test "page title is the first H1, removed from the body, with a summary" do
    page = Oroshi::Guide.page("alpha", "ja")
    assert_equal "注文の作成", page.title
    assert_equal "注文を作成する方法を説明します。", page.summary
    assert_nil html("alpha").at_css("h1")
    assert_not page.fallback?
  end

  test "Japanese headings get GitHub-compatible ids and a TOC of H2/H3" do
    toc = Oroshi::Guide.page("alpha", "ja").toc
    assert_equal [ [ 2, "注文を複製するコピー" ], [ 2, "入力項目" ], [ 3, "数量" ] ], toc.map { |h| [ h[:level], h[:id] ] }
    heading = html("alpha").at_css("h2#注文を複製するコピー")
    assert heading, "heading id"
    assert_equal "#注文を複製するコピー", heading.at_css("a.oroshi-guide-anchor")["href"]
    assert_nil heading.at_css("a.anchor"), "comrak's own anchor is replaced"
  end

  test "GitHub alerts render with localized titles and icons" do
    fragment = html("alpha")
    tip = fragment.at_css("div.markdown-alert.markdown-alert-tip")
    assert tip
    assert_includes tip.at_css(".markdown-alert-title").text, "ヒント"
    assert tip.at_css(".markdown-alert-title i.bi-lightbulb")
    assert_includes html("alpha", "en").at_css(".markdown-alert-tip .markdown-alert-title").text, "Tip"
  end

  test "tables, images and task lists get Bootstrap classes" do
    fragment = html("alpha")
    assert fragment.at_css("div.table-responsive.oroshi-guide-table > table.table")
    assert fragment.at_css("li.task-list-item input.form-check-input[type=checkbox]")
    diagram = html("index").at_css("figure.oroshi-guide-diagram img")
    assert_equal "/assets/oroshi-guide/diagrams/flow.ja.svg", diagram["src"]
    assert_equal "lazy", diagram["loading"]
    assert_includes diagram["class"], "img-fluid"
  end

  test "guide links become Help Center URLs, other links are made safe" do
    fragment = html("alpha")
    assert fragment.at_css('a[href="/help/index"]')
    assert_equal "https://github.com/cmbaldwin/oroshi/blob/master/docs/guide/STYLE.md",
                 fragment.css("a").find { |a| a.text == "スタイル" }["href"]
    external = fragment.at_css('a[href="https://example.com"]')
    assert_equal "_blank", external["target"]
    assert_equal "noopener noreferrer", external["rel"]
    assert html("beta").at_css('a[href="/help/alpha#注文を複製するコピー"]'), "anchor links keep the heading id"
  end

  test "Japanese soft line breaks do not become spaces" do
    assert_equal "ようこそ。このガイドでは業務の流れを説明します。", html("index").at_css("p").text
    assert_equal "Welcome. This guide explains\nthe daily workflow.", html("index", "en").at_css("p").text
  end

  test "video embed becomes a video figure when the media exists" do
    figure = html("alpha").at_css("figure.oroshi-guide-video")
    video = figure.at_css("video[controls][playsinline]")
    assert_equal "metadata", video["preload"]
    assert_equal "/assets/oroshi-guide/posters/alpha.ja.webp", video["poster"]
    assert_equal "/assets/oroshi-guide/videos/alpha.ja.mp4", video.at_css("source[type='video/mp4']")["src"]
    assert_includes figure.at_css("figcaption").text, "動画：注文を作成する"
    assert_not_includes figure.at_css("figcaption").text, "▶"
  end

  test "missing video shows the poster with a coming-soon badge" do
    figure = html("alpha", "en").at_css("figure.oroshi-guide-video.is-pending")
    assert_nil figure.at_css("video")
    assert_equal "/assets/oroshi-guide/posters/alpha.en.webp", figure.at_css("img")["src"]
    assert_includes figure.text, "Video coming soon"
  end

  test "missing video and poster degrade to a placeholder" do
    figure = html("beta").at_css("figure.oroshi-guide-video.is-pending")
    assert figure.at_css(".oroshi-guide-video-placeholder")
    assert_includes figure.text, "動画は準備中です"
  end

  test "missing images and asset errors never raise" do
    assert html("index", "en").at_css(".oroshi-guide-missing-media"), "flow.en.svg is missing"
    raising = Oroshi::Guide::Linker.new(page_url: ->(*) { "/" }, asset_url: ->(_) { raise "boom" }, cache_key: "raise")
    fragment = Nokogiri::HTML5.fragment(Oroshi::Guide.page("alpha", "ja").html(raising))
    assert fragment.at_css(".oroshi-guide-video-placeholder")
  end

  test "English page falls back to Japanese when missing" do
    page = Oroshi::Guide.page("beta", "en")
    assert page.fallback?
    assert_equal "ja", page.content_locale
    assert_equal "ベータ", page.title
    assert_nil Oroshi::Guide.page("ghost", "ja"), "no file in any locale"
    assert_nil Oroshi::Guide.page("nope", "ja")
    assert_not Oroshi::Guide.available?("ghost")
    assert Oroshi::Guide.available?("beta")
  end

  test "renders are memoized and refreshed when the file changes" do
    Dir.mktmpdir do |dir|
      FileUtils.cp_r("#{FIXTURE}/.", dir)
      Oroshi::Guide.root = dir
      first = Oroshi::Guide.page("alpha", "ja").document
      assert_same first, Oroshi::Guide.page("alpha", "ja").document
      path = File.join(dir, "ja/alpha.md")
      File.write(path, File.read(path).sub("# 注文の作成", "# 注文の作成（改訂）"))
      File.utime(Time.now + 5, Time.now + 5, path)
      assert_equal "注文の作成（改訂）", Oroshi::Guide.page("alpha", "ja").title
    end
  end

  test "prev/next follow manifest order" do
    previous, following = Oroshi::Guide.neighbors("alpha")
    assert_equal "index", previous.slug
    assert_equal "beta", following.slug
    assert_equal [ nil, nil ], Oroshi::Guide.neighbors("missing")
  end

  test "slug_for_screen prefers controller#action over controller" do
    assert_equal "alpha", Oroshi::Guide.slug_for_screen("oroshi/orders", "search")
    assert_equal "beta", Oroshi::Guide.slug_for_screen("oroshi/orders", "index")
    assert_equal "beta", Oroshi::Guide.slug_for_screen("oroshi/quick_look", "index")
    assert_equal "alpha", Oroshi::Guide.slug_for_screen("oroshi/payment_receipts", "edit")
    assert_nil Oroshi::Guide.slug_for_screen("oroshi/dashboard", "index")
  end

  test "search ranks title over heading over body and highlights matches" do
    results = Oroshi::Guide.search("注文", "ja")
    assert_equal "alpha", results.first.slug
    assert_equal "<mark>注文</mark>の作成", results.first.title_html
    assert_equal "注文を複製するコピー", results.first.anchor
    body_hit = results.find { |r| r.slug == "beta" }
    assert body_hit
    assert_includes body_hit.snippet_html, "<mark>注文</mark>"
  end

  test "search is case-insensitive, width-insensitive and escapes snippets" do
    result = Oroshi::Guide.search("ｐｄｆ", "ja").first
    assert_equal "beta", result.slug
    assert_equal "ベータの見出し", result.anchor
    assert_includes result.snippet_html, "<mark>PDF</mark>"
    assert_empty Oroshi::Guide.search("   ", "ja")
    assert_empty Oroshi::Guide.search("<script>", "ja")
    assert_equal "a &lt;b&gt; <mark>c</mark>", Oroshi::Guide::Search.highlight("a <b> c", [ 6, 7 ])
  end

  test "search uses the fallback page for missing translations" do
    result = Oroshi::Guide.search("pdf", "en").first
    assert_equal "beta", result.slug
    assert result.fallback
  end
end
