output_buffer << Phlex::HTML.render_in(self) do |html|
  html.nav(class: "account-links", aria: { label: "Account help" }) do
    concat link_to "Sign in", new_session_path(resource_name) unless controller_name == "sessions"
    concat link_to "Create an account", new_registration_path(resource_name) if devise_mapping.registerable? && controller_name != "registrations"
    if devise_mapping.recoverable? && !%w[sessions passwords registrations].include?(controller_name)
      concat link_to "Forgot your password?", new_password_path(resource_name)
    end
    if devise_mapping.confirmable? && controller_name != "confirmations"
      concat link_to "Resend confirmation email", new_confirmation_path(resource_name)
    end
    if devise_mapping.lockable? && resource_class.unlock_strategy_enabled?(:email) && controller_name != "unlocks"
      concat link_to "Resend unlock instructions", new_unlock_path(resource_name)
    end
  end
end
