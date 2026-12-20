output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Athlete Name Training"
  html.header(class: "training-header") do
    html.p(class: "eyebrow") { "Play" }
    html.h1(class: "page-title") { "Strength Training" }
    html.p(class: "training-intro") { "Choose a training method below to improve your ability to recognize and recall athlete names." }
  end
  html.render ResultsFrame.new do
    html.div(class: "training-grid") do
      [
          ["Multiple Choice", "Test your knowledge with multiple choice questions about athletes.", "target", strength_multiple_choice_path],
          ["Phased Repetition", "Learn names through spaced repetition for better long-term retention.", "repeat", strength_phased_repetition_path(team_id: @team_id, sport_id: @sport_id, league_id: @league_id, include_inactive: @include_inactive)],
          ["Image Recognition", "Match athlete faces with their names to build visual recognition.", "photo", strength_images_path],
          ["Name Ciphers", "Decode scrambled athlete names to strengthen your recall.", "search", strength_ciphers_path],
          ["Team Match", "Match players to their correct teams to build your team knowledge.", "shield", strength_team_match_path(team_id: @team_id, sport_id: @sport_id, league_id: @league_id, include_inactive: @include_inactive)]
        ].each do |title, description, glyph, path|
        concat(link_to path, class: "training-card #{title == 'Team Match' ? 'training-card-featured' : ''}" do
          html.div(class: "training-card-icon") do
            concat icon glyph, size: 32
            concat icon "arrow-up-right", size: 24
          end
          html.h2(class: "training-card-title") { title }
          html.p(class: "training-card-description") { description }
        end)
      end
    end
    html.div(class: "training-filters") do
      html.h2(class: "") { "Filter Your Training" }
      concat(form_with url: strength_path, method: :get, class: "space-y-4", data: { controller: "autosubmit", action: "change->autosubmit#submit" } do |f|
        html.div(class: "grid grid-cols-1 md:grid-cols-3 gap-4") do
          html.div do
            concat f.label :sport_id, "Sport", class: "block text-sm font-medium text-ink-2 mb-1"
            concat f.collection_select :sport_id, @sports, :id, :name,
              { include_blank: "All Sports", selected: @sport_id },
              class: "training-select"
          end
          html.div do
            concat f.label :league_id, "League", class: "block text-sm font-medium text-ink-2 mb-1"
            concat f.collection_select :league_id, @leagues, :id, :name,
              { include_blank: "All Leagues", selected: @league_id },
              class: "training-select"
          end
          html.div do
            concat f.label :team_id, "Team", class: "block text-sm font-medium text-ink-2 mb-1"
            concat f.collection_select :team_id, @teams, :id, :name,
              { include_blank: "All Teams", selected: @team_id },
              class: "training-select"
          end
        end
        html.div(class: "flex items-center") do
          concat f.check_box :include_inactive,
            {
              class: "h-4 w-4 rounded border-gray-300 text-blue-600 focus:ring-blue-500",
              checked: @include_inactive == "true"
            },
            "true", "false"
          concat f.label :include_inactive, "Include inactive players", class: "ml-2 block text-sm text-ink-2"
        end
      end)
    end
  end
  html.div(class: "training-explainer") do
    html.h2(class: "text-2xl font-bold text-ink mb-2") { "Why Train Your Name Recognition?" }
    html.p(class: "text-ink-2 mb-4") { "Recognizing athletes by name enhances your enjoyment of sports and deepens your connection to the games you love. Regular practice helps you:" }
    html.ul(class: "list-disc pl-5 text-ink-2 space-y-2") do
      html.li { "Follow games more easily when commentators mention players" }
      html.li { "Engage in more meaningful conversations with other fans" }
      html.li { "Appreciate player achievements and career trajectories" }
      html.li { "Build a stronger connection to your favorite teams" }
    end
  end
end
