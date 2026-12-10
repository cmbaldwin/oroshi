# frozen_string_literal: true

require "test_helper"

require_relative "../../support/route_smoke_world"

# Layer 1: walk every GET route in Oroshi::Engine.routes as an admin and assert
# nothing 5xx's or raises. Tests are generated from the route table at load time,
# so new routes are covered automatically. Every dynamic segment must resolve via
# RouteSmokeWorld#param_for; an unknown segment fails loudly instead of skipping.
#
# Each HTML route is requested three ways: plain, as a Turbo Frame request
# (Turbo-Frame header, as modals/lazy frames do) and as a Turbo Stream request.
# 4xx is fine (e.g. 406 for an unsupported format, 400 for a missing query
# param); 5xx and raised exceptions are not.
class Oroshi::RouteSmokeTest < ActionDispatch::IntegrationTest
  include RouteSmokeWorld
  include PdfAssertions

  setup do
    sign_in create(:user, :admin)
    build_world!
  end

  def assert_not_server_error(label)
    assert response.status < 500, "#{label} returned #{response.status}"
  end

  def mount_path(path) = "/oroshi#{path}"

  RouteSmokeWorld.get_routes.each_with_index do |route, index|
    key = RouteSmokeWorld.route_key(route)
    label = "#{route.path.spec} #{key}"

    if (reason = RouteSmokeWorld::SKIP[key])
      test("GET #{label} (skipped)") { skip reason }
      next
    end

    test "GET #{index} #{label}" do
      path = mount_path(path_for(route))
      query = RouteSmokeWorld::QUERY[key]&.call(self) || {}

      get path, params: query
      assert_not_server_error "GET #{path}"

      get path, params: query, headers: { "Turbo-Frame" => "modal" }
      assert_not_server_error "GET #{path} (Turbo-Frame)"

      get path, params: query, headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
      assert_not_server_error "GET #{path} (turbo-stream)"
    end
  end

  RouteSmokeWorld.pdf_endpoints.each do |name, builder|
    %w[a4 b4].each do |paper|
      test "Typst PDF #{name} on #{paper}" do
        path = builder.call(self)
        get mount_path(path.delete_prefix("/oroshi")), params: { paper: paper }
        assert_response :success, "#{path} paper=#{paper}"
        assert_equal "application/pdf", response.media_type
        assert_pdf response.body
        width, = pdf_page_size(response.body)
        expected = paper == "b4" ? PdfAssertions::B4 : PdfAssertions::A4
        assert expected.any? { |d| (d - width).abs < 1.0 }, "#{name}: page width #{width} is not #{paper}"
      end
    end
  end
end
