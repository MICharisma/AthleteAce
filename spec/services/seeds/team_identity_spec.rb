require "rails_helper"
require "tmpdir"
require Rails.root.join("db/seeds/athlete_ace_data/scripts/lib/team_identity").to_s
require Rails.root.join("db/seeds/athlete_ace_data/scripts/build_wnba").to_s

RSpec.describe TeamIdentity do
  let(:rule_class) { described_class::Rule }
  let(:resolver_class) { described_class::Resolver }

  def rule(source_id:, team_code:, provider: "espn", league: "BKT-LEAGUE-WNBA", from: nil, through: nil, details: {})
    rule_class.new(source_id: source_id, team_code: team_code, provider: provider, league: league, from: from, through: through, details: details)
  end

  it "parses season years from integers, year strings, split labels, and season codes" do
    expect(described_class.season_year(2016)).to eq(2016)
    expect(described_class.season_year("2016")).to eq(2016)
    expect(described_class.season_year("2007_2008")).to eq(2007)
    expect(described_class.season_year("BKT-WNBA-SEASON_2016")).to eq(2016)
    expect(described_class.season_year("HCK-NHL-SEASON_2007_2008")).to eq(2007)
    expect { described_class.season_year("spring") }.to raise_error(ArgumentError, /Cannot parse season year/)
  end

  it "rejects invalid team codes and overlapping rules" do
    expect { described_class.validate_team_code!("HOU_1997") }.to raise_error(described_class::InvalidRule, /Invalid Team code/)
    expect { described_class.validate_team_code!("BKT-WNBA-SEASON_2016") }.to raise_error(described_class::InvalidRule, /Invalid Team code/)

    expect do
      resolver_class.new([
        rule(source_id: "18", team_code: "BKT-WNBA-TEAM-HOU_1997", from: 1997, through: 2008),
        rule(source_id: "18", team_code: "BKT-WNBA-TEAM-CON", from: 2008, through: 2026)
      ])
    end.to raise_error(described_class::AmbiguousMatch, /Overlapping bounded rules/)

    expect do
      resolver_class.new([
        rule(source_id: "18", team_code: "BKT-WNBA-TEAM-HOU_1997"),
        rule(source_id: "18", team_code: "BKT-WNBA-TEAM-CON")
      ])
    end.to raise_error(described_class::AmbiguousMatch, /Multiple unbounded rules/)
  end

  it "resolves bounded overrides ahead of unbounded defaults and gates global aliases" do
    resolver = resolver_class.new([
      rule(source_id: "18", team_code: "BKT-WNBA-TEAM-CON"),
      rule(source_id: "18", team_code: "BKT-WNBA-TEAM-HOU_1997", from: 1997, through: 2008),
      rule(source_id: "19", team_code: "BKT-WNBA-TEAM-CHI")
    ])

    expect(resolver.team_code("18", season: "2008", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-HOU_1997")
    expect(resolver.team_code("18", season: "BKT-WNBA-SEASON_2026", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-CON")
    expect(resolver.team_code("19", season: "2025_2026", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-CHI")

    expect(resolver.reused_source_id?("18", provider: "espn", league: "BKT-LEAGUE-WNBA")).to be(true)
    expect(resolver.alias_safe?("18", "BKT-WNBA-TEAM-CON", provider: "espn", league: "BKT-LEAGUE-WNBA")).to be(false)
    expect(resolver.alias_safe?("19", "BKT-WNBA-TEAM-CHI", provider: "espn", league: "BKT-LEAGUE-WNBA")).to be(true)
    expect(resolver.permanent_source_ids_for("BKT-WNBA-TEAM-CON", provider: "espn", league: "BKT-LEAGUE-WNBA")).to be_empty
    expect(resolver.permanent_source_ids_for("BKT-WNBA-TEAM-CHI", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq([ "19" ])
  end

  it "resolves WNBA espn and wnba provider IDs across seasons and eras" do
    resolver = resolver_class.from_wnba_teams({
      "17" => {
        "code" => "LVA",
        "territory" => "Las Vegas",
        "mascot" => "Aces",
        "wnba_team_id" => 1611661319,
        "seasons" => {
          "2016" => { "code" => "SAS", "territory" => "San Antonio", "mascot" => "Stars" }
        }
      },
      "18" => {
        "code" => "CON",
        "territory" => "Connecticut",
        "mascot" => "Sun",
        "wnba_team_id" => 1611661316,
        "eras" => [
          { "from" => 1997, "through" => 2008, "team_code" => "BKT-WNBA-TEAM-HOU_1997", "code" => "HOU", "territory" => "Houston", "mascot" => "Comets" },
          { "provider" => "wnba", "from" => 1997, "through" => 2008, "team_code" => "BKT-WNBA-TEAM-HOU_1997", "code" => "HOU", "territory" => "Houston", "mascot" => "Comets" }
        ]
      }
    })

    stars = resolver.resolve("17", season: "2016", provider: "espn", league: "BKT-LEAGUE-WNBA")
    expect(stars.team_code).to eq("BKT-WNBA-TEAM-LVA")
    expect(stars.details.fetch("territory")).to eq("San Antonio")
    expect(resolver.team_code("1611661319", season: "2016", provider: "wnba", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-LVA")

    expect(resolver.team_code("18", season: "2008", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-HOU_1997")
    expect(resolver.team_code("1611661316", season: "1997", provider: "wnba", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-HOU_1997")
    expect(resolver.team_code("18", season: "2026", provider: "espn", league: "BKT-LEAGUE-WNBA")).to eq("BKT-WNBA-TEAM-CON")
  end

  it "matches F1 constructor rules and alias safety from constructor_teams.json" do
    doc = JSON.parse(File.read(Rails.root.join("db/seeds/athlete_ace_data/sources/f1/constructor_teams.json")))
    resolver = resolver_class.from_constructor_teams(doc)

    expect(resolver.team_code("alfa", season: "1950", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-ALFA_ROMEO_1950")
    expect(resolver.team_code("alfa", season: "1963", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-ALFA_SPECIAL")
    expect(resolver.team_code("alfa", season: "1979", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-ALFA_ROMEO_1979")
    expect(resolver.team_code("alfa", season: "2022", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-AUDI")
    expect(resolver.team_code("renault", season: "1980", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-RENAULT_1977")
    expect(resolver.team_code("renault", season: "2005", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq("MOT-F1-TEAM-ALPINE")

    expect(resolver.permanent_source_ids_for("MOT-F1-TEAM-ALPINE", provider: "jolpica", league: "MOT-LEAGUE-F1")).to eq(%w[alpine benetton lotus_f1 toleman])
    expect(resolver.reused_source_id?("renault", provider: "jolpica", league: "MOT-LEAGUE-F1")).to be(true)
  end

  it "emits historical WNBA Teams for reused provider IDs and imports/replays cleanly" do
    Dir.mktmpdir do |dir|
      sources = File.join(dir, "sources")
      output = File.join(dir, "output")
      library = File.join(dir, "library")
      FileUtils.mkdir_p([ File.join(sources, "2008"), File.join(sources, "2026"), library ])

      teams = {
        "teams" => {
          "18" => {
            "code" => "CON",
            "territory" => "Connecticut",
            "mascot" => "Sun",
            "basketball_reference" => "CON",
            "eras" => [
              {
                "from" => 1997,
                "through" => 2008,
                "team_code" => "BKT-WNBA-TEAM-HOU_1997",
                "code" => "HOU",
                "territory" => "Houston",
                "mascot" => "Comets",
                "basketball_reference" => "HOU"
              }
            ]
          }
        }
      }
      File.write(File.join(sources, "teams.json"), JSON.pretty_generate(teams))

      venues = {
        "places" => {
          "states" => [
            { "code" => "STATE-US-TX", "name" => "Texas", "abbreviation" => "TX", "country" => "COUNTRY-US", "source" => "https://example.org/tx" },
            { "code" => "STATE-US-CT", "name" => "Connecticut", "abbreviation" => "CT", "country" => "COUNTRY-US", "source" => "https://example.org/ct" }
          ],
          "cities" => [
            { "code" => "CITY-US-TX-HOUSTON", "name" => "Houston", "state" => "STATE-US-TX" },
            { "code" => "CITY-US-CT-UNCASVILLE", "name" => "Uncasville", "state" => "STATE-US-CT" }
          ]
        },
        "venues" => [
          { "stadium" => "STADIUM-US-TX-HOUSTON-TOYOTA_CENTER", "name" => "Toyota Center", "city" => "CITY-US-TX-HOUSTON", "names" => [ "Toyota Center" ], "new" => true },
          { "stadium" => "STADIUM-US-CT-UNCASVILLE-MOHEGAN_SUN_ARENA", "name" => "Mohegan Sun Arena", "city" => "CITY-US-CT-UNCASVILLE", "names" => [ "Mohegan Sun Arena" ], "new" => true }
        ]
      }
      File.write(File.join(sources, "venues.json"), JSON.pretty_generate(venues))

      write_season = lambda do |season:, display_name:, bbref_code:, venue_name:, date:, player_id:, first_name:, last_name:, player_code:|
        season_doc = {
          "provider" => "espn",
          "league" => "WNBA",
          "season" => season,
          "as_of" => "#{season}-10-01",
          "meaning" => "Test capture",
          "teams" => [
            {
              "espn_id" => "18",
              "conference" => "Eastern Conference",
              "season_display_name" => display_name,
              "wins" => 20,
              "losses" => 14,
              "url" => "https://example.org/teams/18/#{season}"
            }
          ],
          "players" => [
            {
              "source_id" => player_id,
              "first_name" => first_name,
              "last_name" => last_name,
              "display_name" => "#{first_name} #{last_name}"
            }
          ],
          "games" => [
            {
              "id" => "#{season}01",
              "date" => date,
              "season_type" => "regular_season",
              "home" => "18",
              "neutral_site" => false,
              "venue" => { "name" => venue_name },
              "appearances" => { "18" => [ { "id" => player_id, "jersey" => "14", "position" => "F" } ] }
            },
            {
              "id" => "#{season}02",
              "date" => "#{season}-09-05",
              "season_type" => "regular_season",
              "home" => "18",
              "neutral_site" => false,
              "venue" => { "name" => venue_name },
              "appearances" => { "18" => [] }
            },
            {
              "id" => "#{season}03",
              "date" => "#{season}-09-20",
              "season_type" => "playoffs",
              "home" => "18",
              "neutral_site" => false,
              "venue" => { "name" => venue_name },
              "appearances" => { "18" => [ { "id" => player_id, "jersey" => "14", "position" => "F" } ] }
            }
          ],
          "basketball_reference" => {
            "url" => "https://example.org/bbref/#{season}",
            "rows" => [ { "team" => bbref_code, "name" => "#{first_name} #{last_name}", "games" => 1 } ]
          }
        }
        File.write(File.join(sources, season, "season.json"), JSON.pretty_generate(season_doc))
        bindings_doc = {
          "season" => season,
          "bindings" => { player_id => { "code" => player_code, "basis" => "new" } }
        }
        File.write(File.join(sources, season, "identity_bindings.json"), JSON.pretty_generate(bindings_doc))
      end

      write_season.call(
        season: "2008",
        display_name: "Houston Comets",
        bbref_code: "HOU",
        venue_name: "Toyota Center",
        date: "2008-05-20",
        player_id: "1001",
        first_name: "Tina",
        last_name: "Thompson",
        player_code: "BKT-WNBA-PLAYER-THOMPSON_TINA"
      )
      write_season.call(
        season: "2026",
        display_name: "Connecticut Sun",
        bbref_code: "CON",
        venue_name: "Mohegan Sun Arena",
        date: "2026-05-15",
        player_id: "2002",
        first_name: "Marina",
        last_name: "Mabrey",
        player_code: "BKT-WNBA-PLAYER-MABREY_MARINA"
      )

      empty_overrides = resolver_class.new
      WnbaBuilder.new(sources: sources, output: output, library: library, overrides: empty_overrides).run
      expect { WnbaBuilder.new(check: true, sources: sources, output: output, library: library, overrides: empty_overrides).run }.not_to raise_error

      teams_yaml = YAML.safe_load(File.read(File.join(library, "catalog/BKT/WNBA/teams.yml"))).fetch("records")
      expect(teams_yaml.map { it.fetch("code") }).to contain_exactly("BKT-WNBA-TEAM-CON", "BKT-WNBA-TEAM-HOU_1997")

      foundation_path = File.join(dir, "foundation.yml")
      File.write(foundation_path, YAML.dump(
        "format" => "micharisma-seeds/v1",
        "namespace" => "MIC",
        "catalog" => "ALA",
        "records" => [
          { "type" => "Sport", "code" => "SPORT-BKT", "attributes" => { "name" => "Basketball" }, "references" => {} },
          { "type" => "Country", "code" => "COUNTRY-US", "attributes" => { "name" => "United States", "abbreviation" => "US" }, "references" => {} },
          { "type" => "Year", "code" => "YEAR-2008", "attributes" => { "number" => 2008 }, "references" => {} },
          { "type" => "Year", "code" => "YEAR-2026", "attributes" => { "number" => 2026 }, "references" => {} }
        ]
      ))

      import_paths = [ foundation_path ] + Dir.glob(File.join(library, "**/*.{yaml,yml}")).sort + Dir.glob(File.join(output, "**/*.yaml")).sort
      first_run = Seeds::LibraryImporter.new.call(import_paths)
      expect(first_run[:conflicts]).to be_empty

      replay = Seeds::LibraryImporter.new.call(import_paths)
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])

      comets = Team.find_by!(entity_code: "BKT-WNBA-TEAM-HOU_1997")
      sun = Team.find_by!(entity_code: "BKT-WNBA-TEAM-CON")
      expect(comets.name).to eq("Houston Comets")
      expect(comets.active_membership).to be_nil
      expect(comets.tenancies).to be_empty
      expect(comets.campaigns.sole.display_name).to eq("Houston Comets")
      expect(sun.active_membership).to be_present
      expect(sun.tenancies).to be_present
    end
  end
end
