# frozen_string_literal: true

require "test_helper"

class Oroshi::HelpControllerTest < ActionDispatch::IntegrationTest
  FIXTURE = Oroshi::Engine.root.join("test/fixtures/files/guide")

  setup do
    Oroshi::Guide.root = FIXTURE
    @user = create(:user, :admin)
    create(:onboarding_progress, :completed, user: @user)
  end

  teardown do
    Oroshi::Guide.root = nil
    Oroshi.configuration.public_help = false
  end

  def assert_no_missing_translations
    assert_no_match(/translation[ _]missing/i, response.body)
  end

  test "index shows the home page and section cards" do
    sign_in @user
    get oroshi.help_path
    assert_response :success
    assert_select "h1.oroshi-guide-title", "ガイドのトップ"
    assert_select ".oroshi-help-section-card", 2
    assert_select ".oroshi-help-nav a.oroshi-help-nav-link", 3 # ghost has no file
    assert_select ".oroshi-help-nav .oroshi-help-video-badge", 2
    assert_no_missing_translations
  end

  test "show renders the article, toc, pager, source link and open-screen buttons" do
    sign_in @user
    get oroshi.help_page_path("alpha")
    assert_response :success
    assert_select "article.oroshi-guide-article h1", "注文の作成"
    assert_select "article h2#注文を複製するコピー"
    assert_select ".oroshi-help-toc a[href='#注文を複製するコピー']"
    assert_select ".oroshi-help-nav-link.active[aria-current=page]"
    assert_select "a[rel=prev][href='/oroshi/help']"
    assert_select "a[rel=next][href='/oroshi/help/beta']"
    assert_select "a[href='https://github.com/cmbaldwin/oroshi/blob/master/docs/guide/ja/alpha.md']"
    assert_select "a.oroshi-help-open-screen[href='/oroshi/orders/search']"
    assert_select "a.oroshi-help-open-screen[href='/oroshi/payment_receipts']"
    assert_select "figure.oroshi-guide-video"
    assert_no_missing_translations
  end

  test "show in English, with the fallback notice for an untranslated page" do
    sign_in @user
    get oroshi.help_page_path("alpha", locale: :en)
    assert_response :success
    assert_select "article h1", "Creating orders"
    assert_select ".oroshi-help-fallback", false
    assert_select "html[lang=en]"
    assert_no_missing_translations

    get oroshi.help_page_path("beta", locale: :en)
    assert_response :success
    assert_select "article[lang=ja] h1", "ベータ"
    assert_select ".oroshi-help-fallback", /not available in English/
    assert_select "a[href='/oroshi/help/alpha?locale=en']", minimum: 1
  end

  test "language switch keeps the current page" do
    sign_in @user
    get oroshi.help_page_path("alpha")
    assert_select ".oroshi-help-actions a[hreflang=en][href='/oroshi/help/alpha?locale=en']"
    assert_select "#top_nav a[hreflang=en][href='/oroshi/help/alpha?locale=en']"
  end

  test "index slug redirects to the help home and unknown pages are a friendly 404" do
    sign_in @user
    get oroshi.help_page_path("index")
    assert_redirected_to oroshi.help_path

    get oroshi.help_page_path("ghost")
    assert_response :not_found
    assert_select ".oroshi-help-not-found h1", I18n.t("oroshi.help.not_found.title")
    assert_select "#top_nav" # rendered inside the app layout
  end

  test "search html and json" do
    sign_in @user
    get oroshi.help_search_path(q: "注文")
    assert_response :success
    assert_select ".oroshi-help-search-list li", 3
    assert_select ".oroshi-help-search-list mark", minimum: 1
    assert_no_missing_translations

    get oroshi.help_search_path(format: :json, q: "pdf", locale: :en)
    assert_response :success
    json = response.parsed_body
    assert_equal "pdf", json["query"]
    assert_equal "/oroshi/help/beta?locale=en#%E3%83%99%E3%83%BC%E3%82%BF%E3%81%AE%E8%A6%8B%E5%87%BA%E3%81%97",
                 json["results"].first["url"]
    assert json["results"].first["fallback"]
    assert_includes json["results"].first["snippet_html"], "<mark>PDF</mark>"

    get oroshi.help_search_path(q: "")
    assert_response :success
    assert_select "p", I18n.t("oroshi.help.search.prompt")
  end

  test "signed-out visitors must sign in unless public_help is on" do
    get oroshi.help_page_path("alpha")
    assert_response :redirect

    Oroshi.configuration.public_help = true
    get oroshi.help_page_path("alpha")
    assert_response :success
    assert_select "article h1", "注文の作成"
    assert_select "a.oroshi-help-open-screen", false
    assert_select "#oroshi_help_button"
    get oroshi.help_search_path(format: :json, q: "注文")
    assert_response :success
  end

  test "help is reachable before onboarding is finished" do
    @user.onboarding_progress.update!(completed_at: nil, skipped_at: nil)
    sign_in @user
    get oroshi.help_path
    assert_response :success
  end

  test "navbar help button links the current screen to its guide page" do
    sign_in @user
    get oroshi.search_orders_path
    assert_response :success
    assert_select "#oroshi_help_button[href='/oroshi/help/alpha'][data-controller=tippy]"
    assert_select "body[data-oroshi-help-url='/oroshi/help/alpha']"
    assert_select "#footer_help_link[href='/oroshi/help']"

    get oroshi.quick_look_path
    assert_select "#oroshi_help_button[href='/oroshi/help/beta']"

    get oroshi.root_path # unmapped screen → help home
    assert_select "#oroshi_help_button[href='/oroshi/help']"
  end

  test "job messages bar renders only when the host ships a Message model" do
    sign_in @user
    Oroshi::JobMessage.stubs(:available?).returns(false)
    get oroshi.help_path
    assert_select "#messages-container", false

    Oroshi::JobMessage.stubs(:available?).returns(true)
    get oroshi.help_path
    assert_select "#messages-container[data-controller=messages]"
  end
end
