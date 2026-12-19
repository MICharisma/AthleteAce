class Play::Dashboard < ApplicationComponent
  include Phlex::Rails::Helpers::TimeAgoInWords

  register_value_helper :current_ace
  register_value_helper :quest_practice_path

  def view_template
    div(class: "play-home") { yield }
  end

  def welcome
    header(class: "browse-header") do
      div do
        p(class: "eyebrow") { "A little practice. A lot more familiar." }
        h1(class: "page-title") { "Make names stick." }
      end
      link_to "Game history", strength_game_attempts_path, class: "tool-button" if current_ace
    end
  end

  def scoreboard(week, progress)
    section(class: "play-scoreboard", aria: { label: "Your learning progress" }) do
      score "Accuracy · 7 days", week[:accuracy] ? "#{week[:accuracy].round}%" : "—",
        week[:total].positive? ? pluralize(week[:correct], "correct answer") : "Your first answer starts the story"
      score "Day streak", progress.streaks[:current], "Best #{progress.streaks[:best]} · #{progress.time_zone.name}"
      score "Names known", progress.names_known, t("roll_call.known")
    end
  end

  def grid(has_round: false, &)
    div(class: [ "play-home-grid", ("play-has-round" if has_round) ], &)
  end

  def quick_round
    section(class: "play-launch", aria: { labelledby: "play-launch-title" }) do
      div(class: "play-launch-top") do
        span(class: "eyebrow") { "Your next ten" }
        icon "player-play", size: 40
      end
      h2(id: "play-launch-title") do
        plain "Meet your"
        br
        plain "next lineup."
      end
      p { "Practice due reviews and missed names first, then players you follow and teams you follow or rate highly." }
      if current_ace
        button_to play_quick_path, class: "game-button" do
          plain "Quick round "
          icon "arrow-right", size: 20
        end
      else
        link_to "Try one question", play_preview_path, class: "game-button"
        p(class: "play-guest-note") { "Try Team Match without an account, then sign in to save your progress." }
      end
      link_to "Pick game & scope", new_game_round_path, class: "tool-link"
    end
  end

  def unfinished_rounds(rounds)
    section(class: "play-panel round-continue", aria: { labelledby: "play-continue-title" }) do
      heading("continue", "Keep going") { icon "barbell", size: 24 }
      if rounds.present?
        rounds.each { |round| round_row round, in_progress: true }
      elsif current_ace
        empty "flag", "A clean slate.", "Start a round. If you need a break, it will be waiting right here."
      else
        empty "flag", "Your progress has a home.", "Saved rounds, your recent results, and the quests you choose—all in one place."
      end
    end
  end

  def recent_rounds(rounds)
    section(class: "play-panel", aria: { labelledby: "play-results-title" }) do
      heading "results", "Recent rounds"
      if rounds.present?
        rounds.each { |round| round_row round, in_progress: false }
      else
        empty "medal", "Your next finish starts here.", "Complete a round to see your results and practice the ones you missed."
      end
    end
  end

  def study_list(targets)
    section(class: "play-panel", aria: { labelledby: "play-study-title" }) do
      heading("study", t("study_list.title")) do
        link_to t("study_list.manage"), engagements.engagements_path(kind: :study), class: "tool-link"
      end
      ul(class: "play-player-list") do
        targets.each do |target|
          li do
            div do
              scope = Achievement::PRACTICE_SCOPES.fetch(target.class.polymorphic_name)
              link_to target.name, new_game_round_path(scope => target.id), class: "play-quest-name"
              p { target.is_a?(City) ? target.state.name : target.league.name }
            end
          end
        end
      end
    end
  end

  def groups(overviews)
    section(class: "play-groups", aria: { labelledby: "play-groups-title" }) do
      heading("groups", "Your groups") { link_to "All groups", player_groups_path, class: "tool-link" }
      p(class: "round-caption") { "Recent group rounds · your lifetime answers for current members." }
      grid { render partial({ partial: "player_groups/practice_card", collection: overviews, as: :overview }) }
    end
  end

  def game_menu
    section(class: "play-games", aria: { labelledby: "play-games-title" }) do
      heading("games", "Find your game") { span(class: "eyebrow") { "One more rep" } }
      div(class: "play-game-grid") do
        GameOption::ALL.each do |game|
          link_to new_game_round_path(game_type: game.value), class: "play-game-card" do
            icon game.card_icon, size: 28
            h3 { game.name }
            p { game.description }
            span(class: "play-card-arrow") { icon "arrow-right", size: 22 }
          end
        end
      end
    end
  end

  def quests(goals)
    section(class: "play-panel", aria: { labelledby: "play-quests-title" }) do
      heading("quests", "Your quests") { link_to "All quests", quests_path, class: "tool-link" }
      if goals.present?
        goals.each do |goal|
          div(class: "play-list-row play-quest-row") do
            link_to goal.quest.name, quest_path(goal.quest), class: "play-quest-name"
            render partial("quests/progress", goal: goal)
            if (achievement = goal.next_achievement)
              link_to "Play next: #{achievement.name}", quest_practice_path(achievement, goal: goal), class: "tool-button"
            end
          end
        end
      else
        empty "script", "Pick something to work toward.", "Explore quests built around the teams and players you want to know." do
          link_to "Explore quests", quests_path, class: "tool-button"
        end
      end
    end
  end

  private

  def heading(key, title)
    div(class: "play-section-heading") do
      h2(id: "play-#{key}-title") { title }
      yield if block_given?
    end
  end

  def score(label, value, detail)
    div do
      span(class: "eyebrow") { label }
      whitespace
      strong { value }
      whitespace
      span { detail }
    end
  end

  def round_row(round, in_progress:)
    name = GameRound::GAMES.fetch(round.game_type)
    div(class: "play-list-row") do
      div do
        p(class: "eyebrow") { round.paused? ? "Paused" : "In progress" } if in_progress
        h3 { name }
        p { round.scope_label }
        if in_progress
          p { "#{round.game_attempts.size} of #{round.length} answered · #{time_ago_in_words(round.updated_at)} ago" }
        else
          p { "Finished #{time_ago_in_words(round.finished_at)} ago" }
        end
      end
      if in_progress
        link_to "Continue", game_round_path(round), class: "tool-button", aria: { label: "Continue #{name}: #{round.scope_label}" }
      else
        link_to "Results", summary_game_round_path(round), class: "tool-button"
      end
    end
  end

  def empty(glyph, title, detail)
    div(class: "play-empty") do
      icon glyph, size: 36
      h3 { title }
      p { detail }
      yield if block_given?
    end
  end
end
