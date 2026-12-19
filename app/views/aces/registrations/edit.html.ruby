account_url = registration_path(resource_name)

output_buffer << Accounts::Registration.new("Account settings", "Manage your email, password, and account closure.").render_in(self) do |page|
  page.ace_identity resource
  page.settings account_url
  page.close_account account_url
  page.profile_links
end
