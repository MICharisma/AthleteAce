require "rails_helper"
require "rake"
require "tmpdir"
require "net/http"

RSpec.describe "seeds:import" do
  it "ingests a newly imported pinned file and replays without another download" do
    team = create :team, entity_code: "BKT-NBA-TEAM-HARBOR"
    bytes = '<svg xmlns="http://www.w3.org/2000/svg"><circle r="10"/></svg>'
    reply = Net::HTTPOK.new "1.1", "200", "OK"
    http = instance_double Net::HTTP
    allow(Net::HTTP).to receive(:start).and_yield http
    expect(http).to receive(:request_get).once.with("/MICharisma/athlete_ace_media/#{'a' * 40}/logos/harbor.svg").and_yield reply
    allow(reply).to receive(:read_body).and_yield bytes

    Dir.mktmpdir "seed-library" do |directory|
      root = Pathname.new(directory).join("yaml")
      root.mkpath
      FileUtils.cp Rails.root.join("db/seeds/athlete_ace_data/yaml/entity_sequences.yaml"), root
      root.join("logos.yml").write YAML.dump({ "format" => "micharisma-seeds/v1", "namespace" => "MIC", "catalog" => "ALA", "records" => [
        { "type" => "Team", "code" => team.entity_code },
        { "type" => "Logo", "code" => "HARBOR-LOGO", "attributes" => { "name" => "Harbor Athletics mark" }, "references" => { "owner" => team.entity_code } },
        { "type" => "AssetRepresentation", "code" => "HARBOR-LOGO-SVG", "references" => { "subject" => "HARBOR-LOGO" },
          "attributes" => { "canonical_path" => "media/logos/harbor.svg", "file_format" => "svg", "view" => "default", "content_type" => "image/svg+xml",
            "byte_size" => bytes.bytesize, "sha256" => Digest::SHA256.hexdigest(bytes) },
          "source" => { "github" => { "repository" => "MICharisma/athlete_ace_media", "commit" => "a" * 40, "path" => "logos/harbor.svg" } } }
      ] })
      Rails.application.load_tasks unless Rake::Task.task_defined? "seeds:import"
      output = StringIO.new
      original_output, original_root = $stdout, ENV["SEED_LIBRARY_ROOT"]
      begin
        $stdout = output
        ENV["SEED_LIBRARY_ROOT"] = root.to_s
        2.times do
          %w[seeds:import seeds:current_teams seeds:assets:import].each { |name| Rake::Task[name].reenable }
          Rake::Task["seeds:import"].invoke
        end
        expect(AssetRepresentation.sole.file.download).to eq bytes
        expect(ActiveStorage::Attachment.count).to eq 1
        expect(output.string).to include('{"assets":{"imported":1,"unchanged":0}}', '{"assets":{"imported":0,"unchanged":1}}')
      ensure
        AssetRepresentation.find_each { |asset| asset.file.purge }
        $stdout = original_output
        ENV["SEED_LIBRARY_ROOT"] = original_root
      end
    end
  end

  it "imports photos, team palettes, home venues, and game venues directly from YAML and fills blanks on replay" do
    url = "https://cdn.nba.com/headshots/nba/latest/1040x760/1628973.png"
    Dir.mktmpdir("seed-library") do |directory|
      root = Pathname.new(directory)
      library = root.join("yaml")
      library.mkpath
      FileUtils.cp(Rails.root.join("db/seeds/athlete_ace_data/yaml/entity_sequences.yaml"), library)
      library.join("base.yaml").write(YAML.dump("format" => "micharisma-seeds/v1", "namespace" => "MIC", "catalog" => "ALA", "records" => [
        { "type" => "Country", "code" => "COUNTRY-US", "attributes" => { "name" => "United States", "abbreviation" => "US" } },
        { "type" => "State", "code" => "STATE-US-NY", "attributes" => { "name" => "New York", "abbreviation" => "NY" }, "references" => { "country" => "COUNTRY-US" } },
        { "type" => "City", "code" => "CITY-US-NY-NEW_YORK", "attributes" => { "name" => "New York" }, "references" => { "state" => "STATE-US-NY" } },
        { "type" => "Stadium", "code" => "STADIUM-US-NY-NEW_YORK-MSG", "attributes" => { "name" => "Madison Square Garden" }, "references" => { "city" => "CITY-US-NY-NEW_YORK" } },
        { "type" => "Sport", "code" => "SPORT-BKT", "attributes" => { "name" => "Basketball" } },
        { "type" => "Year", "code" => "YEAR-2026", "attributes" => { "number" => 2026 } },
        { "type" => "League", "code" => "BKT-LEAGUE-NBA", "attributes" => { "name" => "NBA", "abbreviation" => "NBA" }, "references" => { "sport" => "SPORT-BKT", "jurisdiction" => "COUNTRY-US" } },
        { "type" => "Season", "code" => "BKT-NBA-SEASON_2026_2027", "attributes" => { "label" => "2026_2027" }, "references" => { "league" => "BKT-LEAGUE-NBA", "year" => "YEAR-2026" } },
        { "type" => "Team", "code" => "BKT-NBA-TEAM-NYK",
          "attributes" => { "territory" => "New York", "mascot" => "Knicks", "abbreviation" => "NYK", "primary_color" => "#006BB6", "secondary_color" => "#F58426" },
          "references" => { "league" => "BKT-LEAGUE-NBA", "stadium" => "STADIUM-US-NY-NEW_YORK-MSG" } },
        { "type" => "Campaign", "code" => "BKT-NBA-SEASON_2026_2027-TEAM-NYK",
          "references" => { "team" => "BKT-NBA-TEAM-NYK", "season" => "BKT-NBA-SEASON_2026_2027", "stadium" => "STADIUM-US-NY-NEW_YORK-MSG", "city" => "CITY-US-NY-NEW_YORK" } },
        { "type" => "Player", "code" => "BKT-NBA-PLAYER-BRUNSON_JALEN",
          "attributes" => { "first_name" => "Jalen", "last_name" => "Brunson", "photo_urls" => [ url ] },
          "references" => { "sport" => "SPORT-BKT" } },
        { "type" => "Game", "code" => "BKT-NBA-GAME_1",
          "attributes" => { "name" => "BOS at NYK" },
          "references" => { "context" => "BKT-LEAGUE-NBA", "season" => "BKT-NBA-SEASON_2026_2027", "stadium" => "STADIUM-US-NY-NEW_YORK-MSG" } },
        { "type" => "Contestant", "code" => "BKT-NBA-GAME_1-HOME",
          "attributes" => { "side" => "home" },
          "references" => { "contest" => "BKT-NBA-GAME_1", "campaign" => "BKT-NBA-SEASON_2026_2027-TEAM-NYK" } }
      ]))

      Rails.application.load_tasks unless Rake::Task.task_defined?("seeds:import")
      output = StringIO.new
      original_output, original_root = $stdout, ENV["SEED_LIBRARY_ROOT"]
      begin
        $stdout = output
        ENV["SEED_LIBRARY_ROOT"] = library.to_s
        %w[seeds:import seeds:current_teams seeds:assets:import].each { |name| Rake::Task[name].reenable }
        Rake::Task["seeds:import"].invoke
      ensure
        $stdout = original_output
        ENV["SEED_LIBRARY_ROOT"] = original_root
      end

      player = Player.find_by!(entity_code: "BKT-NBA-PLAYER-BRUNSON_JALEN")
      team = Team.find_by!(entity_code: "BKT-NBA-TEAM-NYK")
      campaign = Campaign.find_by!(entity_code: "BKT-NBA-SEASON_2026_2027-TEAM-NYK")
      expect(player.photo_urls).to eq([ url ])
      expect(team.attributes.slice("primary_color", "secondary_color", "text_color")).to eq(
        "primary_color" => "#006BB6", "secondary_color" => "#F58426", "text_color" => "#FFFFFF"
      )
      expect(team.stadium.entity_code).to eq("STADIUM-US-NY-NEW_YORK-MSG")
      expect([ campaign.stadium, campaign.city ]).to eq([ team.stadium, team.stadium.city ])
      expect([ Game.find_by!(entity_code: "BKT-NBA-GAME_1").stadium, Contestant.find_by!(entity_code: "BKT-NBA-GAME_1-HOME").side ])
        .to eq([ team.stadium, "home" ])

      # Replay fills blank fields on pre-existing rows while preserving curated edits.
      team.update!(primary_color: nil, text_color: nil)
      player.shots.each { |shot| player.captures.where(shot: shot).delete_all }
      begin
        $stdout = StringIO.new
        ENV["SEED_LIBRARY_ROOT"] = library.to_s
        %w[seeds:import seeds:current_teams seeds:assets:import].each { |name| Rake::Task[name].reenable }
        Rake::Task["seeds:import"].invoke
      ensure
        $stdout = original_output
        ENV["SEED_LIBRARY_ROOT"] = original_root
      end

      expect(team.reload.attributes.slice("primary_color", "text_color")).to eq("primary_color" => "#006BB6", "text_color" => "#FFFFFF")
      expect(player.reload.photo_urls).to eq([ url ])
    end
  end
end
