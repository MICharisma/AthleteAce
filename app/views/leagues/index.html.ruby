output_buffer << Browse::Listing.new("Leagues").render_in(self) do |list|
  list.guess_the_division
  list.league_sort_links
  list.records "leagues", @leagues do |league|
    list.display_name_with_lazy_logo league
    list.association_links league
    list.display_name_with_lazy_logo league.jurisdiction
    list.display_name_with_lazy_logo league.sport, logo_attribute: :icon_url
    list.team_quiz league
  end
end
