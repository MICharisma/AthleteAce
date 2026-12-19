output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Sign in", "Save your ratings and pick up where you left off." do
    concat render "aces/shared/google"
    concat rizz_sign_in_button
    concat(form_for resource, as: resource_name, url: session_path(resource_name), html: { class: "account-form" } do |form|
      concat account_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      concat account_field form, :password, type: :password, autocomplete: "current-password", required: true
      html.div(class: "account-options") do
        if devise_mapping.rememberable?
          html.label(class: "account-remember") do
            concat form.check_box :remember_me
            html.span { "Remember me" }
          end
        end
        concat link_to "Forgot your password?", new_password_path(resource_name) if devise_mapping.recoverable?
      end
      concat form.submit "Sign in", class: "game-button"
    end)
    concat render "aces/shared/links"
  end)
end
