# frozen_string_literal: true

class Accounts::Profile < Accounts::Page
  include Phlex::Rails::Helpers::FormWith

  def identity(ace)
    ace_identity ace
    p(class: "account-hint") { "Fan since #{ace.created_at.year}" }
    div(class: "account-links") do
      link_to "Edit profile", edit_profile_path
      link_to "Account settings", edit_ace_registration_path
    end
  end

  def editor(ace)
    ace_identity ace
    form_with model: ace, url: profile_path, class: "account-form" do |form|
      errors_for ace
      if ace.username_in_database.blank?
        handle_field form
      else
        p(class: "account-hint") { "Your handle #{ace.handle} stays fixed." }
      end
      display_name_field form
      time_zone form
      avatar_colors form
      form.submit "Save profile", class: "game-button"
    end
  end

  private

  def time_zone(form)
    form.label :time_zone, "Time zone for daily streaks"
    form.time_zone_select :time_zone, ActiveSupport::TimeZone.us_zones,
      { include_blank: "Use application time zone" }, { class: "account-input min-w-0 max-w-full" }
  end

  def avatar_colors(form)
    fieldset(class: "avatar-colors") do
      legend { "Avatar color" }
      Ace::AVATAR_COLORS.each do |name, color|
        label(class: "avatar-color") do
          form.radio_button :avatar_color, color
          span(class: "avatar-swatch", style: "background-color: #{color}")
          plain name
        end
      end
    end
  end
end
