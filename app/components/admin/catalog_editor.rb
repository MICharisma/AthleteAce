# frozen_string_literal: true

class Admin::CatalogEditor < Admin::Page
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :options_from_collection_for_select

  def initialize(kind, request_key)
    @kind = kind
    @request_key = request_key
  end

  def add_player(error)
    link_to "Back to players", admin_catalog_records_path(kind: "players"), class: "tool-link"
    heading "Add player", eyebrow: "Admin · Sports data" do
      p { "Create an unassigned player, then explain the saved addition." }
    end
    p(role: "alert") { error } if error
  end

  def edit_record(record, error)
    link_to "Back to #{@kind}", admin_catalog_records_path(kind: @kind), class: "tool-link"
    heading "Edit #{record.name}", eyebrow: "Admin · Sports data" do
      p { "#{record.entity_code.presence || 'No entity code'} · #{record.league&.name || 'League unknown'}" }
    end
    link_to "Player history", admin_player_history_path(record), class: "tool-button" if @kind == "players"
    if error
      div(role: "alert", class: "round-panel") do
        p { error }
        link_to "Reload current record", edit_admin_catalog_record_path(record, kind: @kind), class: "tool-link"
      end
    end
  end

  def create_player(sports, params)
    editor admin_catalog_records_path(kind: "players"), method: :post, submit: "Create player" do |form|
      form.hidden_field :request_key, value: @request_key
      div do
        form.label :entity_code, "Entity code"
        form.text_field :entity_code, value: params[:entity_code].is_a?(String) ? params[:entity_code] : nil, required: true, maxlength: 120, class: "account-input", placeholder: "PLAYER-JORDAN-REED-1998"
        p(class: "round-caption") { "A unique local seed code using letters, digits, underscores and hyphens. Keep this code when adding the player to seed sources." }
      end
      div do
        form.label :sport_id, "Sport"
        form.select :sport_id, options_from_collection_for_select(sports, :id, :name, params[:sport_id].is_a?(String) ? params[:sport_id] : nil), { include_blank: "Unknown" }, class: "account-input"
      end
      yield
      p(class: "round-caption") { "This creates profile data only. Team assignment, contracts, jersey numbers and game participation require separate records. Add this player to seed sources before a database rebuild." }
    end
  end

  def save_changes(record, version)
    editor admin_catalog_record_path(record, kind: @kind), method: :patch, submit: "Save changes" do |form|
      form.hidden_field :version, value: version
      form.hidden_field :request_key, value: @request_key
      yield
      p(class: "round-caption") { "Save first, then add a reason to the recorded change. Corrections need to be copied into seed sources before a rebuild." }
    end
  end

  def recent_corrections(edits)
    render RoundPanel.new("Recent corrections") do
      p { "No recorded edits." } if edits.empty?
      render Admin::CorrectionList.new(edits, compact: true)
      link_to "All correction history", admin_catalog_edits_path, class: "tool-link"
    end
  end

  private

  def editor(url, method:, submit:)
    section(class: "round-panel") do
      form_with url: url, method: method, class: "people-actions catalog-form" do |form|
        yield form
        div(class: "page-actions") do
          form.submit submit, class: "tool-button"
          link_to "Cancel", admin_catalog_records_path(kind: @kind), class: "tool-link"
        end
      end
    end
  end
end
