email = resource.pending_reconfirmation? ? resource.unconfirmed_email : resource.email

output_buffer << Accounts::Access.new("Confirm your email", "We’ll send you a fresh link to confirm your Athlete Ace account.").render_in(self) do |page|
  page.email_instructions confirmation_path(resource_name), "Resend confirmation", value: email
  page.help_links
end
