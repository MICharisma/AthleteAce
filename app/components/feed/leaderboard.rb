# frozen_string_literal: true

class Feed::Leaderboard < Feed::Page
  include Phlex::Rails::Helpers::FormWith
  register_output_helper :record_identity

  def initialize(leaderboard, sport:, league:)
    @leaderboard = leaderboard
    @sport = sport
    @league = league
  end

  def week
    p(class: "round-intro") { "#{@leaderboard.week} to #{@leaderboard.week + 6} · Monday to Sunday · UTC" }
    p { "Live shout-outs approved during this week. Each post counts once; bids and reactions do not affect these standings." }
    nav(class: "history-tabs", "aria-label": "Leaderboard targets") do
      %w[players teams].each do |kind|
        link_to kind.titleize, standings_path(kind: kind), aria: { current: @leaderboard.kind == kind ? "page" : nil }
      end
    end
  end

  def filters(sports, leagues)
    form_with url: shout_out_leaderboard_path, method: :get, class: "feed-team-filters leaderboard-filters" do |form|
      form.hidden_field :kind, value: @leaderboard.kind
      div do
        form.label :week, "Week containing"
        form.date_field :week, value: @leaderboard.week.iso8601, class: "account-input"
      end
      render Feed::SportFilters.new(form, sports, leagues, sport: @sport, league: @league)
      form.submit "Apply filters", class: "tool-button"
      if @sport || @league
        link_to "Clear filters", shout_out_leaderboard_path(kind: @leaderboard.kind, week: @leaderboard.week.iso8601), class: "tool-link"
      end
    end
  end

  def week_navigation
    div(class: "page-actions") do
      link_to "Previous week", standings_path(week: @leaderboard.week - 7), class: "tool-button"
      if @leaderboard.next_week
        link_to "Next week", standings_path(week: @leaderboard.next_week), class: "tool-button"
      end
      link_to "This week", standings_path(week: nil), class: "tool-link"
    end
  end

  def standings(rows, targets, pagy)
    section(class: "round-panel", aria: { label: "Weekly standings" }) do
      if rows.empty?
        h2 { "No live shout-outs for this week." }
        p { "Try another week or clear the filters." }
      end
      ol(class: "leaderboard-rows", start: (rows.first&.fetch(:rank) || 1).to_s) do
        rows.each do |row|
          target = targets[row.fetch(:id)]
          standing target, row if target
        end
      end
      pagination pagy
    end
  end

  def top_post(post)
    details(class: "round-panel") do
      summary { "Top shout-out for #{post.target_name}" }
      p(class: "round-caption") { "Selected using the Feed's weighted bid order." }
      post_card post
    end
  end

  private

  def standings_path(kind: @leaderboard.kind, week: @leaderboard.week)
    shout_out_leaderboard_path kind: kind, week: week&.iso8601, sport_id: @sport&.id, league_id: @league&.id
  end

  def standing(target, row)
    li do
      span(class: "leaderboard-rank") { row.fetch(:rank) }
      record_identity target
      div do
        strong { pluralize row.fetch(:count), "shout-out" }
        p(class: "round-caption") { movement row[:movement] }
      end
    end
  end

  def movement(change)
    return "New" if change.nil?
    return "Same rank" if change.zero?

    "#{change.positive? ? 'Up' : 'Down'} #{change.abs}"
  end
end
