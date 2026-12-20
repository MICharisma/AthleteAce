class Teams::Filters < ApplicationComponent
  include Phlex::Rails::Helpers::TurboFrameTag
  include Phlex::Rails::Helpers::FormWith
  register_value_helper :results_frame_id

  def initialize(options)
    @options = options
  end

  def view_template
    request = view_context.request
    @values = request.query_parameters.fetch("q", {})
    turbo_frame_tag "team-filters", data: { collapse_target: "content" } do
      form_with url: request.path, scope: :q, method: :get, class: "search-form",
        data: { controller: "autosubmit", turbo_frame: results_frame_id } do |form|
        @form = form
        %w[sort per_page].each do |key|
          input type: "hidden", name: key, value: request.query_parameters[key] if request.query_parameters[key].present?
        end
        div(class: "team-filter-options") do
          search :territory_or_mascot_cont, :name
          search :stadium_city_name_cont, :city
          search :league_name_cont, :league
          choices :sport, :league_sport_id_eq
          choices :league, :league_id_eq
          choices :conference, :conference_id_eq
          choices :division, :division_id_eq
          choices :state, :stadium_city_state_id_eq
          choices :city, :stadium_city_id_eq
          choices :stadium, :stadium_id_eq
        end
        div(class: "page-actions") do
          link_to t("teams.filters.reset"), request.path, class: "tool-button", data: { turbo_frame: results_frame_id }
          form.submit t("teams.filters.apply"), class: "game-button"
        end
      end
    end
  end

  private

  def search(attribute, label)
    div do
      @form.label attribute, t("teams.filters.#{label}"), class: "form-field-label"
      @form.search_field attribute, value: @values[attribute.to_s], class: "form-field-input"
    end
  end

  def choices(resource, attribute)
    options = @options.fetch(resource).order(:name).pluck(:name, :id)
    return if options.empty?

    label = t("teams.filters.#{resource}")
    div do
      @form.label attribute, label, class: "form-field-label"
      @form.select attribute, options, { include_blank: t("teams.filters.select", label: label), selected: @values[attribute.to_s] },
        class: "form-field-input", data: { action: "change->autosubmit#submit" }
    end
  end
end
