# frozen_string_literal: true

# Help Center: the user guide (docs/guide, see Oroshi::Guide) rendered inside the app.
class Oroshi::HelpController < Oroshi::ApplicationController
  MAX_QUERY = 100
  INSTANT_RESULTS = 8
  PAGE_RESULTS = 50

  # Reading the guide never bounces through the onboarding wizard.
  skip_before_action :check_onboarding, raise: false

  # Oroshi.configuration.public_help: guests may read the guide. The engine's ApplicationController
  # authenticates via maybe_authenticate_user; host apps that shadow ::ApplicationController usually
  # call Devise's authenticate_user! directly, so skip both.
  skip_before_action :maybe_authenticate_user, raise: false, if: :public_help?
  skip_before_action :authenticate_user!, raise: false, if: :public_help?
  skip_before_action :check_user, raise: false, if: :public_help?

  # GET /help
  def index
    @page = Oroshi::Guide.page("index", help_locale)
  end

  # GET /help/:slug
  def show
    return redirect_to(help_home_url, status: :moved_permanently) if params[:slug] == "index"

    @page = Oroshi::Guide.page(params[:slug], help_locale)
    return render(:not_found, status: :not_found) unless @page

    @previous, @next = Oroshi::Guide.neighbors(@page.slug).map { |entry| entry && Oroshi::Guide.page(entry.slug, help_locale) }
  end

  # GET /help/search(.json)?q=
  def search
    @query = params[:q].to_s.squish.first(MAX_QUERY)
    limit = request.format.json? ? INSTANT_RESULTS : PAGE_RESULTS
    @results = @query.present? ? Oroshi::Guide.search(@query, help_locale, limit: limit) : []

    respond_to do |format|
      format.html
      format.json do
        render json: { query: @query, results: @results.map { |result| search_json(result) } }
      end
    end
  end

  private

  def public_help? = Oroshi.configuration.public_help

  def help_locale = Oroshi::Guide.locale_for(I18n.locale)

  def help_home_url = helpers.help_url_for("index")

  def search_json(result)
    result.to_h.slice(:title, :title_html, :section_title, :heading, :heading_html, :snippet_html, :fallback)
          .merge(url: helpers.help_url_for(result.slug, result.anchor))
  end
end
