class Navigation::AccountMenu < ApplicationComponent
  register_output_helper :ace_identity

  def initialize(ace, theme:)
    @ace = ace
    @theme = theme
  end

  def view_template
    dialog(id: "shell-account", class: "shell-account-dialog", aria: { labelledby: "shell-account-title" },
      data: { shell_target: "account", action: "close->shell#closed click->shell#backdrop" }) do
      heading
      account_links if @ace
      theme_choices
    end
    div(id: "theme-status", role: "status")
  end

  private

  def heading
    div(class: "shell-account-heading") do
      h2(id: "shell-account-title") { @ace ? "Your account" : "Appearance" }
      button(type: "button", class: "shell-account-close", aria: { label: "Close account menu" }, data: { action: "shell#close" }) { icon "x", size: 20 }
    end
  end

  def account_links
    ace_identity @ace
    p(class: "shell-account-since") { "Fan since #{@ace.created_at.year}" }
    nav(class: "shell-account-links", aria: { label: "Your account" }) do
      link_to "Profile", profile_path
      link_to "Shared space", shared_space_path
      link_to "My ratings", ratings_path
      link_to "Saved", engagements.engagements_path
      link_to "Settings", edit_ace_registration_path
      link_to "Posting status", posting_status_path
      link_to "Begin Quest", random_quests_path
      button_to "Sign Out", destroy_ace_session_path, method: :delete, class: "shell-sign-out", form: { data: { turbo: false } }
    end
  end

  def theme_choices
    section(class: "shell-theme", aria: { labelledby: "shell-theme-title" }) do
      h3(id: "shell-theme-title") { "Theme" }
      div(class: "shell-theme-options") do
        Ace::THEMES.each do |theme|
          button_to theme.titleize, theme_preference_path, method: :patch, name: "theme", value: theme,
            class: "shell-theme-choice", aria: { pressed: @theme == theme }, data: { theme_target: "choice" }
        end
      end
    end
  end
end
