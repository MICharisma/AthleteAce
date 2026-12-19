# frozen_string_literal: true

class PlayerGroups::Practice < ApplicationComponent
  def initialize(group, total)
    @group = group
    @total = total
  end

  private

  def tally(correct, label:)
    p do
      strong { "#{correct} of #{@total}" }
      plain " answered correctly at least once"
    end
    if @total.positive?
      progress(class: "round-progress", value: correct, max: @total, aria: { label: label })
    end
  end

  def practice_link(text, filter: nil, classes: "game-button", labelled: false)
    path = new_game_round_path(player_group_id: @group.id, game_type: "name_ciphers", practice_filter: filter)
    link_to text, path, class: classes, aria: { label: ("#{text}: #{@group.name}" if labelled) }
  end
end
