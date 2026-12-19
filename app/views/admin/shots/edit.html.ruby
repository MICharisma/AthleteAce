output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "moderation-page people-page") do
    concat browse_header(t(".title"), eyebrow: "Admin") { link_to(t(".library"), admin_shots_path, class: "tool-link") }
    html.div(class: "shot-preview") { image_tag(@shot.url, alt: t(".image")) }
    concat(form_with model: [:admin, @shot], class: "round-panel" do |form|
      html.p(role: "alert") { @shot.errors.full_messages.to_sentence } if @shot.errors.any?
      concat form.label :tags, t(".tags")
      concat form.text_field :tags, value: @shot.tags.join(", "), class: "account-input"
      concat form.submit t(".save_tags"), class: "tool-button"
    end)
    html.h2(class: "profile-section-title") { t(".players") }
    html.p(class: "round-caption") { t(".weight_hint") }
    @captures.each do |capture|
      html.div(class: "round-panel") do
        concat link_to capture.player.display_name, player_path(capture.player)
        concat(form_with model: [:admin, @shot, capture], namespace: capture.id do |form|
          concat form.label :weight, t(".weight")
          concat form.number_field :weight, min: 0, required: true, class: "account-input"
          concat form.submit t(".save_weight"), class: "tool-button"
        end)
        concat button_to t(".remove"), admin_shot_capture_path(@shot, capture), method: :delete, class: "tool-button"
      end
    end
    concat(form_with url: edit_admin_shot_path(@shot), method: :get, class: "people-filters" do |form|
      concat form.label :q, t(".find_player")
      concat form.search_field :q, value: @query, class: "account-input"
      concat form.submit t(".search"), class: "tool-button"
    end)
    if @players.any?
      concat(form_with model: [:admin, @shot, Capture.new], class: "round-panel" do |form|
        concat form.label :player_id, t(".player")
        concat form.collection_select :player_id, @players, :id, ->(player) { "#{player.display_name} (#{player.entity_code})" }, {}, class: "account-input"
        concat form.label :weight, t(".weight")
        concat form.number_field :weight, min: 0, required: true, class: "account-input"
        concat form.submit t(".add_player"), class: "tool-button"
      end)
    elsif @query.present?
      html.p { t(".no_players") }
    end
  end
end
