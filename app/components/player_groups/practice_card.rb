# frozen_string_literal: true

class PlayerGroups::PracticeCard < PlayerGroups::Practice
  def initialize(overview)
    super overview.fetch(:group), overview.fetch(:total)
    @correct = overview.fetch(:correct)
    @remaining = overview.fetch(:remaining)
    @missed = overview.fetch(:missed)
  end

  def view_template
    article(class: "play-panel group-practice-card", aria: { labelledby: "group-card-#{@group.id}" }) do
      h3(id: "group-card-#{@group.id}", class: "profile-section-title") do
        link_to @group.name, player_group_path(@group), class: "tool-link"
      end
      if @total.positive?
        tally @correct, label: "#{@group.name}: members answered correctly"
        practice_remaining
        practice_misses if @missed.positive?
      else
        p(class: "round-caption") { "No members yet." }
      end
    end
  end

  private

  def practice_remaining
    if @remaining.positive?
      practice_link "Practice remaining #{@remaining}", filter: "remaining", labelled: true
    else
      p(class: "round-caption") { "Every current member answered correctly." }
      practice_link "Practice group", labelled: true
    end
  end

  def practice_misses
    p(class: "round-caption") { "#{pluralize @missed, 'member'} with a missed latest answer." }
    practice_link "Practice misses", filter: "missed", classes: "tool-button", labelled: true
  end
end
