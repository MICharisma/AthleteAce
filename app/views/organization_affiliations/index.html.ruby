output_buffer << Organizations::Directory.render_in(self) do |directory|
  directory.heading "Organization Affiliations", @organization_affiliations, "affiliation"
  directory.affiliation_cards @organization_affiliations
end
