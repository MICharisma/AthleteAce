content_for :title, contest_display_name(@competition)

output_buffer << Admin::CompetitionPage.new(@competition).render_in(self) do |page|
  page.overview
  page.context_panel entrants: @entrant_count, games: @game_count, titles: @title_count
  page.format_rules
  page.render ResultsFrame.new do
    page.tabs @tab
    if @tab == "titles"
      page.title_awards @records, @pagy
    else
      page.entrants @records, @pagy
    end
  end
end
