module GameNames
  module_function

  def playable(scope)
    return scope unless MainCharacterNames.enabled?

    withheld = MainCharacterName.where(purpose: "referring").where("state <> 'current' OR display_name IS NULL").select(:figure_id)
    scope.where.not(figure_id: withheld)
  end

  def refresh(questions)
    questions = questions.map(&:deep_stringify_keys)
    ids = questions.flat_map { player_ids(it) }.uniq
    players = Player.where(id: ids).includes(figure: :main_character_names).index_by(&:id)
    questions.filter_map { refresh_question(it, players) }
  end

  def refresh_question(question, players)
    if question["subject_type"] == "Player"
      subject = players[question["subject_id"]]
      return if subject.nil? || subject.name_withheld?

      changed = question["subject_name"] != subject.display_name
      question["subject_name"] = subject.display_name
      question["scrambled_name"] = RollCall::NameQuiz.scramble(subject.display_name) if changed && question.key?("scrambled_name")
    end
    if question["target_type"] == "Player"
      target = players[question["target_id"]]
      return if target.nil? || target.name_withheld?

      question["target_name"] = target.display_name
      if question["scrambled_name"]
        return unless RollCall::NameQuiz.scramblable?(target.display_name)

        signature = RollCall::NameQuiz.signature(target.display_name)
      end
      seen = Set.new([target.display_name.squish.downcase])
      question["choices"] = question.fetch("choices").filter_map do |choice|
        player = players[choice["id"]]
        next if player.nil? || player.name_withheld?
        unless player == target
          next unless seen.add?(player.display_name.squish.downcase)
          next if signature && signature == RollCall::NameQuiz.signature(player.display_name)
        end
        choice.merge("name" => player.display_name)
      end
      return if question["choices"].size < 2
    end
    question
  end

  def player_ids(question)
    ids = []
    ids << question["subject_id"] if question["subject_type"] == "Player"
    if question["target_type"] == "Player"
      ids << question["target_id"]
      ids.concat Array(question["choices"]).map { it["id"] }
    end
    ids
  end
end
