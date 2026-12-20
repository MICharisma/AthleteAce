content_for :title, "Sports data · Games"

output_buffer << Admin::DirectoryPage.new(@directory).render_in(self) do |page|
  page.link_to "Back to sports data", admin_catalog_records_path, class: "tool-link"
  page.link_to "Competitions", admin_competitions_path, class: "tool-link"
  page.heading "Games", eyebrow: "Admin · Sports data" do
    page.p { "Inspect schedules and recorded participation." }
  end

  page.render ResultsFrame.new do
    page.filters admin_games_path, submit: "Filter games" do |filters|
      filters.search "Search games"
      filters.records :competition_id, "Competition", @competitions, "All competitions"
      filters.participants @seasons, @teams
      filters.date_field :from, "From date"
      filters.date_field :to, "Through date"
      filters.choices :participation, "Appearances", [["All games", ""], ["Recorded appearances", "recorded"], ["No recorded appearances", "missing"]]
    end

    page.results @games, @pagy, "game", "Newest dated games first. No recorded appearances does not establish that nobody played." do
      page.render Admin::GamesTable.new(@games, @appearance_counts)
    end
  end
end
