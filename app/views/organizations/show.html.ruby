content_for :title, @organization.name

output_buffer << Organizations::Profile.new(@organization).render_in(self) do |profile|
  profile.overview
  profile.render StaffTenures::List.new(@staff_tenures)
  profile.teams_and_affiliations do
    profile.current_teams @current_teams
    profile.affiliation_history @affiliations
  end
end
