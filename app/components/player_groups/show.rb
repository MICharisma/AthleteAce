# frozen_string_literal: true

class PlayerGroups::Show < PlayerGroups::Practice
  register_value_helper :ace_signed_in?
  register_value_helper :admin_signed_in?
  register_output_helper :browse_header

  STATUSES = {
    unpracticed: "Not practiced", missed: "Needs practice", correct: "Answered correctly", known: "Known"
  }.freeze

  def initialize(group, total, progress)
    super group, total
    @progress = progress
  end

  def view_template
    yield self
  end

  def heading
    browse_header @group.name do
      practice_link "Practice group"
      link_to "Edit group", edit_player_group_path(@group), class: "tool-button" if admin_signed_in?
    end
    p(class: "round-intro") { @group.description }
    p(class: "round-caption") do
      "#{pluralize @total, 'player'} · A group quest requires one correct answer for every member recorded when you adopt it."
    end
    if ace_signed_in?
      link_to "Propose group achievement", new_achievement_path(target_type: "PlayerGroup", target_id: @group.id), class: "tool-button"
    end
  end

  def practice
    return sign_in_prompt unless @progress

    correct = @progress.correct_player_ids.size
    section(class: "round-panel group-learning", aria: { labelledby: "group-learning-title" }) do
      h2(id: "group-learning-title", class: "profile-section-title") { "Your group practice" }
      tally correct, label: "Group members answered correctly"
      p(class: "round-caption") { "Current members · your all-time player answers. Quests track their adopted roster separately." }
      p(class: "round-caption") { "#{@progress.names_known} names known · #{t('roll_call.known')}" }
      practice_actions @total - correct
    end
  end

  def members(players, pagy)
    raw safe(pagy.series_nav)
    if players.empty?
      section(class: "round-panel") do
        h2 { "No players in this group" }
        p { "An admin or seed import can add members." }
      end
    else
      ul(class: "round-panel") do
        players.each do |player|
          li do
            link_to player.display_name, player_path(player), class: "tool-link"
            span(class: "round-caption") { STATUSES.fetch(@progress.player_status(player.id)) } if @progress
          end
        end
      end
    end
  end

  private

  def practice_actions(remaining)
    if remaining.positive?
      practice_link "Practice remaining #{remaining}", filter: "remaining"
    elsif @total.positive?
      p { "Every current member has been answered correctly." }
    end
    if @progress.missed_player_ids.any?
      practice_link "Practice misses", filter: "missed", classes: "tool-button"
    end
  end

  def sign_in_prompt
    p(class: "round-caption") do
      link_to "Sign in", new_ace_session_path, class: "tool-link"
      plain " to see your group practice progress."
    end
  end
end
