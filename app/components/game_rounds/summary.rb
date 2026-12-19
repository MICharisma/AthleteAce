class GameRounds::Summary < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  include Phlex::Rails::Helpers::TurboFrameTag

  register_value_helper :round_duration
  register_value_helper :round_replay_params

  def initialize(round, stats)
    @round = round
    @stats = stats
  end

  def view_template
    div(class: "round-page round-summary") do
      turbo_frame_tag(dom_id(@round), target: "_top") { yield }
    end
  end

  def heading
    header(class: "browse-header") do
      div do
        p(class: "eyebrow") { GameRound::GAMES.fetch(@round.game_type) }
        h1(class: "page-title") { "Round complete" }
        p(class: "round-intro") { @round.scope_label }
      end
      link_to "Game history", strength_game_attempts_path, class: "tool-button"
    end
  end

  def scorecard
    section(class: "round-panel round-scorecard", aria: { label: "Round results" }) do
      div do
        strong(class: "round-final-score") { "#{@stats[:correct]} / #{@round.length}" }
        p(class: "eyebrow") { "Correct answers" }
      end
      dl(class: "round-stats") do
        stat "Accuracy", "#{(@stats[:correct].fdiv(@round.length) * 100).round}%"
        stat "Best streak", @stats[:best_streak]
        stat "Answer time", round_duration(@stats[:elapsed_ms])
        stat "Names newly known", @round.newly_known_player_ids.size
      end
    end
  end

  def quest_progress(entries)
    snapshots = @round.scope["quest_progress"].to_a.index_by { |row| row.fetch("goal_id") }
    entries.each do |entry|
      render GameRounds::LearningProgress.new(entry, recorded: snapshots[entry.goal_id])
    end
  end

  def group_progress(overview)
    section(class: "round-learning-progress", "aria-labelledby": "round-group-progress-title") do
      h2(id: "round-group-progress-title", class: "profile-section-title") { "Current group progress" }
      p(class: "round-caption") { "Your latest lifetime answers for current members. The round score above remains recorded." }
      render PlayerGroups::PracticeCard.new(overview)
    end
  end

  def next_steps(group_missing:)
    if group_missing
      p(class: "round-caption") { "This group is no longer available. Your saved round results remain recorded." }
    end
    div(class: "round-summary-actions") do
      if @stats[:correct] < @round.length
        button_to "Drill misses", drill_game_round_path(@round), class: "game-button"
      end
      unless group_missing
        link_to "Play again", new_game_round_path(round_replay_params(@round)), class: "tool-button"
      end
      link_to "Choose another game", new_game_round_path, class: "tool-link"
    end
  end

  def review(results)
    section(class: "round-panel", aria: { labelledby: "round-results-title" }) do
      h2(id: "round-results-title", class: "profile-section-title") { "Every question, in order" }
      p(class: "round-caption") { "#{pluralize(@round.length - @stats[:correct], 'miss')} · Choose a subject to review and rate." }
      ol(class: "round-results") { results.each { |attempt| result attempt } }
    end
  end

  private

  def stat(label, value)
    div do
      dt { label }
      dd { value }
    end
  end

  def result(attempt)
    question = @round.questions.fetch(attempt.round_position)
    li(class: "round-result") do
      span(class: "round-result-number") { attempt.round_position + 1 }
      div do
        path = question.fetch("subject_type") == "Team" ? team_path(question.fetch("subject_id")) : player_path(question.fetch("subject_id"))
        link_to question.fetch("subject_name"), path, class: "round-result-subject"
        p(class: "round-caption") { question["clues"].join(" · ") } if question["clues"]
        p(class: "round-caption") { "Answer: #{question.fetch('target_name')}" } unless question.fetch("target_id") == question.fetch("subject_id")
        unless attempt.correct?
          chosen = question.fetch("choices").find { |choice| choice.fetch("id") == attempt.choice_id }
          p(class: "round-caption") { "You chose: #{chosen ? chosen.fetch('name') : 'I don’t know'}" }
        end
      end
      render AttemptResult.new(attempt, miss_label: "Miss")
    end
  end
end
