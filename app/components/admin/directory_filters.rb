class Admin::DirectoryFilters < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :options_for_select
  register_value_helper :options_from_collection_for_select

  def initialize(directory, url, submit:, clear: url)
    @directory = directory
    @url = url
    @submit = submit
    @clear = clear
  end

  def view_template
    form_with url: @url, method: :get, class: "people-filters" do |form|
      @form = form
      yield self
      div(class: "page-actions") do
        form.submit @submit, class: "tool-button"
        link_to "Clear", @clear, class: "tool-link"
      end
    end
  end

  def search(label, placeholder: "Name or entity code")
    field :q, label do
      @form.search_field :q, value: @directory.query, maxlength: 80, placeholder: placeholder, class: "account-input"
    end
  end

  def participants(seasons, teams)
    records :season_id, "Participating season", seasons, "All seasons"
    records :team_id, "Participating team", teams, "All teams"
  end

  def records(key, label, records, blank)
    choices = options_from_collection_for_select(records, :id, :name, @directory.public_send(key))
    field(key, label) { @form.select key, choices, { include_blank: blank }, class: "account-input" }
  end

  def choices(key, label, options, blank: nil)
    choices = options_for_select(options, @directory.public_send(key))
    field(key, label) { @form.select key, choices, { include_blank: blank }.compact, class: "account-input" }
  end

  def date_field(key, label)
    field(key, label) { @form.date_field key, value: @directory.public_send(key), class: "account-input" }
  end

  def catalog(leagues, teams)
    @form.hidden_field :kind, value: @directory.kind
    search "Search #{@directory.kind}"
    records :league_id, "League", leagues, "All leagues"
    player_filters teams if @directory.kind == "players"
    choices :edited, "Corrections", [["All records", ""], ["Has edit history", "yes"]]
  end

  private

  def field(key, label)
    div do
      @form.label key, label
      yield
    end
  end

  def player_filters(teams)
    records :team_id, "Team", teams, "All teams"
    date_field :number_on, "Number on date"
    field :position, "Position" do
      @form.text_field :position, value: @directory.position, maxlength: 100, class: "account-input", placeholder: "Exact position"
    end
    choices :status, "Status", [["All statuses", ""], ["Active", "active"], ["Inactive", "inactive"], ["Unknown", "unknown"]]
    choices :photo, "Photo", [["All players", ""], ["Has photo", "present"], ["Missing photo", "missing"]]
  end
end
