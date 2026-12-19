output_buffer << Organizations::Directory.render_in(self) do |directory|
  directory.heading "Organizations", @organizations, "organization"
  directory.organization_cards @organizations
end
