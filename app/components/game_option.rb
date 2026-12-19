class GameOption < Data.define(:value, :card_icon)
  ALL = [
    new("player_team_match", "shirt-sport"),
    new("on_the_team", "shield-check"),
    new("guess_the_sport", "target"),
    new("guess_the_league", "tournament"),
    new("guess_the_division", "tournament"),
    new("connections", "target"),
    new("name_ciphers", "bolt"),
    new("multiple_choice", "target"),
    new("phased_repetition", "history"),
    new("image_recognition", "photo"),
    new("flash_cards", "stack-2")
  ].freeze

  def name
    GameRoundSetup::GAMES.fetch value
  end

  def picker_icon
    case value
    when "player_team_match" then "shield"
    when "guess_the_division" then "target"
    when "image_recognition" then "shirt-sport"
    else card_icon
    end
  end

  def roll_call?
    %w[connections name_ciphers].include? value
  end

  def description
    return I18n.t("roll_call.description") if value == "connections"
    return I18n.t("roll_call.team_play.#{value}") if GameRoundSetup::TEAM_GAMES.include? value

    I18n.t "game_options.#{value}.description"
  end

  def hint
    return I18n.t("roll_call.description") if value == "connections"
    return I18n.t("roll_call.team_games.#{value}") if GameRoundSetup::TEAM_GAMES.include? value

    I18n.t "game_options.#{value}.hint"
  end
end
