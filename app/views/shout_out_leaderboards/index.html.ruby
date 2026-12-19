output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Most shouted"
  concat(browse_header "Most shouted", eyebrow: "Feed" do
    concat link_to "Back to Feed", feed_path, class: "tool-button"
  end)
  html.p(class: "round-intro") do
    concat @leaderboard.week
    html.plain " to "
    concat @leaderboard.week + 6
    html.plain " · Monday to Sunday · UTC"
  end
  html.p { "Live shout-outs approved during this week. Each post counts once; bids and reactions do not affect these standings." }
  html.nav(class: "history-tabs", "aria-label": "Leaderboard targets") do
    %w[players teams].each do |kind|
      concat link_to kind.titleize, url_for(kind: kind, page: nil), aria: { current: @leaderboard.kind == kind ? "page" : nil }
    end
  end
  concat(form_with url: shout_out_leaderboard_path, method: :get, class: "feed-team-filters leaderboard-filters" do |form|
    concat form.hidden_field :kind, value: @leaderboard.kind
    html.div do
      concat form.label :week, "Week containing"
      concat form.date_field :week, value: @leaderboard.week.iso8601, class: "account-input"
    end
    html.div do
      concat form.label :sport_id, "Sport"
      concat form.collection_select :sport_id, @sports, :id, :name, { include_blank: "All sports", selected: @sport&.id }
    end
    html.div do
      concat form.label :league_id, "League"
      concat form.collection_select :league_id, @leagues, :id, :name, { include_blank: "All leagues", selected: @league&.id }
    end
    concat form.submit "Apply filters", class: "tool-button"
    if @sport || @league
      concat link_to "Clear filters", shout_out_leaderboard_path(kind: @leaderboard.kind, week: @leaderboard.week.iso8601), class: "tool-link"
    end
  end)
  html.div(class: "page-actions") do
    concat link_to "Previous week", url_for(week: (@leaderboard.week - 7).iso8601, page: nil), class: "tool-button"
    if @leaderboard.next_week
      concat link_to "Next week", url_for(week: @leaderboard.next_week.iso8601, page: nil), class: "tool-button"
    end
    concat link_to "This week", url_for(week: nil, page: nil), class: "tool-link"
  end
  html.section(class: "round-panel", "aria-label": "Weekly standings") do
    if @rows.empty?
      html.h2 { "No live shout-outs for this week." }
      html.p { "Try another week or clear the filters." }
    end
    html.ol(class: "leaderboard-rows", start: (@rows.first&.fetch(:rank) || 1).to_s) do
      @rows.each do |row|
        target = @targets[row.fetch(:id)]
        next unless target
        html.li do
          html.span(class: "leaderboard-rank") { row.fetch(:rank) }
          concat record_identity target
          html.div do
            html.strong { pluralize row.fetch(:count), "shout-out" }
            html.p(class: "round-caption") { row[:movement].nil? ? "New" : (row[:movement].zero? ? "Same rank" : "#{row[:movement].positive? ? 'Up' : 'Down'} #{row[:movement].abs}") }
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
  if @top_post
    html.details(class: "round-panel") do
      html.summary do
        html.plain "Top shout-out for "
        concat @top_post.target_name
      end
      html.p(class: "round-caption") { "Selected using the Feed's weighted bid order." }
      concat render "shout_outs/card", post: @top_post
    end
  end
end
