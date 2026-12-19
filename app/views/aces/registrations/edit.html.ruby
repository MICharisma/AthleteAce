output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Account settings", "Manage your email, password, and account closure." do
    concat ace_identity resource
    concat(form_for resource, as: resource_name, url: registration_path(resource_name), html: { method: :put, class: "account-form" } do |form|
      concat render "aces/shared/error_messages", resource: resource
      concat account_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      if devise_mapping.confirmable? && resource.pending_reconfirmation?
        html.p(class: "account-hint", role: "status") do
          html.plain "Currently waiting confirmation for: "
          concat resource.unconfirmed_email
        end
      end
      concat account_field form, :password, type: :password, label: "New password", autocomplete: "new-password", hint: [ "Leave blank to keep your current password.", account_password_hint ].compact.join(" ")
      concat account_field form, :password_confirmation, type: :password, label: "Confirm new password", autocomplete: "new-password"
      concat account_field form, :current_password, type: :password, label: "Current password", autocomplete: "current-password", required: true, hint: "Required to save changes to your email or password."
      concat form.submit "Save account settings", class: "game-button"
    end)
    html.section(class: "account-danger", "aria-labelledby": "account-danger-title") do
      html.h2(id: "account-danger-title", class: "account-danger-title") { "Close account" }
      html.p(class: "account-description") { "Permanently close your Athlete Ace account. Accounts with financial records cannot be closed here." }
      concat button_to "Cancel my account", registration_path(resource_name), method: :delete, class: "account-danger-button", data: { turbo_confirm: "Are you sure you want to permanently close your account?" }
    end
    html.nav(class: "account-links", "aria-label": "Account navigation") do
      concat link_to "View profile", profile_path
      concat link_to "Edit profile", edit_profile_path
    end
  end)
end
