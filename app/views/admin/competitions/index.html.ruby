content_for :title, "Sports data · Competitions"

output_buffer << Admin::DirectoryPage.new(@directory).render_in(self) do |page|
  page.div(class: "page-actions") do
    page.link_to "Back to sports data", admin_catalog_records_path, class: "tool-link"
    page.link_to "Games", admin_games_path, class: "tool-link"
  end
  page.heading "Competitions", eyebrow: "Admin · Sports data" do
    page.p { "Inspect regular seasons, playoffs, cups, and recorded titles." }
  end

  page.render ResultsFrame.new do
    page.filters admin_competitions_path, submit: "Filter competitions" do |filters|
      filters.search "Search competitions"
      filters.choices :kind, "Kind", @kinds.map { |kind| [kind.humanize, kind] }, blank: "All kinds"
      filters.participants @seasons, @teams
      filters.choices :titles, "Titles", [["All competitions", ""], ["Recorded awards", "awarded"], ["No recorded awards", "none"]]
    end

    page.results @competitions, @pagy, "competition", "Newest dated competitions first. Counts describe recorded data." do
      page.render Admin::CompetitionsTable.new(@competitions, entrants: @entrant_counts, games: @game_counts, titles: @title_counts)
    end
  end
end
