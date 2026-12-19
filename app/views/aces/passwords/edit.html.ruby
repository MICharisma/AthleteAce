output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "New password", "Choose a new password for your Athlete Ace account." do
    concat(form_for resource, as: resource_name, url: password_path(resource_name), html: { method: :put, class: "account-form" } do |form|
      concat render "aces/shared/error_messages", resource: resource
      concat form.hidden_field :reset_password_token
      concat account_field form, :password, type: :password, label: "New password", autofocus: true, autocomplete: "new-password", required: true, hint: account_password_hint
      concat account_field form, :password_confirmation, type: :password, label: "Confirm new password", autocomplete: "new-password", required: true
      concat form.submit "Change my password", class: "game-button"
    end)
    concat render "aces/shared/links"
  end)
end
