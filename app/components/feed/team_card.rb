class Feed::TeamCard < ApplicationComponent
  register_output_helper :record_identity

  def initialize(team, following:, affinity:)
    @team, @following, @affinity = team, following, affinity
  end

  def view_template
    article(class: "feed-team-card", aria: { label: @team.name }) do
      record_identity @team
      p(class: "round-caption") { @team.league.name }
      div(class: "profile-chips") do
        span { "Following" } if @following
        span { "High Affinity" } if @affinity
      end
      link_to "Practice team", new_game_round_path(team_id: @team.id), class: "tool-button", aria: { label: "Practice #{@team.name}" }
    end
  end
end
