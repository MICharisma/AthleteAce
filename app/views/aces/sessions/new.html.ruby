output_buffer << Accounts::Access.new("Sign in", "Save your ratings and pick up where you left off.").render_in(self) do |page|
  page.providers
  page.sign_in session_path(resource_name), new_password_path(resource_name)
  page.help_links
end
