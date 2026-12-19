class Admin::CatalogTable < ApplicationComponent
  register_output_helper :check_box_tag
  register_value_helper :number_with_delimiter
  register_value_helper :l

  def initialize(records, kind:, edited_ids:, numbers:)
    @records = records
    @kind = kind
    @edited_ids = edited_ids
    @numbers = numbers
  end

  def view_template
    render Admin::DataTable.new(@kind.singularize.titleize, "League", *columns, "Corrections") do
      @records.each do |record|
        tr do
          identity record
          td { record.league&.name || "Unknown" }
          record.is_a?(Player) ? player_cells(record) : team_cells(record)
          corrections record
        end
      end
    end
  end

  private

  def columns
    if @kind == "players"
      [ "Team", "Assigned number", "Position", "Status", "Photo" ]
    else
      [ "Division", "Players", "Colors", "Stadium" ]
    end
  end

  def identity(record)
    td do
      check_box_tag "selected_ids[]", record.id, false, id: "select_record_#{record.id}", aria: { label: "Select #{record.name}" },
        data: { bulk_selection_target: "item", action: "change->bulk-selection#update" }
      whitespace
      link_to record.name, edit_admin_catalog_record_path(record, kind: @kind)
      p(class: "round-caption") do
        plain record.entity_code.presence || "No entity code"
        plain " · #{record.abbreviation}" if record.is_a?(Team)
      end
    end
  end

  def player_cells(player)
    td { player.team&.name || "Unassigned" }
    td { link_to @numbers[[ player.id, player.team_id ]]&.number || "Unknown", admin_player_history_path(player, tab: "numbers") }
    td { player.current_position.presence || "Unknown" }
    td { player.active.nil? ? "Unknown" : player.active? ? "Active" : "Inactive" }
    td { player.captures.any? ? "Available" : "Missing" }
  end

  def team_cells(team)
    td { team.division&.name || "Unassigned" }
    td { number_with_delimiter team.player_count }
    td { [ team.primary_color, team.secondary_color ].compact.join(" / ").presence || "Not set" }
    td { team.stadium&.name || "Unassigned" }
  end

  def corrections(record)
    td do
      plain @edited_ids.include?(record.id) ? "Has edit history" : "No recorded edits"
      p(class: "round-caption") { "Updated #{l record.updated_at.to_date, format: :long}" }
    end
  end
end
