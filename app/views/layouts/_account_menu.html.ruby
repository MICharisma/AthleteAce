output_buffer << Phlex::HTML.render_in(self) do |html|
  html.dialog(id: "shell-account", class: "shell-account-dialog", "data-shell-target": "account", "data-action": "close->shell#closed click->shell#backdrop", "aria-labelledby": "shell-account-title") do
    html.div(class: "shell-account-heading") do
      html.h2(id: "shell-account-title") { current_ace ? "Your account" : "Appearance" }
      html.button(type: "button", class: "shell-account-close", "aria-label": "Close account menu", "data-action": "shell#close") { icon "x", size: 20 }
    end
    if current_ace
      concat ace_identity current_ace
      html.p(class: "shell-account-since") do
        html.plain "Fan since "
        concat current_ace.created_at.year
      end
      html.nav(class: "shell-account-links", "aria-label": "Your account") do
        concat link_to "Profile", profile_path
        concat link_to "Shared space", shared_space_path
        concat link_to "My ratings", ratings_path
        concat link_to "Saved", engagements.engagements_path
        concat link_to "Settings", edit_ace_registration_path
        concat link_to "Posting status", posting_status_path
        concat link_to "Begin Quest", random_quests_path
        concat button_to "Sign Out", destroy_ace_session_path, method: :delete, class: "shell-sign-out", form: { data: { turbo: false } }
      end
    end
    html.section(class: "shell-theme", "aria-labelledby": "shell-theme-title") do
      html.h3(id: "shell-theme-title") { "Theme" }
      html.div(class: "shell-theme-options") do
        Ace::THEMES.each do |theme|
          concat button_to theme.titleize, theme_preference_path, method: :patch, params: { theme: theme }, class: "shell-theme-choice", aria: { pressed: current_theme == theme }
        end
      end
    end
  end
end
