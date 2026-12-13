class GameRound < ApplicationRecord
  include RollCall::RoundPlay

  GAMES = { "player_team_match" => "Team Match", "on_the_team" => "On the Team", "guess_the_division" => "Guess the Division",
    "connections" => "Connections", "name_ciphers" => "Name Ciphers", "multiple_choice" => "Multiple Choice", "phased_repetition" => "Phased Repetition",
    "image_recognition" => "Image Recognition", "guess_the_league" => "Guess the League", "guess_the_sport" => "Guess the Sport" }.freeze
  LENGTHS = [ 10, 20, 30 ].freeze

  belongs_to :ace
  has_many :game_attempts, dependent: :destroy
  scope :finished, -> { where.not(finished_at: nil) }
  scope :unfinished, -> { where(finished_at: nil).order(updated_at: :desc) }

  validates :game_type, inclusion: { in: GAMES.keys }
  validates :length, numericality: { only_integer: true, in: 1..30 }
  validates :scope_label, :started_at, presence: true
  validate { errors.add(:questions, "must match the round length") unless questions.size == length }
  before_create :record_starting_quest_progress

  def miss_count_for(attempt)
    return 0 unless attempt && attempt.game_round_id == id && !attempt.correct?

    history = ace.game_attempts.where(practice_key: attempt.practice_key, subject_entity_type: attempt.subject_entity_type,
      subject_entity_id: attempt.subject_entity_id, target_entity_type: attempt.target_entity_type,
      target_entity_id: attempt.target_entity_id)
      .where("created_at < :at OR (created_at = :at AND id <= :id)", at: attempt.created_at, id: attempt.id)
    last_correct = history.where(is_correct: true).order(created_at: :desc, id: :desc).pick(:created_at, :id)
    scope = history.where(is_correct: false)
    scope = scope.where("created_at > :at OR (created_at = :at AND id > :id)", at: last_correct[0], id: last_correct[1]) if last_correct
    scope.count
  end

  def quest_learning_entries(as_of: finished_at || Time.current)
    player_ids = questions.filter_map { |question| question["subject_id"] if question["subject_type"] == "Player" }.uniq
    return [] if player_ids.empty?

    entries = GoalAchievement.joins(:achievement, goal: { quest: :highlights })
      .merge(Quest.approved).merge(Achievement.approved).merge(Highlight.approved)
      .where(goals: { ace_id: ace_id }).where("goals.created_at <= ?", as_of)
      .where("highlights.achievement_id = goal_achievements.achievement_id")
      .where("EXISTS (SELECT 1 FROM jsonb_array_elements_text(goal_achievements.required_player_ids) AS member(value) WHERE member.value IN (?))", player_ids.map(&:to_s))
    if scope["goal_achievement_id"]
      entries = entries.where(id: scope["goal_achievement_id"], achievements: { target_type: "PlayerGroup", target_id: scope["player_group_id"] })
    else
      entries = entries.where.not(achievements: { target_type: "PlayerGroup" })
    end
    entries.includes(:achievement, goal: :quest).order(:goal_id, :id).group_by(&:goal_id).values.map do |matches|
      matches.find { |entry| !entry.completed_at } || matches.first
    end
  end

  def drill_misses!
    raise InvalidAction, "Finish the round before drilling its misses." unless completed?

    missed = results.reject(&:correct?).map { |attempt| questions.fetch(attempt.round_position) }
      .uniq { |item| RollCall::Question.new(item.reverse_merge("game_type" => game_type)).review_key }
    missed = GameNames.refresh(missed)
    raise InvalidAction, "There are no misses to drill." if missed.empty?

    ace.game_rounds.create! game_type: game_type, length: missed.size, questions: missed,
      scope: scope.merge("drill" => true), scope_label: "Misses · #{scope_label.delete_prefix('Misses · ')}",
      started_at: Time.current, question_started_at: Time.current
  end

  private

  def record_starting_quest_progress
    self.scope = scope.except("quest_progress")
    entries = quest_learning_entries(as_of: started_at)
    return if entries.empty?

    snapshots = entries.map { |entry| { "goal_id" => entry.goal_id, "before" => quest_progress_snapshot(entry.goal) } }
    self.scope = scope.merge("quest_progress" => snapshots)
  end

  def quest_progress_snapshot(goal)
    required = goal.quest.highlights.approved.with_approved_achievement.required.count
    completed = [ goal.progress, required ].min
    { "completed" => completed, "required" => required,
      "percent" => required.positive? ? (completed.fdiv(required) * 100).round : 0 }
  end

  def save_answer!(answer, elapsed_ms)
    name = question.fetch("target_type") == "Player"
    subject_id = question.fetch("subject_id")
    known_before = name && known?(subject_id)
    boolean = question["answer_policy"] == "boolean"
    chosen = answer.choice_id unless boolean
    attempt = game_attempts.create! ace: ace, game_type: game_type, round_position: position,
      subject_entity_type: question.fetch("subject_type"), subject_entity_id: subject_id,
      target_entity_type: question.fetch("target_type"), target_entity_id: question.fetch("target_id"),
      chosen_entity_type: chosen && question.fetch("target_type"), chosen_entity_id: chosen,
      answer_key: boolean ? answer.choice_id : nil, practice_key: practice_key,
      options_presented: question.fetch("choices").map { it.fetch("id") },
      is_correct: answer.correct?, time_elapsed_ms: elapsed_ms
    Ahoy::Event.track "game_attempt_saved", user: ace, game_attempt_id: attempt.id, game_type: attempt.game_type
    PracticeReview.record! attempt, question
    if attempt.correct? && attempt.roster_answer?
      ace.goals.unfinished.with_approved_quest.find_each { it.record_answer!(attempt) }
    end
    self.newly_known_player_ids |= [ subject_id ] if name && !known_before && attempt.correct? && known?(subject_id)
    attempt
  end

  def known?(id)
    PlayProgress.new(ace: ace, players: Player.where(id: id)).known_player_ids.include?(id)
  end

  def practice_key
    mode = question.fetch("game_type", game_type)
    return if mode == "player_team_match" && !question["season_id"]

    RollCall::Question.new(question.merge("game_type" => mode)).review_key
  end

  def record_completion!
    return unless scope["quest_progress"]

    entries = quest_learning_entries.index_by(&:goal_id)
    snapshots = scope.fetch("quest_progress").map do |snapshot|
      entry = entries[snapshot.fetch("goal_id")]
      entry ? snapshot.merge("after" => quest_progress_snapshot(entry.goal)) : snapshot
    end
    self.scope = scope.merge("quest_progress" => snapshots)
  end
end
