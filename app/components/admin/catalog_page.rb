class Admin::CatalogPage < Admin::DirectoryPage
  include Phlex::Rails::Helpers::FormWith

  register_output_helper :hidden_field_tag
  register_output_helper :selection_bar

  FILTERS = %i[q league_id team_id position status photo edited].freeze

  def tabs
    div(class: "page-actions") do
      %w[players teams].each do |kind|
        link_to kind.capitalize, admin_catalog_records_path(kind: kind), class: "tool-button", aria: { current: ("page" if @directory.kind == kind) }
      end
      link_to "Correction history", admin_catalog_edits_path, class: "tool-link"
      link_to "Other sports data", browse_path(section: "sports", side: "admin"), class: "tool-link"
    end
  end

  def tools
    div(class: "page-actions") do
      link_to "Add player", new_admin_catalog_record_path(kind: "players"), class: "tool-button" if @directory.kind == "players"
      link_to t("admin.shots.index.title"), admin_shots_path, class: "tool-button"
      link_to "Games", admin_games_path, class: "tool-button"
      link_to "Competitions", admin_competitions_path, class: "tool-button"
      link_to "Export filtered CSV", export_path, class: "tool-button", data: { turbo: false }
      p(class: "round-caption") { "All matching records, up to 10,000. Larger exports require narrower filters." }
    end
  end

  def number_note
    p(class: "round-caption") do
      plain "Assigned numbers on #{@directory.number_on.iso8601} for each player's current profile team. This date does not change directory membership or establish a historical team assignment. Observed game and roster numbers appear in Player history."
    end
  end

  def export_selection
    form_with url: admin_catalog_records_path(format: :csv), method: :get, data: { turbo: false, controller: "bulk-selection" } do |form|
      form.hidden_field :kind, value: @directory.kind, id: nil
      form.hidden_field :selection, value: "selected"
      view_context.params.permit(*FILTERS).each { |key, value| hidden_field_tag key, value, id: nil }
      form.hidden_field :number_on, value: @directory.number_on.iso8601, id: nil if @directory.kind == "players"
      selection_bar do
        form.submit "Export selected CSV", class: "tool-button", data: { bulk_selection_target: "submit" }
      end
      p(class: "round-caption") { "Select up to 25 rows shown on this page. Selection resets when you change pages or filters. The export also applies the current filters." }
      yield
    end
  end

  private

  def export_path
    options = view_context.params.permit(:kind, *FILTERS).to_h.symbolize_keys
    admin_catalog_records_path(**options, format: :csv, number_on: @directory.number_on&.iso8601)
  end
end
