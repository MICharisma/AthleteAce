output_buffer << Accounts::Access.new("New password", "Choose a new password for your Athlete Ace account.").render_in(self) do |page|
  page.reset_password password_path(resource_name)
  page.help_links
end
