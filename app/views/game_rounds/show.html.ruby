output_buffer << Phlex::HTML.render_in(self) do |html|
  mode = round_question_mode(@round)
  auto_advance = %w[player_team_match on_the_team].include?(@round.game_type)
  content_for :title, GameRound::GAMES.fetch(@round.game_type)
  html.div(class: "round-page round-play-page") do
    concat(turbo_frame_tag dom_id(@round), data: { controller: "round", round_auto_advance_value: auto_advance,
      action: "keydown->round#key turbo:submit-start->round#submitting turbo:submit-end->round#submitted" }, tabindex: -1 do
      html.p(role: "alert", class: "flash-alert") { flash[:alert] } if flash[:alert] && turbo_frame_request?
      if @round.repeats_subjects?
        html.aside(class: "round-panel") do
          html.p(class: "round-caption") { "This older saved round includes repeated names. A fresh round uses the current pool without padding repeats." }
          concat link_to "Start a fresh round", new_game_round_path(round_replay_params(@round)), class: "tool-link", data: { turbo_frame: "_top" }
        end
      end
      html.header(class: "round-game-bar") do
        html.div do
          html.p(class: "eyebrow") { GameRound::GAMES.fetch(@round.game_type) }
          html.p(class: "round-scope-summary") { @round.scope_label }
        end
        html.div(class: "round-game-progress") do
          html.strong { "#{@round.position + 1} / #{@round.length}" }
          html.whitespace
          html.span(class: "round-caption") { "Streak #{@stats[:streak]}" }
        end
      end
      html.progress(value: @stats[:answered], max: @round.length, aria: { label: "Questions answered" }, class: "round-progress")
      if @round.paused?
        html.section(class: "round-panel round-paused") do
          concat icon "player-pause", size: 40
          html.h1(class: "page-title") { "Take a breather" }
          html.p { "Your questions and answers are saved. Resume whenever you’re ready." }
          concat button_to "Resume round", resume_game_round_path(@round), class: "game-button"
          concat link_to "Back to Play", strength_path, class: "tool-link", data: { turbo_frame: "_top" }
        end
      else
        team_game = GameRoundSetup::TEAM_GAMES.include?(mode)
        roll_call = team_game || %w[connections name_ciphers].include?(mode)
        html.section(class: ["round-subject", ("roll-subject" if roll_call)]) do
          html.p(class: "round-question-prompt") { round_question_prompt(@round) }
          if mode == "image_recognition"
            html.div("data-controller": "photo-question") do
              html.h1(class: "profile-section-title", "data-round-target": "heading", tabindex: "-1") { "Who is this player?" }
              concat image_tag @round.question.fetch("subject_photo_url"), alt: "Player to identify", class: "round-recognition-photo", data: {action: "error->photo-question#failed"}
              html.p(hidden: true, "data-photo-question-target": "error", role: "alert") { "This photo could not load. Pause this round and try another game." }
            end
          elsif roll_call
            concat render RollCallPrompt.new(@round.question)
          else
            if mode == "player_team_match"
              concat round_player_portrait @round.question, @subject
            else
              concat entity_avatar @subject, size: :large if @subject
            end
            html.div(class: "round-subject-details") do
              html.p(class: "eyebrow") do
                case mode
                when "player_team_match" then "Know the player. Find the team."
                when "on_the_team" then "Yes or no. Stay honest."
                else "Find their place in the league."
                end
              end
              html.h1(class: "page-title", tabindex: -1, data: { round_target: "heading" }) { @round.question.fetch("subject_name") }
              html.p(class: "round-caption") { @round.question["subject_position"] } if @round.question["subject_position"].present? && mode != "on_the_team"
              if mode != "on_the_team" && (number_caption = round_jersey_caption(@round.question))
                html.p(class: "round-caption round-number-caption") { number_caption }
              end
            end
          end
        end
        concat(form_with url: answer_game_round_path(@round) do |form|
          concat form.hidden_field :position, value: @round.position
          html.div(class: ["round-choices", ("round-name-choices" if roll_call), ("round-boolean-choices" if mode == "on_the_team")], data: (roll_call ? { controller: "spatial", action: "keydown->spatial#move" } : {})) do
            @round.question.fetch("choices").each_with_index do |choice, index|
              concat(button_tag type: "submit", name: "choice_id", value: choice.fetch("id"), disabled: @attempt.present?,
                class: round_choice_class(choice, @attempt, @round.question), data: { round_target: "choice" } do
                html.span(class: "round-choice-key", aria: { hidden: "true" }) { index + 1 }
                if %w[connections name_ciphers multiple_choice image_recognition on_the_team].include?(mode)
                  html.strong(class: "round-choice-name") { choice.fetch("name") }
                  html.whitespace
                  html.span(class: "round-caption") { choice["league_context"] } if choice["league_context"].present?
                elsif mode == "player_team_match" || team_game
                  html.span(class: "round-team-answer") do
                    concat round_answer_badge choice
                    html.span(class: "round-answer-identity") do
                      if choice["territory"].present? && choice["mascot"].present?
                        html.span(class: "round-answer-territory") { choice.fetch("territory") }
                        html.whitespace
                        html.strong(class: "round-answer-club") { choice.fetch("mascot") }
                      else
                        html.strong(class: "round-answer-club") { choice.fetch("name") }
                      end
                      html.span(class: "round-caption") { choice["league_context"] } if choice["league_context"].present?
                    end
                  end
                else
                  html.strong(class: "round-choice-abbreviation") { choice["abbreviation"].presence || choice.fetch("name") }
                  html.whitespace
                  html.span { choice.fetch("name") }
                end
                if @attempt && choice.fetch("id") == round_correct_choice_id(@round.question)
                  html.span(class: "round-choice-status") do
                    concat icon "check", size: 18
                    html.plain "Correct"
                  end
                elsif @attempt && choice.fetch("id") == @attempt.choice_id
                  html.span(class: "round-choice-status") do
                    concat icon "x", size: 18
                    html.plain "Your answer"
                  end
                end
              end)
            end
          end
          concat button_tag "I don’t know — show me", type: "submit", name: "choice_id", value: "", class: "tool-link round-skip", disabled: @attempt.present?
        end)
        if @attempt
          html.section(class: "round-feedback #{@attempt.correct? ? 'round-feedback-correct' : 'round-feedback-wrong'}", role: "status", tabindex: -1, data: { round_target: "feedback" }) do
            html.h2(class: "profile-section-title") { "#{@attempt.correct? ? 'Correct' : 'Not quite'} — #{@round.question.fetch('target_name')}" }
            if @attempt.correct?
              html.p { "Streak #{@stats[:streak]} this round." }
            else
              html.p(class: "round-miss-count") { "Missed #{@miss_count}× on this matchup · Saved to this round’s misses." }
              html.p { "You can drill it after the round." }
            end
          end
          concat button_to @round.position == @round.length - 1 ? "Round summary" : "Next", advance_game_round_path(@round),
            params: { position: @round.position }, class: "game-button round-next", data: { round_target: "next" },
            form: { hidden: auto_advance, data: { turbo_frame: @round.position == @round.length - 1 ? "_top" : dom_id(@round) } }
        end
        html.footer(class: "round-play-footer") do
          concat button_to "Pause round", pause_game_round_path(@round), class: "tool-button"
          concat link_to "New round", new_game_round_path, class: "tool-link", data: { turbo_frame: "_top" }
          html.whitespace
          html.span(class: "round-caption") { auto_advance ? "Keys 1–6 to answer · Advances automatically after 1.5 seconds" : "Keys 1–6 to answer · Enter for next" }
        end
      end
    end)
  end
end
