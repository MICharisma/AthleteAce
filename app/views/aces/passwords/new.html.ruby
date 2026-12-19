output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Reset password", "Enter your email and we’ll send you a link to choose a new password." do
    concat(form_for resource, as: resource_name, url: password_path(resource_name), html: { method: :post, class: "account-form" } do |form|
      concat render "aces/shared/error_messages", resource: resource
      concat account_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      concat form.submit "Send reset instructions", class: "game-button"
    end)
    concat render "aces/shared/links"
  end)
end
