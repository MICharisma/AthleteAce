output_buffer << Organizations::Affiliation.new(@organization_affiliation).render_in(self) do |page|
  page.overview
  page.columns do
    page.affiliation_details
    page.team_context
  end
end
