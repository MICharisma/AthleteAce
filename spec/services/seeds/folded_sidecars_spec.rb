require "rails_helper"
require "tmpdir"

RSpec.describe "Folded sidecars and fill-when-blank import" do
  def write_manifest(dir, records, name: "manifest.yml")
    path = File.join(dir, name)
    File.write(path, YAML.dump(
      "format" => "micharisma-seeds/v1",
      "namespace" => "MIC",
      "catalog" => "ALA",
      "records" => records
    ))
    path
  end

  it "fills blank attributes and references on existing records without overwriting non-blank or false values" do
    league = create(:league, entity_code: "BKT-LEAGUE-NBA")
    city = create(:city, entity_code: "CITY-US-NY-NEW_YORK")
    msg = create(:stadium, name: "Madison Square Garden", city: city, entity_code: "STADIUM-US-NY-NEW_YORK-MADISON_SQUARE_GARDEN")
    team = create(:team, league: league, territory: "New York", mascot: "Knicks", abbreviation: "NYK", entity_code: "BKT-NBA-TEAM-NYK")
    season = create(:season, league: league, entity_code: "BKT-NBA-SEASON_2026_2027")
    campaign = Campaign.create!(team: team, season: season, entity_code: "BKT-NBA-SEASON_2026_2027-TEAM-NYK")
    player = create(:player, first_name: "Jalen", last_name: "Brunson", sport: league.sport, entity_code: "BKT-NBA-PLAYER-BRUNSON_JALEN")
    inactive_membership = Membership.create!(team: team, league: league, active: false, entity_code: "BKT-NBA-TEAM-NYK-MEMBERSHIP-2026")
    game = Game.create!(name: "BOS at NYK", context: league, season: season, entity_code: "HCK-NHL-GAME_1")
    away = Contestant.create!(contest: game, campaign: campaign, entity_code: "HCK-NHL-GAME_1-AWAY")

    Dir.mktmpdir do |dir|
      path = write_manifest(dir, [
        { "type" => "League", "code" => league.entity_code },
        { "type" => "Team", "code" => team.entity_code,
          "attributes" => { "territory" => "New York", "mascot" => "Knicks", "primary_color" => "#006BB6", "secondary_color" => "#F58426" },
          "references" => { "league" => league.entity_code, "stadium" => msg.entity_code } },
        { "type" => "Campaign", "code" => campaign.entity_code,
          "references" => { "team" => team.entity_code, "season" => season.entity_code, "stadium" => msg.entity_code, "city" => city.entity_code } },
        { "type" => "Player", "code" => player.entity_code,
          "attributes" => { "first_name" => "Jalen", "last_name" => "Brunson", "photo_urls" => [ "https://cdn.nba.com/headshots/nba/latest/1040x760/1628973.png" ] },
          "references" => { "sport" => league.sport.entity_code || create_sport_code(league.sport) } },
        { "type" => "Contestant", "code" => away.entity_code,
          "attributes" => { "side" => "away" },
          "references" => { "contest" => game.entity_code, "campaign" => campaign.entity_code } },
        { "type" => "Game", "code" => game.entity_code,
          "references" => { "context" => league.entity_code, "season" => season.entity_code, "stadium" => msg.entity_code } }
      ])

      membership_path = write_manifest(dir, [
        { "type" => "Membership", "code" => inactive_membership.entity_code,
          "attributes" => { "active" => true },
          "references" => { "team" => team.entity_code, "league" => league.entity_code } }
      ], name: "membership.yml")

      report = Seeds::LibraryImporter.new.call([ path ])
      expect(report[:conflicts]).to be_empty
      expect(report[:updated]).to contain_exactly(team.entity_code, campaign.entity_code, player.entity_code, away.entity_code, game.entity_code)
      expect(team.reload.attributes.slice("primary_color", "secondary_color", "text_color")).to eq(
        "primary_color" => "#006BB6", "secondary_color" => "#F58426", "text_color" => "#FFFFFF"
      )
      expect(team.stadium).to eq(msg)
      expect([ campaign.reload.stadium, campaign.city ]).to eq([ msg, city ])
      expect(player.reload.photo_urls).to eq([ "https://cdn.nba.com/headshots/nba/latest/1040x760/1628973.png" ])
      expect([ game.reload.stadium, away.reload.side ]).to eq([ msg, "away" ])

      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:updated], replay[:conflicts] ]).to eq([ [], [], [] ])

      conflict_report = Seeds::LibraryImporter.new.call([ membership_path ])
      expect(conflict_report[:updated]).to be_empty
      expect(conflict_report[:conflicts].map { |row| row[:code] }).to eq([ inactive_membership.entity_code ])
      expect(inactive_membership.reload.active).to be(false)
    end
  end

  it "refuses to fill blank fields on a record when another field conflicts, and honors fill_blanks: false" do
    league = create(:league, entity_code: "BKT-LEAGUE-NBA")
    chosen = create(:stadium, entity_code: "STADIUM-CHOSEN")
    other = create(:stadium, entity_code: "STADIUM-OTHER")
    team = create(:team, league: league, stadium: chosen, primary_color: nil, entity_code: "BKT-NBA-TEAM-NYK")

    Dir.mktmpdir do |dir|
      conflict_path = write_manifest(dir, [
        { "type" => "Team", "code" => team.entity_code,
          "attributes" => { "primary_color" => "#006BB6" },
          "references" => { "league" => league.entity_code, "stadium" => other.entity_code } }
      ], name: "conflict.yml")

      report = Seeds::LibraryImporter.new.call([ conflict_path ])
      expect(report[:updated]).to be_empty
      expect(report[:conflicts].sole[:code]).to eq(team.entity_code)
      expect(team.reload.stadium).to eq(chosen)
      expect(team.primary_color).to be_nil

      strict_path = write_manifest(dir, [
        { "type" => "Team", "code" => team.entity_code,
          "attributes" => { "primary_color" => "#006BB6" },
          "references" => { "league" => league.entity_code } }
      ], name: "strict.yml")

      strict_report = Seeds::LibraryImporter.new(fill_blanks: false).call([ strict_path ])
      expect(strict_report[:updated]).to be_empty
      expect(strict_report[:conflicts].sole[:code]).to eq(team.entity_code)
      expect(team.reload.primary_color).to be_nil
    end
  end

  def create_sport_code(sport)
    code = "SPORT-BKT"
    sport.update!(entity_code: code)
    code
  end

  it "imports all 17 NBA photos, 117 team palettes, and 174 home venues directly from canonical YAML", :seed_library do
    data_root = Rails.root.join("db/seeds/athlete_ace_data")
    library = data_root.join("yaml")
    registry = MICharismaSeeders::SequenceRegistry.read(library.join("entity_sequences.yaml"))
    importer = Seeds::LibraryImporter.new(registry: registry)

    bindings = JSON.parse(data_root.join("sources/geography_2026/bindings.json").read).fetch("teams")
    photo_entries = JSON.parse(data_root.join("sources/nba_player_photos.json").read).fetch("players")
    palette_entries = {
      "basketball/USA/NBA/teams.json" => "BKT-NBA",
      "football/USA/NFL/teams.json" => "FTB-NFL",
      "hockey/USA/NHL/teams.json" => "HCK-NHL",
      "soccer/united_kingdom/Premier_League/team_palettes.json" => "SOC-EPL"
    }.flat_map do |rel, prefix|
      JSON.parse(data_root.join("sports", rel).read).fetch("teams").map do |entry|
        [ "#{prefix}-TEAM-#{entry.fetch('abbreviation')}", entry ]
      end
    end

    paths = Dir.glob(library.join("catalog/**/*.{yaml,yml}")).sort
    rows = importer.read(paths)
    by_code = Hash.new { |hash, key| hash[key] = [] }
    rows.each { |row| ([ row.code ] + row.aliases).each { |c| by_code[c] << row } }

    seed_codes = bindings.flat_map { |b| [ b.fetch("team"), b.fetch("campaign") ] } +
      palette_entries.map(&:first) +
      photo_entries.map { |p| p.fetch("code") }

    selected = {}
    pending = seed_codes.flat_map do |code|
      matches = by_code[code]
      raise "Missing catalog record for #{code}" if matches.empty?
      matches
    end
    until pending.empty?
      row = pending.shift
      next if selected.key?(row.location)

      selected[row.location] = row
      (row.references.values + row.scope.values).each do |ref|
        ref_code = ref.is_a?(Hash) ? ref.fetch("code") : ref
        pending.concat(by_code[ref_code])
      end
    end

    Dir.mktmpdir do |dir|
      manifest_path = File.join(dir, "catalog_subset.json")
      Seeds::BatchClosure.write(selected.values, manifest_path)
      first = importer.call([ manifest_path ])
      expect(first[:conflicts]).to be_empty

      photo_entries.each do |entry|
        player = importer.resolve_code("Player", entry.fetch("code"))
        expect(player.photo_urls).to eq([ entry.fetch("photo_url") ])
      end

      palette_entries.each do |code, entry|
        team = importer.resolve_code("Team", code)
        expect(team.primary_color).to eq(entry.fetch("primary_color").upcase)
        expect(team.secondary_color).to eq(entry["secondary_color"]&.upcase)
        expect(team.text_color).to eq(TeamPalette.text_color(team.primary_color))
      end

      bindings.each do |entry|
        campaign = importer.resolve_code("Campaign", entry.fetch("campaign"))
        expect(campaign.stadium.entity_code).to eq(entry.fetch("stadium"))
        expect(campaign.city.entity_code).to eq(entry.fetch("city"))
        expect(campaign.team.stadium).to eq(campaign.stadium)
      end

      %w[MA-BOSTON-TD_GARDEN MI-DETROIT-LITTLE_CAESARS_ARENA NJ-EAST_RUTHERFORD-METLIFE_STADIUM CA-INGLEWOOD-SOFI_STADIUM].each do |suffix|
        expect(Stadium.find_by!(entity_code: "STADIUM-US-#{suffix}").teams.count).to eq(2)
      end

      replay = importer.call([ manifest_path ])
      expect([ replay[:created], replay[:updated], replay[:conflicts] ]).to eq([ [], [], [] ])
    end
  end

  it "imports all 1,344 2026-27 NHL game venues and home/away sides directly from nhl.yaml", :seed_library do
    data_root = Rails.root.join("db/seeds/athlete_ace_data")
    bindings = JSON.parse(data_root.join("sources/nhl_venues_2026/bindings.json").read).fetch("games")
    rows = Seeds::BatchClosure.new.rows("coverage_2026/nhl.yaml")

    Dir.mktmpdir do |dir|
      path = Seeds::BatchClosure.write(rows, File.join(dir, "nhl.json"))
      first = Seeds::LibraryImporter.new.call([ path ])
      expect(first[:conflicts]).to be_empty

      expect(Game.count).to eq(1344)
      bindings.each do |entry|
        game = Game.find_by!(entity_code: entry.fetch("game"))
        expect(game.stadium&.entity_code).to eq(entry.fetch("stadium"))
        expect(Contestant.find_by!(entity_code: entry.fetch("home")).side).to eq("home")
        expect(Contestant.find_by!(entity_code: entry.fetch("away")).side).to eq("away")
      end

      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:updated], replay[:conflicts] ]).to eq([ [], [], [] ])
    end
  end
end
