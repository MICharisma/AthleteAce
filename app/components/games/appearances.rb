class Games::Appearances < ApplicationComponent
  LABELS = { "position_text" => "Result" }.freeze

  def initialize(appearances)
    @appearances = appearances.sort_by do |appearance|
      [ appearance.statistics["finish_position"] || Float::INFINITY, appearance.contestant.campaign.name, appearance.starter ? 0 : 1, appearance.player.sort_name.to_s ]
    end
  end

  def view_template
    section(class: "contest-info-section contest-appearances") do
      h2(class: "section-title") { "Player appearances" }
      if @appearances.empty?
        p(class: "related-empty") { "No players are recorded for this game yet." }
      else
        p(class: "round-caption") { "Starter status: Unknown" } unless starters_known?
        table
      end
    end
  end

  private

  def table
    render Admin::DataTable.new("Player", "Team", *("Jersey number" if numbers_known?), *("Starter" if starters_known?), *statistics.map { LABELS.fetch(it, it.humanize) }, scope: "col") do
      @appearances.each do |appearance|
        tr do
          td do
            link_to appearance.player.display_name, player_path(appearance.player), class: "game-link"
            extra_statistics appearance
          end
          td { link_to appearance.contestant.campaign.name, team_path(appearance.contestant.campaign.team) }
          td { appearance.jersey_number.presence || "Unknown" } if numbers_known?
          td { { true => "Yes", false => "No" }.fetch(appearance.starter, "Unknown") } if starters_known?
          statistics.each { |key| td { appearance.statistics[key]&.to_s || "—" } }
        end
      end
    end
  end

  def numbers_known?
    @appearances.any? { it.jersey_number.present? }
  end

  def starters_known?
    @appearances.any? { !it.starter.nil? }
  end

  # The finishing order already sorts the rows, and the result says who did not finish.
  def statistics
    @statistics ||= begin
      keys = @appearances.flat_map { |appearance| appearance.statistics.reject { |_, value| nested?(value) }.keys }.uniq
      keys.include?("position_text") ? [ "position_text", *(keys - %w[position_text finish_position]) ] : keys
    end
  end

  def extra_statistics(appearance)
    appearance.statistics.select { |_, value| nested?(value) }.each do |key, value|
      Array.wrap(value).each do |entry|
        facts = entry.is_a?(Hash) ? entry.map { |name, fact| "#{LABELS.fetch(name, name.humanize)} #{fact}" }.join(", ") : entry
        p(class: "round-caption") { "#{key.humanize}: #{facts}" }
      end
    end
  end

  def nested?(value)
    value.is_a?(Array) || value.is_a?(Hash)
  end
end
