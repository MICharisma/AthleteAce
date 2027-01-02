class Games::Lineups < ApplicationComponent
  register_output_helper :entity_avatar

  PORTRAITS = { captures: { shot: { image_attachment: :blob } }, figure: [ :main_character_names, { primary_portrait: { file_attachment: :blob } } ] }.freeze

  def initialize(contest, sort: nil, team_id: nil)
    @contest = contest
    @sides = contest.contestants.includes(campaign: [ :season, { team: HasLogos::DISPLAY_LOGOS } ], appearances: [ { positions: { parent: :parent } }, { player: PORTRAITS } ])
      .sort_by { [ { "away" => 0, "home" => 1 }.fetch(it.side, 2), it.campaign.name ] }
    @sort = sorts.include?(sort) ? sort : sorts.first
    @chosen = @sides.find { it.campaign.team_id == team_id } || @sides.first
  end

  def view_template
    section(class: "contest-appearances") do
      if appearances.any?
        nav(class: "history-tabs lineup-sorts", aria: { label: t("games.lineups.sort_label") }) do
          sorts.each { |sort| tab t("games.lineups.sorts.#{sort}"), current: sort == @sort, sort: sort }
        end
        nav(class: "history-tabs lineup-teams", aria: { label: t("games.lineups.team_label") }) do
          @sides.each { |entry| tab entry.campaign.team.mascot, current: entry == @chosen, side: entry }
        end
      end
      div(class: "lineups") { @sides.each { side it } }
      p(class: "related-empty") { t("games.lineups.empty") } if appearances.empty?
    end
  end

  private

  # Each choice keeps the other one, and the plain address shows the defaults.
  def tab(label, current:, sort: @sort, side: @chosen)
    link_to label, game_path(@contest, sort: (sort unless sort == sorts.first), team: (side.campaign.team_id unless side == @sides.first)),
      aria: { current: ("page" if current) }, data: { turbo_action: "replace" }
  end

  def side(entry)
    section(class: [ "lineup", ("lineup-chosen" if entry == @chosen || appearances.empty?) ]) do
      header(class: "lineup-team") do
        entity_avatar entry.campaign.team
        div do
          h2(class: "section-title") { link_to entry.campaign.name, team_path(entry.campaign.team) }
          p(class: "round-caption") { t("games.lineups.players", count: entry.appearances.size) }
        end
      end
      case @sort
      when "starters"
        starters, others = ordered(entry).partition(&:starter)
        group t("games.lineups.starters"), starters
        group t("games.lineups.others"), others
      when "position"
        ordered(entry).group_by { position(it)&.group }.each { |position, appearances| group position&.name || t("games.lineups.no_position"), appearances }
      else
        players ordered(entry)
      end
    end
  end

  def group(heading, appearances)
    return if appearances.empty?

    h3(class: "eyebrow") { heading }
    players appearances
  end

  def players(appearances)
    ul(class: "lineup-players") do
      appearances.each do |appearance|
        li do
          link_to player_path(appearance.player), class: "lineup-player" do
            entity_avatar appearance.player, lazy: true
            span(class: "lineup-name") { appearance.player.display_name }
            note = notes(appearance)
            span(class: "round-caption") { note } if note.present?
          end
        end
      end
    end
  end

  def notes(appearance)
    age = age_of(appearance.player) if %w[youngest oldest].include?(@sort)
    [ position(appearance)&.abbreviation, (t("games.lineups.starter") if appearance.starter && @sort != "starters"), (t("games.lineups.age", age: age) if age) ].compact.join(" · ")
  end

  def position(appearance) = appearance.positions.first

  # Offer only the sorts this game has the facts for.
  def sorts
    @sorts ||= [ *("starters" if appearances.any?(&:starter)), *("position" if appearances.any? { position(it) }), "last_name", "first_name", *(%w[youngest oldest] if @contest.begin_date && appearances.any? { it.player.birthdate }) ]
  end

  def appearances = @sides.flat_map(&:appearances)

  def ordered(entry)
    case @sort
    when "first_name" then by_name(entry.appearances, :display_name)
    when "position"
      by_name(entry.appearances, :sort_name).sort_by.with_index do |appearance, index|
        position = position(appearance)
        [ position&.lineup_order || Float::INFINITY, position&.abbreviation.to_s, appearance.starter ? 0 : 1, index ]
      end
    when "youngest", "oldest"
      known, unknown = by_name(entry.appearances, :sort_name).partition { it.player.birthdate }
      dated = known.sort_by.with_index { |appearance, index| [ appearance.player.birthdate.jd * (@sort == "youngest" ? -1 : 1), index ] }
      dated + unknown
    else by_name(entry.appearances, :sort_name)
    end
  end

  def by_name(appearances, name)
    appearances.sort_by { I18n.transliterate(it.player.public_send(name).to_s).downcase }
  end

  # Age on the day of the game.
  def age_of(player)
    return unless player.birthdate

    played, born = [ @contest.begin_date, player.birthdate ].map { it.strftime("%Y%m%d").to_i }
    (played - born) / 10_000
  end
end
