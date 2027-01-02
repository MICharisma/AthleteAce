class Games::Lineups < ApplicationComponent
  register_output_helper :entity_avatar

  PORTRAITS = { captures: { shot: { image_attachment: :blob } }, figure: [ :main_character_names, { primary_portrait: { file_attachment: :blob } } ] }.freeze

  def initialize(contest, sort: nil)
    @contest = contest
    @sides = contest.contestants.includes(campaign: [ :season, { team: HasLogos::DISPLAY_LOGOS } ], appearances: { player: PORTRAITS })
      .sort_by { [ { "away" => 0, "home" => 1 }.fetch(it.side, 2), it.campaign.name ] }
    @sort = sorts.include?(sort) ? sort : sorts.first
  end

  def view_template
    section(class: "contest-appearances") do
      nav(class: "history-tabs lineup-sorts", aria: { label: t("games.lineups.sort_label") }) do
        sorts.each do |sort|
          link_to t("games.lineups.sorts.#{sort}"), game_path(@contest, sort: (sort unless sort == sorts.first)),
            aria: { current: ("page" if sort == @sort) }, data: { turbo_action: "replace" }
        end
      end
      div(class: "lineups") { @sides.each { side it } }
    end
  end

  private

  def side(entry)
    section(class: "lineup") do
      header(class: "lineup-team") do
        entity_avatar entry.campaign.team
        div do
          h2(class: "section-title") { link_to entry.campaign.name, team_path(entry.campaign.team) }
          p(class: "round-caption") { t("games.lineups.players", count: entry.appearances.size) }
        end
      end
      if @sort == "starters"
        starters, others = ordered(entry).partition(&:starter)
        group "starters", starters
        group "others", others
      else
        players ordered(entry)
      end
    end
  end

  def group(name, appearances)
    return if appearances.empty?

    h3(class: "eyebrow") { t("games.lineups.#{name}") }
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
    [ (t("games.lineups.starter") if appearance.starter && @sort != "starters"), (t("games.lineups.age", age: age) if age) ].compact.join(" · ")
  end

  # Ages need a birthdate for somebody, and starters need a side that says who started.
  def sorts
    @sorts ||= [ *("starters" if appearances.any?(&:starter)), "last_name", "first_name", *(%w[youngest oldest] if @contest.begin_date && appearances.any? { it.player.birthdate }) ]
  end

  def appearances = @sides.flat_map(&:appearances)

  def ordered(entry)
    case @sort
    when "first_name" then by_name(entry.appearances, :display_name)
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
