# frozen_string_literal: true

require "test_helper"
require_relative "../../support/route_smoke_world"

# Layer 2: for every engine page that renders a form (new/edit pages and the
# modal forms), render it, parse the real <form> HTML with Nokogiri, build a
# payload from the actual input names, submit it to the form's action/method
# and assert the server neither 400s (ParameterMissing — e.g. a form posting
# `supply[...]` to a controller requiring `oroshi_supply`) nor 5xx's.
# 422 (validation) is fine: it proves the params reached the model.
class Oroshi::FormParamShapeTest < ActionDispatch::IntegrationTest
  include RouteSmokeWorld

  # Every GET page is scanned (new/edit, modals, dashboard panes with inline
  # autosave forms, onboarding steps...); pages without forms pass trivially.
  NON_HTML_ACTIONS = %w[image images cost material_cost estimate_per_box_quantity calendar_orders subregions
                        checklist preview dashboard_document shipping_chart shipping_list shipping_slips print file].freeze

  # Forms that are intentionally not submitted, with the reason.
  SKIP_FORMS = {
    %r{/invoices/\d+/send_mail_now} => "sends email",
    %r{/users/sign_out} => "host Devise sign-out"
  }.freeze

  setup do
    sign_in create(:user, :admin)
    build_world!
  end

  def response_excerpt
    body = response.body.to_s.dup.force_encoding(Encoding::UTF_8)
    body.valid_encoding? ? body[0, 500] : "(#{response.media_type}, #{body.bytesize} bytes)"
  end

  def fill_value(node)
    type = node["type"].to_s.downcase
    name = node["name"].to_s
    return node["value"] if node["value"].present? && type != "number"
    return node["value"].presence || "1" if type == "number"

    case type
    when "date" then date.to_s
    when "datetime-local" then Time.zone.now.strftime("%Y-%m-%dT%H:%M")
    when "time" then "09:00"
    when "email" then "form-test@example.com"
    when "color" then "#336699"
    when "tel" then "0000000000"
    when "url" then "https://example.com"
    else
      return "1" if name =~ /(_id|_ids|quantity|price|count|amount|total|cost|position|weight|days)\]?(\[\])?\z/
      return date.to_s if name =~ /date\]?\z/

      "Form test #{name.scan(/\w+/).last}"
    end
  end

  # [[name, value], ...] the way a browser would serialise the form.
  def form_payload(form)
    pairs = []
    form.css("input, select, textarea").each do |node|
      name = node["name"]
      next if name.blank? || node.has_attribute?("disabled")
      next if (form_attr = node["form"]) && form_attr != form["id"]

      case node.name
      when "select"
        options = node.css("option").reject { |o| o["value"].to_s.empty? && o.text.strip.empty? }
        chosen = options.find { |o| o.has_attribute?("selected") } || options.find { |o| o["value"].present? }
        pairs << [ name, chosen ? (chosen["value"] || chosen.text) : "" ]
      when "textarea"
        pairs << [ name, node.text.presence || "Form test" ]
      else
        type = node["type"].to_s.downcase
        next if %w[submit button image reset file].include?(type)
        next if %w[checkbox radio].include?(type) && !node.has_attribute?("checked")

        pairs << [ name, fill_value(node) ]
      end
    end
    submit = form.css("button[type=submit][name], input[type=submit][name]").first
    pairs << [ submit["name"], submit["value"].to_s ] if submit
    pairs
  end

  def submit_form(form, page)
    action = form["action"].presence || page
    method = (form.at_css("input[name=_method]")&.[]("value") || form["method"] || "get").downcase
    return :skipped if method == "delete"
    return :skipped if SKIP_FORMS.keys.any? { |re| action.match?(re) }

    body = URI.encode_www_form(form_payload(form))
    if method == "get"
      get "#{action}#{action.include?('?') ? '&' : '?'}#{body}"
    else
      # Rails' method override reads `_method` from the body for POST.
      post action, params: body, headers: { "CONTENT_TYPE" => "application/x-www-form-urlencoded",
                                            "Accept" => "text/vnd.turbo-stream.html, text/html" }
    end
    method
  end

  RouteSmokeWorld.get_routes.reject { |r| NON_HTML_ACTIONS.include?(r.defaults[:action]) }.each do |route|
    next if RouteSmokeWorld::SKIP.key?(RouteSmokeWorld.route_key(route))

    key = RouteSmokeWorld.route_key(route)
    test "forms on #{route.path.spec} (#{key}) submit with the right param shape" do
      page = "/oroshi#{path_for(route)}"
      query = RouteSmokeWorld::QUERY[key]&.call(self)
      page = "#{page}?#{query.to_query}" if query.present?
      submitted = 0
      [ {}, { "Turbo-Frame" => "modal" } ].each do |headers|
        get page, headers: headers
        assert response.status < 500, "GET #{page} returned #{response.status}"
        next unless response.status == 200

        forms = Nokogiri::HTML(response.body).css("form")
        forms.each do |form|
          html = form.to_html
          result = submit_form(form, page)
          next if result == :skipped

          submitted += 1
          assert_not_equal 400, response.status,
                           "#{result.upcase} #{form['action']} from #{page} → 400 (param shape mismatch?)\n" \
                           "#{response_excerpt}\nform: #{html[0, 400]}"
          assert response.status < 500,
                 "#{result.upcase} #{form['action']} from #{page} → #{response.status}\n#{response_excerpt}"
        end
      end
      # Pages with no form at all are fine (e.g. a "new" that only links), but
      # record it so the run shows coverage.
      puts "  [form-shape] #{page}: no submittable forms" if submitted.zero? && ENV["VERBOSE"]
    end
  end
end
