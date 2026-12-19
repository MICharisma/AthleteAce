output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card(current_ace.username? ? "Edit profile" : "Choose your handle", "Your name and handle appear with your submissions. Your email stays in account settings.") do
    concat ace_identity @ace
    concat(form_with model: @ace, url: profile_path, class: "account-form" do |form|
      concat render "aces/shared/error_messages", resource: @ace
      if @ace.username_in_database.blank?
        concat account_field form, :username, type: :text, label: "Handle", autofocus: true, autocomplete: "username", required: true, minlength: 3, maxlength: 24, pattern: "[A-Za-z0-9_]{3,24}", hint: "3–24 letters, numbers, or underscores. Your handle stays fixed."
      else
        html.p(class: "account-hint") do
          html.plain "Your handle "
          concat @ace.handle
          html.plain " stays fixed."
        end
      end
      concat account_field form, :display_name, type: :text, label: "Display name", autocomplete: "nickname", required: true, maxlength: 60
      concat form.label :time_zone, "Time zone for daily streaks"
      concat form.time_zone_select :time_zone, ActiveSupport::TimeZone.us_zones, {include_blank: "Use application time zone"}, {class: "account-input min-w-0 max-w-full"}
      html.fieldset(class: "avatar-colors") do
        html.legend { "Avatar color" }
        Ace::AVATAR_COLORS.each do |name, color|
          html.label(class: "avatar-color") do
            concat form.radio_button :avatar_color, color
            html.span(class: "avatar-swatch", style: "background-color: #{color}")
            concat name
          end
        end
      end
      concat form.submit "Save profile", class: "game-button"
    end)
  end)
end
