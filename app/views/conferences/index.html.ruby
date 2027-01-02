output_buffer << Browse::Listing.new("Conferences").render_in(self) do |list|
  list.guess_the_division
  list.records "conferences", @conferences do |conference|
    list.display_name_with_lazy_logo conference
    list.display_name_with_lazy_logo conference.league
    list.association_links conference
    list.team_quiz conference
    list.team_logos conference.teams
  end
end
