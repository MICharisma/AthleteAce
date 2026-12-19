title = current_ace.username? ? "Edit profile" : "Choose your handle"
description = "Your name and handle appear with your submissions. Your email stays in account settings."

output_buffer << Accounts::Profile.new(title, description).render_in(self) do |page|
  page.editor @ace
end
