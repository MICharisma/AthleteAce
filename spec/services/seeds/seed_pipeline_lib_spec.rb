require "rails_helper"
require "tmpdir"
require Rails.root.join("db/seeds/athlete_ace_data/scripts/lib/seeders").to_s
require Rails.root.join("db/seeds/athlete_ace_data/scripts/lib/seed_catalog").to_s
require Rails.root.join("db/seeds/athlete_ace_data/scripts/lib/player_identity").to_s
require Rails.root.join("db/seeds/athlete_ace_data/scripts/lib/http_capture").to_s
require Rails.root.join("db/seeds/athlete_ace_data/scripts/build_espn_soccer").to_s

RSpec.describe "Seed pipeline shared libraries" do
  describe "SeedersLoader" do
    it "loads MICharismaSeeders from the workspace or MICHARISMA_SEEDERS_PATH" do
      expect(defined?(MICharismaSeeders::Reader)).to be_truthy
      expect(SeedersLoader.load!).to be(true)
    end
  end

  describe SeedCatalog do
    it "resolves canonical paths from schemas/catalog_layout.json" do
      expect(described_class::IDENTITY_TYPES).to include("Business", "Practice", "Protocol", "Topic")
      expect(described_class.canonical_path("Business", "BUSINESS-CALM")).to eq("catalog/businesses.yml")
      expect(described_class.canonical_path("Practice", "PRACTICE-MEDITATION")).to eq("catalog/practices.yml")
      expect(described_class.canonical_path("Protocol", "PROTOCOL-SILENT_BREATH")).to eq("catalog/practices.yml")
      expect(described_class.canonical_path("Topic", "TOPIC-MINDFULNESS")).to eq("catalog/topics.yml")
      expect(described_class.canonical_path("Campaign", "SOC-UCL-SEASON_2026_2027-TEAM-SOC-CLUB-ESPN_83"))
        .to eq("catalog/SOC/UCL/campaigns/2026_2027.yml")
      expect(described_class.canonical_path("Player", "PLAYER-KERR_STEVE")).to eq("catalog/players/K.yml")
      expect(described_class.canonical_path("Game", "BKT-NBA-GAME_1")).to be_nil
      expect { described_class.canonical_path("Team", "NYK") }.to raise_error(SeedCatalog::Unplaced)
    end

    it "normalizes tokens consistently while supporting transliterate: false for immutable historical codes" do
      expect(described_class.token("Martin Ødegaard")).to eq("MARTIN_ODEGAARD")
      expect(described_class.token("Groiß")).to eq("GROISS")
      expect(described_class.token("Belsø")).to eq("BELSO")
      expect(described_class.token("Belsø", transliterate: false)).to eq("BELS")
      expect(described_class.name_key("Alexander", "Sørloth")).to eq("ALEXANDERSORLOTH")
    end
  end

  describe PlayerIdentity do
    def player_row(code:, first:, last:, birthdate: nil, aliases: [], sport: "SPORT-SOC")
      attrs = { "first_name" => first, "last_name" => last }
      attrs["birthdate"] = birthdate if birthdate
      Data.define(:type, :code, :aliases, :attributes, :references, :scope).new(
        type: "Player",
        code: code,
        aliases: aliases,
        attributes: attrs,
        references: { "sport" => sport },
        scope: {}
      )
    end

    it "binds by provider alias, reviewed override, cross-league homonyms, and stops on unbound namesakes" do
      rows = [
        player_row(code: "SOC-EPL-PLAYER-SAKA_BUKAYO", first: "Bukayo", last: "Saka", aliases: [ "SOC-ESPN-PLAYER_100" ]),
        player_row(code: "SOC-EPL-PLAYER-SILVA_JOHN", first: "John", last: "Silva"),
        player_row(code: "SOC-EPL-PLAYER-RICE_DECLAN", first: "Declan", last: "Rice", aliases: [ "SOC-ESPN-PLAYER_200" ])
      ]
      catalog = described_class::Catalog.new(rows: rows, sport: "SPORT-SOC", alias_prefix: /\ASOC-ESPN-PLAYER_(.+)\z/)

      binder = described_class::Binder.new(
        catalog: catalog,
        prefix: "SOC-LALIGA-PLAYER-",
        source_suffix: ->(id) { "_SOURCE_ESPN_#{id}" },
        existing_basis: "existing_espn_id",
        overrides: {
          "300" => { "code" => "SOC-EPL-PLAYER-SILVA_JOHN", "basis" => "reviewed_match", "reason" => "Confirmed same player", "url" => "https://example.org" }
        },
        override_keys: %w[code url basis reason],
        check_unbound_namesakes: :stop,
        cross_league_homonyms: true
      )

      result = binder.bind([
        { "source_id" => "100", "first_name" => "Bukayo", "last_name" => "Saka", "display_name" => "Bukayo Saka" },
        { "source_id" => "300", "first_name" => "John", "last_name" => "Silva", "display_name" => "John Silva" },
        { "source_id" => "400", "first_name" => "Declan", "last_name" => "Rice", "display_name" => "Declan Rice" },
        { "source_id" => "500", "first_name" => "Lamine", "last_name" => "Yamal", "display_name" => "Lamine Yamal" }
      ])

      expect(result["100"]).to eq("code" => "SOC-EPL-PLAYER-SAKA_BUKAYO", "basis" => "existing_espn_id")
      expect(result["300"]).to eq("code" => "SOC-EPL-PLAYER-SILVA_JOHN", "url" => "https://example.org", "basis" => "reviewed_match", "reason" => "Confirmed same player")
      expect(result["400"]).to eq("code" => "SOC-LALIGA-PLAYER-RICE_DECLAN_SOURCE_ESPN_400", "basis" => "new")
      expect(result["500"]).to eq("code" => "SOC-LALIGA-PLAYER-YAMAL_LAMINE", "basis" => "new")

      expect do
        binder.bind([ { "source_id" => "999", "first_name" => "John", "last_name" => "Silva", "display_name" => "John Silva" } ])
      end.to raise_error(RuntimeError, /999.*SOC-EPL-PLAYER-SILVA_JOHN/m)
    end

    it "handles birthdate disambiguation, colliding new players, and refuses to overwrite bindings files" do
      nhl_key = ->(attrs) { SeedCatalog.name_key(attrs["last_name"], attrs["first_name"], separator: "_", transliterate: false) }
      rows = [
        player_row(code: "HCK-NHL-PLAYER-SMITH_JOHN", first: "John", last: "Smith", birthdate: "1995-03-10", sport: "SPORT-HCK"),
        player_row(code: "HCK-NHL-PLAYER-JONES_MARK", first: "Mark", last: "Jones", birthdate: "1990-01-01", sport: "SPORT-HCK")
      ]
      catalog = described_class::Catalog.new(rows: rows, sport: "SPORT-HCK", alias_prefix: /\AHCK-NHL-PLAYER_(\d+)\z/, name_key: nhl_key)
      binder = described_class::Binder.new(
        catalog: catalog,
        prefix: "HCK-NHL-PLAYER-",
        source_suffix: ->(id) { "_SOURCE_#{id}" },
        existing_basis: "existing_nhl_id",
        overrides: { "2" => { "code" => "new" } },
        override_keys: %w[code],
        allow_new_override: true,
        validate_override_in_catalog: true,
        check_unbound_namesakes: :birthdate,
        disambiguate_all_colliding_new: true,
        name_key: nhl_key,
        token: ->(v) { SeedCatalog.token(v, transliterate: false) }
      )

      result = binder.bind([
        { "source_id" => "1", "first_name" => "John", "last_name" => "Smith", "birthdate" => "1995-03-10" },
        { "source_id" => "2", "first_name" => "Mark", "last_name" => "Jones", "birthdate" => "1990-01-01" },
        { "source_id" => "3", "first_name" => "Alex", "last_name" => "Brown", "birthdate" => "1998-02-02" },
        { "source_id" => "4", "first_name" => "Alex", "last_name" => "Brown", "birthdate" => "1999-04-04" }
      ])

      expect(result["1"]).to eq("code" => "HCK-NHL-PLAYER-SMITH_JOHN", "basis" => "existing_name_and_birthdate")
      expect(result["2"]).to eq("code" => "HCK-NHL-PLAYER-JONES_MARK_SOURCE_2", "basis" => "new")
      expect(result["3"]).to eq("code" => "HCK-NHL-PLAYER-BROWN_ALEX_SOURCE_3", "basis" => "new")
      expect(result["4"]).to eq("code" => "HCK-NHL-PLAYER-BROWN_ALEX_SOURCE_4", "basis" => "new")

      Dir.mktmpdir do |dir|
        target = File.join(dir, "identity_bindings.json")
        binder.write_bindings(path: target, season: "2024", rule: "test", players: [
          { "source_id" => "1", "first_name" => "John", "last_name" => "Smith", "birthdate" => "1995-03-10" }
        ])
        expect do
          binder.write_bindings(path: target, season: "2024", rule: "test", players: [])
        end.to raise_error(RuntimeError, /bindings are reviewed once/)
      end
    end
  end

  describe HttpCapture::Client do
    def fake_response(klass, body, headers = {})
      code = klass == Net::HTTPOK ? "200" : klass == Net::HTTPTooManyRequests ? "429" : klass == Net::HTTPFound ? "302" : "500"
      Struct.new(:klass, :code, :body, :headers) do
        def is_a?(mod)
          mod == Net::HTTPSuccess ? klass == Net::HTTPOK : klass <= mod
        end

        def [](key) = headers[key]
        def fetch(key) = headers.fetch(key)
      end.new(klass, code, body, headers)
    end

    it "caches bodies on disk, follows redirects, honors rate limits, and raises on errors" do
      Dir.mktmpdir do |dir|
        calls = 0
        waits = []
        responder = method(:fake_response)
        allow(Net::HTTP).to receive(:start) do |host, _port, **_opts, &block|
          calls += 1
          http = Object.new
          http.define_singleton_method(:get) do |req_uri, _hdrs|
            if req_uri.include?("redirect")
              responder.call(Net::HTTPFound, "", "location" => "https://example.org/final")
            elsif req_uri.include?("retry") && calls == 1
              responder.call(Net::HTTPTooManyRequests, "slow down", "Retry-After" => "0")
            elsif req_uri.include?("boom")
              responder.call(Net::HTTPInternalServerError, "oops")
            else
              responder.call(Net::HTTPOK, { "ok" => true, "host" => host, "uri" => req_uri }.to_json)
            end
          end
          block.call(http)
        end

        client = described_class.new(cache_dir: dir, cache_ext: ".json", retries: 2, min_retry_after: 0, max_redirects: 3)
        expect(client.json("https://example.org/redirect")).to include("ok" => true, "uri" => "/final")
        expect(calls).to eq(2)
        expect(client.json("https://example.org/redirect")).to include("ok" => true)
        expect(calls).to eq(2)

        calls = 0
        expect(client.json("https://example.org/retry")).to include("ok" => true)
        expect(calls).to eq(2)

        error_client = described_class.new(retries: 0, backoff: ->(n) { waits << n; 0 })
        expect { error_client.get("https://example.org/boom") }.to raise_error(RuntimeError, /returned 500/)
      end
    end
  end

  describe EspnSoccerBuilder do
    it "emits Team records for relegated historical clubs without active Membership or Tenancy" do
      Dir.mktmpdir do |dir|
        sources = File.join(dir, "sources")
        output = File.join(dir, "output")
        library = File.join(dir, "library")
        FileUtils.mkdir_p([ File.join(sources, "2024_2025"), File.join(sources, "2025_2026"), library ])

        File.write(File.join(sources, "league.json"), JSON.pretty_generate(
          "code" => "SOC-LEAGUE-TEST",
          "segment" => "TEST",
          "name" => "Test League",
          "abbreviation" => "TST",
          "url" => "https://example.org/test",
          "jurisdiction" => "COUNTRY-ES",
          "source" => "https://example.org/source",
          "reviewed_on" => "2026-08-01"
        ))
        File.write(File.join(sources, "clubs.json"), JSON.pretty_generate(
          "league" => "SOC-LEAGUE-TEST",
          "clubs" => {
            "100" => { "name" => "Club Relegated", "abbreviation" => "REL" },
            "200" => { "name" => "Club Stayed", "abbreviation" => "STY" }
          }
        ))
        File.write(File.join(sources, "venues.json"), JSON.pretty_generate(
          "places" => {
            "states" => [ { "code" => "STATE-ES-MD", "name" => "Madrid", "abbreviation" => "MD", "country" => "COUNTRY-ES", "source" => "https://example.org/es" } ],
            "cities" => [ { "code" => "CITY-ES-MD-MADRID", "name" => "Madrid", "state" => "STATE-ES-MD" } ]
          },
          "venues" => [
            { "stadium" => "STADIUM-ES-MD-MADRID-OLD_GROUND", "name" => "Old Ground", "city" => "CITY-ES-MD-MADRID", "espn_ids" => [ "1" ], "new" => true },
            { "stadium" => "STADIUM-ES-MD-MADRID-NEW_GROUND", "name" => "New Ground", "city" => "CITY-ES-MD-MADRID", "espn_ids" => [ "2" ], "new" => true }
          ]
        ))

        File.write(File.join(sources, "2024_2025", "season.json"), JSON.pretty_generate(
          "season" => "2024_2025",
          "as_of" => "2025-06-01",
          "meaning" => "Test season",
          "espn_league" => "esp.1",
          "clubs" => [
            { "espn_id" => "100", "season_display_name" => "Club Relegated", "rank" => 18, "played" => 1, "wins" => 0, "draws" => 0, "losses" => 1, "goals_for" => 0, "goals_against" => 1, "points" => 0, "url" => "https://example.org/c/100", "standings_url" => "https://example.org/st/2024" },
            { "espn_id" => "200", "season_display_name" => "Club Stayed", "rank" => 1, "played" => 1, "wins" => 1, "draws" => 0, "losses" => 0, "goals_for" => 1, "goals_against" => 0, "points" => 3, "url" => "https://example.org/c/200", "standings_url" => "https://example.org/st/2024" }
          ],
          "players" => [
            { "source_id" => "1001", "first_name" => "Ana", "last_name" => "Perez", "display_name" => "Ana Perez" },
            { "source_id" => "2002", "first_name" => "Luis", "last_name" => "Gomez", "display_name" => "Luis Gomez" }
          ],
          "matches" => [
            {
              "id" => "10",
              "date" => "2024-09-01",
              "home" => "100",
              "neutral_site" => false,
              "venue" => { "id" => "1" },
              "appearances" => { "100" => [ { "id" => "1001", "starter" => true, "position" => "F", "jersey" => "9" } ] }
            },
            {
              "id" => "11",
              "date" => "2025-05-01",
              "home" => "200",
              "neutral_site" => false,
              "venue" => { "id" => "2" },
              "appearances" => { "200" => [ { "id" => "2002", "starter" => true, "position" => "M", "jersey" => "8" } ] }
            }
          ],
          "season_totals" => {}
        ))
        File.write(File.join(sources, "2024_2025", "identity_bindings.json"), JSON.pretty_generate(
          "season" => "2024_2025",
          "bindings" => {
            "1001" => { "code" => "SOC-TEST-PLAYER-PEREZ_ANA", "basis" => "new" },
            "2002" => { "code" => "SOC-TEST-PLAYER-GOMEZ_LUIS", "basis" => "new" }
          }
        ))

        File.write(File.join(sources, "2025_2026", "season.json"), JSON.pretty_generate(
          "season" => "2025_2026",
          "as_of" => "2026-06-01",
          "meaning" => "Test season",
          "espn_league" => "esp.1",
          "next_season" => { "season" => "2026_2027", "url" => "https://example.org/next", "clubs" => [ "200" ] },
          "clubs" => [
            { "espn_id" => "200", "season_display_name" => "Club Stayed", "rank" => 1, "played" => 2, "wins" => 2, "draws" => 0, "losses" => 0, "goals_for" => 2, "goals_against" => 0, "points" => 6, "url" => "https://example.org/c/200", "standings_url" => "https://example.org/st/2025" }
          ],
          "players" => [
            { "source_id" => "2002", "first_name" => "Luis", "last_name" => "Gomez", "display_name" => "Luis Gomez" }
          ],
          "matches" => [
            {
              "id" => "20",
              "date" => "2025-09-01",
              "home" => "200",
              "neutral_site" => false,
              "venue" => { "id" => "2" },
              "appearances" => { "200" => [ { "id" => "2002", "starter" => true, "position" => "M", "jersey" => "8" } ] }
            },
            {
              "id" => "21",
              "date" => "2026-05-01",
              "home" => "200",
              "neutral_site" => false,
              "venue" => { "id" => "2" },
              "appearances" => { "200" => [] }
            }
          ],
          "season_totals" => {}
        ))
        File.write(File.join(sources, "2025_2026", "identity_bindings.json"), JSON.pretty_generate(
          "season" => "2025_2026",
          "bindings" => {
            "2002" => { "code" => "SOC-TEST-PLAYER-GOMEZ_LUIS", "basis" => "existing_espn_id" }
          }
        ))

        empty_overrides = TeamIdentity::Resolver.new
        described_class.new(league: "test", sources: sources, output: output, library: library, overrides: empty_overrides).run
        expect { described_class.new(league: "test", check: true, sources: sources, output: output, library: library, overrides: empty_overrides).run }.not_to raise_error

        clubs_yaml = YAML.safe_load(File.read(File.join(library, "catalog/SOC/clubs.yml"))).fetch("records")
        expect(clubs_yaml.map { it.fetch("code") }).to contain_exactly("SOC-CLUB-ESPN_100", "SOC-CLUB-ESPN_200")

        foundation_path = File.join(dir, "foundation.yml")
        File.write(foundation_path, YAML.dump(
          "format" => "micharisma-seeds/v1",
          "namespace" => "MIC",
          "catalog" => "ALA",
          "records" => [
            { "type" => "Sport", "code" => "SPORT-SOC", "attributes" => { "name" => "Soccer" }, "references" => {} },
            { "type" => "Country", "code" => "COUNTRY-ES", "attributes" => { "name" => "Spain", "abbreviation" => "ES" }, "references" => {} },
            { "type" => "Year", "code" => "YEAR-2024", "attributes" => { "number" => 2024 }, "references" => {} },
            { "type" => "Year", "code" => "YEAR-2025", "attributes" => { "number" => 2025 }, "references" => {} }
          ]
        ))

        import_paths = [ foundation_path ] + Dir.glob(File.join(library, "**/*.{yaml,yml}")).sort + Dir.glob(File.join(output, "**/*.yaml")).sort
        first_run = Seeds::LibraryImporter.new.call(import_paths)
        expect(first_run[:conflicts]).to be_empty

        replay = Seeds::LibraryImporter.new.call(import_paths)
        expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])

        relegated = Team.find_by!(entity_code: "SOC-CLUB-ESPN_100")
        stayed = Team.find_by!(entity_code: "SOC-CLUB-ESPN_200")
        expect(relegated.active_membership).to be_nil
        expect(relegated.tenancies).to be_empty
        expect(stayed.active_membership).to be_present
        expect(stayed.tenancies).to be_present
      end
    end
  end
end
