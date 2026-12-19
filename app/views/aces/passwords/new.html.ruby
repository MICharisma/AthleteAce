output_buffer << Accounts::Access.new("Reset password", "Enter your email and we’ll send you a link to choose a new password.").render_in(self) do |page|
  page.email_instructions password_path(resource_name), "Send reset instructions"
  page.help_links
end
