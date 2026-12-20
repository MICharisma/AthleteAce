content_for :title, contest_display_name(@game)

output_buffer << Admin::GamePage.new(@game).render_in(self) do |page|
  page.overview
  page.participants @contestants, @memberships
  page.render ResultsFrame.new do
    page.tabs @tab
    if @tab == "rosters"
      page.rosters @rosters
      page.roster_entries @entries, @pagy
    else
      page.appearances @entries, @pagy
    end
  end
end
