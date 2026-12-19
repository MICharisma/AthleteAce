output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "New round"
  html.div(class: "round-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Your next rep" }
        html.h1(class: "page-title") { "New round" }
        html.p(class: "round-intro") { "Pick your game. Find your teams. Put names to memory." }
      end
      html.div(class: "round-tools") do
        concat render RollCallGuide.new
        concat render NitroKit::Button.new("Game history", href: strength_game_attempts_path)
      end
    end
    if @unfinished_rounds.any?
      html.section(class: "round-panel round-continue", aria: { labelledby: "continue-round-title" }) do
        html.h2(id: "continue-round-title", class: "profile-section-title") { "Pick up where you left off" }
        @unfinished_rounds.each do |round|
          html.div(class: "round-resume-row") do
            html.div do
              html.strong { GameRound::GAMES.fetch(round.game_type) }
              html.p(class: "round-caption") { round.scope_label }
              html.p(class: "round-caption") { "#{round.stats[:answered]} of #{round.length} answered · #{round.paused? ? 'Paused' : 'Saved'} #{time_ago_in_words(round.updated_at)} ago" }
            end
            concat link_to "Continue", game_round_path(round), class: "tool-button"
          end
        end
      end
    end
    concat(turbo_frame_tag "round_setup", data: { analytics_frame: "round_setup" } do
      concat render "setup"
    end)
  end
end
