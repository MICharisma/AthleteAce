output_buffer << Accounts::Profile.new("Your profile", "Your public identity across Athlete Ace.").render_in(self) do |page|
  page.identity current_ace
end
output_buffer << ResultsFrame.render_in(self) do |frame|
  frame.render Accounts::Following.new(@follows, @pagy)
end
