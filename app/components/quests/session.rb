class Quests::Session < ApplicationComponent
  register_value_helper :quest_flash_cards_path
  register_value_helper :quest_team_match_params
  register_value_helper :quest_practice_path

  def initialize(achievement, goal:, variant: nil)
    @achievement = achievement
    @goal = goal
    @variant = variant
  end

  def view_template
    flash_path = quest_flash_cards_path(@achievement, goal: @goal)
    return unless flash_path

    classes = [ "quest-session", ("#{@variant}-session" if @variant) ].compact
    div(class: classes, data: { controller: "quest-session", quest_session_length_value: 10 }) do
      length_options
      actions flash_path
    end
  end

  private

  def length_options
    div(class: "quest-session-lengths", role: "group", aria: { label: "Round length" }) do
      GameRound::LENGTHS.each do |length|
        button(type: "button", class: "quest-session-length",
          aria: { pressed: (length == 10).to_s, label: "#{length} questions" },
          data: { length: length, quest_session_target: "length", action: "quest-session#changeLength" }) { length }
      end
    end
  end

  def actions(flash_path)
    div(class: "page-actions") do
      link_to "Practice", flash_path, class: "tool-button",
        aria: { label: "Practice #{@achievement.name}" }, data: { quest_session_target: "practice" }
      button_to "Test", game_rounds_path, params: quest_team_match_params(@achievement, goal: @goal),
        class: [ "tool-button", ("#{@variant}-session-test" if @variant) ].compact.join(" "), aria: { label: "Test #{@achievement.name}" },
        form: { data: { quest_session_target: "testForm" } }
      link_to "Arena", quest_practice_path(@achievement, goal: @goal), class: "tool-link",
        aria: { label: "Arena for #{@achievement.name}" }, data: { quest_session_target: "arena" }
    end
  end
end
