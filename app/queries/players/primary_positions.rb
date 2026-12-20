# frozen_string_literal: true

class Players::PrimaryPositions
  def self.for(players)
    ids = players.map(&:id)
    chosen = PositionAssignment.where(subject_type: "Player", subject_id: ids, primary: true)
      .pluck(:subject_id, :position_id).to_h
    chosen.merge! latest_roster_positions(ids - chosen.keys)
    chosen.merge! most_played_positions(ids - chosen.keys)
    positions = Position.where(id: chosen.values.uniq).index_by(&:id)
    chosen.transform_values { positions.fetch(it) }
  end

  # Pick the newest roster with a position, then the first assignment on that roster.
  def self.latest_roster_positions(ids)
    RosterEntry.where(player_id: ids).joins(:roster, :position_assignments)
      .order(:player_id, Arel.sql("rosters.effective_on DESC NULLS LAST, rosters.observed_at DESC NULLS LAST, roster_entries.id DESC"))
      .merge(PositionAssignment.in_order)
      .pluck(Arel.sql("DISTINCT ON (roster_entries.player_id) roster_entries.player_id"), "position_assignments.position_id").to_h
  end

  def self.most_played_positions(ids)
    Appearance.where(player_id: ids).joins(:positions)
      .group(:player_id, "positions.id").order(:player_id, Arel.sql("COUNT(*) DESC"), "positions.name")
      .pluck(Arel.sql("DISTINCT ON (appearances.player_id) appearances.player_id"), "positions.id").to_h
  end

  private_class_method :latest_roster_positions, :most_played_positions
end
