output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with model: @player_group, class: "round-panel" do |form|
    if @player_group.errors.any?
      html.div(role: "alert") do
        @player_group.errors.full_messages.each { |message| html.p { message } }
      end
    end
    html.div(class: "my-5") do
      concat form.label :name
      concat form.text_field :name, required: true, class: "account-input"
    end
    html.div(class: "my-5") do
      concat form.label :description
      concat form.text_area :description, rows: 3, class: "account-input"
    end
    html.div(class: "my-5") do
      concat form.label :player_ids, "Players"
      concat form.collection_select :player_ids, Player.by_name, :id, :name, {}, multiple: true, size: 14, class: "account-input"
      html.p(class: "round-caption") { "Select the members of this group. Inactive players may be included." }
    end
    concat form.submit class: "game-button"
  end)
end
