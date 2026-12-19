output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Sports data"
  html.div(class: "moderation-page people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin" }
        html.h1(class: "page-title") { "Sports data" }
        html.p do
          concat pluralize @counts[:players], "player"
          html.plain " · "
          concat pluralize @counts[:teams], "team"
        end
      end
    end
    html.div(class: "page-actions") do
      concat link_to "Players", admin_catalog_records_path(kind: "players"), class: "tool-button", aria: { current: @directory.kind == "players" ? "page" : nil }
      concat link_to "Teams", admin_catalog_records_path(kind: "teams"), class: "tool-button", aria: { current: @directory.kind == "teams" ? "page" : nil }
      concat link_to "Correction history", admin_catalog_edits_path, class: "tool-link"
      concat link_to "Other sports data", browse_path(section: "sports", side: "admin"), class: "tool-link"
    end
    concat(form_with url: admin_catalog_records_path, method: :get, class: "people-filters" do |form|
      concat form.hidden_field :kind, value: @directory.kind
      html.div do
        concat form.label :q, "Search #{@directory.kind}"
        concat form.search_field :q, value: @directory.query, maxlength: 80, placeholder: "Name or entity code", class: "account-input"
      end
      html.div do
        concat form.label :league_id, "League"
        concat form.select :league_id, options_from_collection_for_select(@leagues, :id, :name, @directory.league_id), { include_blank: "All leagues" }, class: "account-input"
      end
      if @directory.kind == "players"
        html.div do
          concat form.label :team_id, "Team"
          concat form.select :team_id, options_from_collection_for_select(@teams, :id, :name, @directory.team_id), { include_blank: "All teams" }, class: "account-input"
        end
        html.div do
          concat form.label :number_on, "Number on date"
          concat form.date_field :number_on, value: @directory.number_on, class: "account-input"
        end
        html.div do
          concat form.label :position, "Position"
          concat form.text_field :position, value: @directory.position, maxlength: 100, class: "account-input", placeholder: "Exact position"
        end
        html.div do
          concat form.label :status, "Status"
          concat form.select :status, options_for_select([["All statuses", ""], ["Active", "active"], ["Inactive", "inactive"], ["Unknown", "unknown"]], @directory.status), {}, class: "account-input"
        end
        html.div do
          concat form.label :photo, "Photo"
          concat form.select :photo, options_for_select([["All players", ""], ["Has photo", "present"], ["Missing photo", "missing"]], @directory.photo), {}, class: "account-input"
        end
      end
      html.div do
        concat form.label :edited, "Corrections"
        concat form.select :edited, options_for_select([["All records", ""], ["Has edit history", "yes"]], @directory.edited), {}, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Filter sports data", class: "tool-button"
        concat link_to "Clear", admin_catalog_records_path(kind: @directory.kind), class: "tool-link"
      end
    end)
    html.div(class: "page-actions") do
      if @directory.kind == "players"
        concat link_to "Add player", new_admin_catalog_record_path(kind: "players"), class: "tool-button"
      end
      concat link_to t("admin.shots.index.title"), admin_shots_path, class: "tool-button"
      concat link_to "Games", admin_games_path, class: "tool-button"
      concat link_to "Competitions", admin_competitions_path, class: "tool-button"
      concat link_to "Export filtered CSV", admin_catalog_records_path(params.permit(:kind, :q, :league_id, :team_id, :position, :status, :photo, :edited).to_h.symbolize_keys.merge(format: :csv, number_on: @directory.number_on&.iso8601)), class: "tool-button", data: { turbo: false }
      html.p(class: "round-caption") { "All matching records, up to 10,000. Larger exports require narrower filters." }
    end
    if @directory.kind == "players"
      html.p(class: "round-caption") do
        html.plain "Assigned numbers on "
        concat @directory.number_on.iso8601
        html.plain " for each player's current profile team. This date does not change directory membership or establish a historical team assignment. Observed game and roster numbers appear in Player history."
      end
    end
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, "matching record"
      html.plain " · Sorted by name · Changes save immediately and appear in correction history."
    end
    concat(form_with url: admin_catalog_records_path(format: :csv), method: :get, data: { turbo: false, controller: "bulk-selection" } do |form|
      concat form.hidden_field :kind, value: @directory.kind, id: nil
      concat form.hidden_field :selection, value: "selected"
      params.permit(:q, :league_id, :team_id, :position, :status, :photo, :edited).each do |key, value|
        concat hidden_field_tag key, value, id: nil
      end
      if @directory.kind == "players"
        concat form.hidden_field :number_on, value: @directory.number_on.iso8601, id: nil
      end
      concat(selection_bar do
        concat form.submit "Export selected CSV", class: "tool-button", data: { bulk_selection_target: "submit" }
      end)
      html.p(class: "round-caption") { "Select up to 25 rows shown on this page. Selection resets when you change pages or filters. The export also applies the current filters." }
      html.div(class: "data-table") do
        html.table do
          html.thead do
            html.tr do
              html.th { @directory.kind.singularize.titleize }
              html.th { "League" }
              if @directory.kind == "players"
                html.th { "Team" }
                html.th { "Assigned number" }
                html.th { "Position" }
                html.th { "Status" }
                html.th { "Photo" }
              else
                html.th { "Division" }
                html.th { "Players" }
                html.th { "Colors" }
                html.th { "Stadium" }
              end
              html.th { "Corrections" }
            end
          end
          html.tbody do
            @records.each do |record|
              html.tr do
                html.td do
                  concat check_box_tag "selected_ids[]", record.id, false, id: "select_record_#{record.id}", aria: { label: "Select #{record.name}" }, data: { bulk_selection_target: "item", action: "change->bulk-selection#update" }
                  html.whitespace
                  concat link_to record.name, edit_admin_catalog_record_path(record, kind: @directory.kind)
                  html.p(class: "round-caption") do
                    concat record.entity_code.presence || "No entity code"
                    if record.is_a?(Team)
                      html.plain " · "
                      concat record.abbreviation
                    end
                  end
                end
                html.td { record.league&.name || "Unknown" }
                if record.is_a?(Player)
                  html.td { record.team&.name || "Unassigned" }
                  html.td { link_to @number_assignments[[record.id, record.team_id]]&.number || "Unknown", admin_player_history_path(record, tab: "numbers") }
                  html.td { record.current_position.presence || "Unknown" }
                  html.td { record.active.nil? ? "Unknown" : record.active? ? "Active" : "Inactive" }
                  html.td { record.captures.any? ? "Available" : "Missing" }
                else
                  html.td { record.division&.name || "Unassigned" }
                  html.td { number_with_delimiter record.player_count }
                  html.td { [record.primary_color, record.secondary_color].compact.join(" / ").presence || "Not set" }
                  html.td { record.stadium&.name || "Unassigned" }
                end
                html.td do
                  concat @edited_ids.include?(record.id) ? "Has edit history" : "No recorded edits"
                  html.p(class: "round-caption") do
                    html.plain "Updated "
                    concat l record.updated_at.to_date, format: :long
                  end
                end
              end
            end
          end
        end
      end
    end)
    if @records.empty?
      html.section(class: "round-panel") do
        html.h2 { "No matching records." }
        html.p { "Try another name or change the filters." }
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
