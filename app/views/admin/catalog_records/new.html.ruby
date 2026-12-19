output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Add player"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to players", admin_catalog_records_path(kind: "players"), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data" }
        html.h1(class: "page-title") { "Add player" }
        html.p { "Create an unassigned player, then explain the saved addition." }
      end
    end
    if @error
      html.p(role: "alert") { @error }
    end
    html.section(class: "round-panel") do
      concat(form_with url: admin_catalog_records_path(kind: "players"), method: :post, class: "people-actions catalog-form" do |form|
        concat form.hidden_field :request_key, value: @request_key
        html.div do
          concat form.label :entity_code, "Entity code"
          concat form.text_field :entity_code, value: params[:entity_code].is_a?(String) ? params[:entity_code] : nil, required: true, maxlength: 120, class: "account-input", placeholder: "PLAYER-JORDAN-REED-1998"
          html.p(class: "round-caption") { "A unique local seed code using letters, digits, underscores and hyphens. Keep this code when adding the player to seed sources." }
        end
        html.div do
          concat form.label :sport_id, "Sport"
          concat form.select :sport_id, options_from_collection_for_select(@sports, :id, :name, params[:sport_id].is_a?(String) ? params[:sport_id] : nil), { include_blank: "Unknown" }, class: "account-input"
        end
        concat render "fields"
        html.p(class: "round-caption") { "This creates profile data only. Team assignment, contracts, jersey numbers and game participation require separate records. Add this player to seed sources before a database rebuild." }
        html.div(class: "page-actions") do
          concat form.submit "Create player", class: "tool-button"
          concat link_to "Cancel", admin_catalog_records_path(kind: "players"), class: "tool-link"
        end
      end)
    end
  end
end
