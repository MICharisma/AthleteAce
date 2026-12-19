google_signup = session["devise.google_identity"].present?

output_buffer << Accounts::Registration.new("Join the Aces", "Create your account to rate players and track your practice.").render_in(self) do |page|
  page.google_account google_signup
  page.sign_up registration_path(resource_name), google: google_signup
  page.help_links
end
