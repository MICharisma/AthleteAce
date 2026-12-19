output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Round complete"
  html.div(class: "round-page round-summary") do
    concat(turbo_frame_tag dom_id(@round), target: "_top" do
      html.header(class: "browse-header") do
        html.div do
          html.p(class: "eyebrow") { GameRound::GAMES.fetch(@round.game_type) }
          html.h1(class: "page-title") { "Round complete" }
          html.p(class: "round-intro") { @round.scope_label }
        end
        concat link_to "Game history", strength_game_attempts_path, class: "tool-button"
      end
      html.section(class: "round-panel round-scorecard", aria: { label: "Round results" }) do
        html.div do
          html.strong(class: "round-final-score") { "#{@stats[:correct]} / #{@round.length}" }
          html.p(class: "eyebrow") { "Correct answers" }
        end
        html.dl(class: "round-stats") do
          { "Accuracy" => "#{(@stats[:correct].fdiv(@round.length) * 100).round}%", "Best streak" => @stats[:best_streak], "Answer time" => round_duration(@stats[:elapsed_ms]), "Names newly known" => @round.newly_known_player_ids.size }.each do |label, value|
            html.div do
              html.dt { label }
              html.dd { value }
            end
          end
        end
      end
      if @learning_entries.any?
        concat render partial: "learning_progress", collection: @learning_entries, as: :entry
      elsif @group_overview
        html.section(class: "round-learning-progress", "aria-labelledby": "round-group-progress-title") do
          html.h2(id: "round-group-progress-title", class: "profile-section-title") { "Current group progress" }
          html.p(class: "round-caption") { "Your latest lifetime answers for current members. The round score above remains recorded." }
          concat render "player_groups/practice_card", overview: @group_overview
        end
      end
      if @round.scope["player_group_id"] && !@summary_group
        html.p(class: "round-caption") { "This group is no longer available. Your saved round results remain recorded." }
      end
      html.div(class: "round-summary-actions") do
        if @stats[:correct] < @round.length
          concat button_to "Drill misses", drill_game_round_path(@round), class: "game-button"
        end
        unless @round.scope["player_group_id"] && !@summary_group
          concat link_to "Play again", new_game_round_path(round_replay_params(@round)), class: "tool-button"
        end
        concat link_to "Choose another game", new_game_round_path, class: "tool-link"
      end
      html.section(class: "round-panel", aria: { labelledby: "round-results-title" }) do
        html.h2(id: "round-results-title", class: "profile-section-title") { "Every question, in order" }
        html.p(class: "round-caption") { "#{pluralize(@round.length - @stats[:correct], 'miss')} · Choose a subject to review and rate." }
        html.ol(class: "round-results") do
          @results.each do |attempt|
            question = @round.questions.fetch(attempt.round_position)
            html.li(class: "round-result") do
              html.span(class: "round-result-number") { attempt.round_position + 1 }
              html.div do
                concat link_to question.fetch("subject_name"), question.fetch("subject_type") == "Team" ? team_path(question.fetch("subject_id")) : player_path(question.fetch("subject_id")), class: "round-result-subject"
                html.p(class: "round-caption") { question["clues"].join(" · ") } if question["clues"]
                html.p(class: "round-caption") { "Answer: #{question.fetch('target_name')}" } unless question.fetch("target_id") == question.fetch("subject_id")
                unless attempt.correct?
                  chosen = question.fetch("choices").find { |choice| choice.fetch("id") == attempt.choice_id }
                  html.p(class: "round-caption") { "You chose: #{chosen ? chosen.fetch('name') : 'I don’t know'}" }
                end
              end
              html.span(class: "history-result #{attempt.correct? ? 'history-correct' : 'history-incorrect'}") do
                concat icon attempt.correct? ? "check" : "x", size: 16
                concat attempt.correct? ? "Correct" : "Miss"
              end
            end
          end
        end
      end
    end)
  end
end
