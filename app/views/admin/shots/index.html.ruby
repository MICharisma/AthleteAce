output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "moderation-page people-page") do
    concat browse_header(t(".title"), eyebrow: "Admin") { link_to(t(".sports_data"), admin_catalog_records_path, class: "tool-link") }
    concat(form_with model: [:admin, @shot], class: "round-panel" do |form|
      html.p(role: "alert") { @shot.errors.full_messages.to_sentence } if @shot.errors.any?
      concat form.label :image, t(".image")
      concat form.file_field :image, required: true, accept: Shot::IMAGE_TYPES.join(",")
      concat form.label :tags, t(".tags")
      concat form.text_field :tags, value: @shot.tags.join(", "), class: "account-input"
      concat form.submit t(".upload"), class: "tool-button"
    end)
    concat(form_with url: admin_shots_path, method: :get, class: "people-filters" do |form|
      concat form.label :tag, t(".tag")
      concat form.search_field :tag, value: @tag, class: "account-input"
      concat form.check_box :unassigned, checked: params[:unassigned] == "1"
      concat form.label :unassigned, t(".unassigned")
      concat form.submit t(".filter"), class: "tool-button"
    end)
    html.div(class: "shot-library") do
      @shots.each do |shot|
        concat(link_to edit_admin_shot_path(shot), class: "round-panel" do
          concat image_tag shot.url, alt: t(".edit_shot"), loading: "lazy"
          html.span { shot.tags.join(", ") } if shot.tags.any?
        end)
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
