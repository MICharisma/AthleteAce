output_buffer << Accounts::Profile.new("Your profile", "Your public identity across Athlete Ace.").render_in(self) do |page|
  page.identity current_ace
end
output_buffer << Accounts::Following.new(@follows, @pagy).render_in(self)
