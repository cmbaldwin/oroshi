# frozen_string_literal: true

class Oroshi::ApplicationController < ApplicationController
  include Pundit::Authorization
  helper :all

  def address_attributes
    %i[id default active name company country_id subregion_id postal_code city address1 address2]
  end

  def check_managerial
    return unless respond_to?(:current_user)
    return unless current_user
    return if current_user.admin? || current_user.managerial?

    authentication_notice
  end

  # Engine forms post `supply[...]` (isolate_namespace param_key), while older
  # callers and tests post `oroshi_supply[...]`. Accept either.
  def oroshi_params(key)
    key = key.to_s.delete_prefix("oroshi_")
    params.require(params.key?(key) ? key : "oroshi_#{key}")
  end

  def authentication_notice
    flash[:notice] = t("common.messages.access_denied")
    redirect_to root_path, error: t("common.messages.access_denied")
  end
end
