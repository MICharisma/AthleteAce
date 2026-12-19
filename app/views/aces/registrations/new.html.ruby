output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Join the Aces", "Create your account to rate players and track your practice." do
    google_signup = session["devise.google_identity"].present?
    if google_signup
      html.p(class: "account-hint") { "Your Google email is verified. Choose your handle and display name to finish signing up." }
      concat link_to "Use another account", cancel_ace_registration_path, class: "account-hint"
    else
      concat render "aces/shared/google"
    end
    concat(form_for resource, as: resource_name, url: registration_path(resource_name), html: { class: "account-form" } do |form|
      concat render "aces/shared/error_messages", resource: resource
      concat account_field form, :username, type: :text, label: "Handle", autofocus: true, autocomplete: "username", required: true, minlength: 3, maxlength: 24, pattern: "[A-Za-z0-9_]{3,24}", hint: "3–24 letters, numbers, or underscores. Your handle stays fixed."
      concat account_field form, :display_name, type: :text, label: "Display name", autocomplete: "nickname", required: true, maxlength: 60
      concat account_field form, :email, type: :email, autocomplete: "email", required: true, readonly: google_signup
      unless google_signup
        concat account_field form, :password, type: :password, autocomplete: "new-password", required: true, hint: account_password_hint
        concat account_field form, :password_confirmation, type: :password, label: "Confirm password", autocomplete: "new-password", required: true
      end
      concat form.submit "Sign up", class: "game-button"
    end)
    concat render "aces/shared/links"
  end)
end
