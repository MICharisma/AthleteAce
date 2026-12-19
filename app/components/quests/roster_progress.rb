class Quests::RosterProgress < ApplicationComponent
  def initialize(earned, required:)
    @earned = earned
    @required = required
  end

  def view_template
    known = @earned&.roster_progress || 0
    span(class: "quest-roster-progress", data: { complete: @earned&.completed_at.present?.to_s },
      aria: { label: t("quests.show.progress", known: known, required: @required) }) { "#{known}/#{@required}" }
  end
end
