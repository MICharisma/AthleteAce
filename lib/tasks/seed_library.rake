namespace :seeds do
  desc "Report captured 2026 coverage and imported season counts"
  task coverage: :environment do
    root = Pathname.new(ENV.fetch("SEED_LIBRARY_ROOT", Rails.root.join("db/seeds/athlete_ace_data/yaml").to_s)).parent
    report = JSON.parse(root.join("sources/coverage_2026/report.json").read)
    report.fetch("coverage").each do |name, capture|
      league = League.find_by!(abbreviation: name.start_with?("nba") ? "NBA" : name.upcase)
      season = league.seasons.find_by!(label: capture.fetch("season"))
      capture["imported_teams"] = season.campaigns.count
      capture["imported_memberships"] = season.activations.count
    end
    report.delete("identity_bindings")
    puts JSON.pretty_generate(report)
  end

  namespace :assets do
    desc "Ingest pinned GitHub media into application storage and verify existing files"
    task import: :environment do
      counts = { imported: 0, unchanged: 0 }
      AssetRepresentation.find_each { |asset| counts[asset.ingest_file!] += 1 }
      puts({ assets: counts }.to_json)
      root = Pathname.new(ENV.fetch("SEED_LIBRARY_ROOT", Rails.root.join("db/seeds/athlete_ace_data/yaml").to_s)).parent
      root.glob("sources/*/primary.json").sort.each do |source|
        selections = Seeds::PrimaryMediaImporter.new(source: source).call
        puts({ primary_media: selections.transform_values(&:length), source: source.parent.basename.to_s }.to_json)
        selections[:conflicts].each { |conflict| puts conflict.to_json }
      end
    end

    desc "Verify every stored canonical asset file against its size and SHA-256"
    task verify: :environment do
      count = 0
      AssetRepresentation.find_each do |asset|
        asset.verify_file!
        count += 1
      end
      raise "No asset representations imported" if count.zero?
      puts "Verified #{count} canonical asset files."
    end
  end

  desc "Apply the captured NHL schedule dates and scheduling details to existing seeded games"
  task refresh_nhl_schedule: :environment do
    root = Pathname.new(ENV.fetch("SEED_LIBRARY_ROOT", Rails.root.join("db/seeds/athlete_ace_data/yaml").to_s)).parent
    capture = JSON.parse(root.join("sources/coverage_2026/nhl.json").read)
    raise "Unexpected NHL season" unless capture.fetch("season") == "2026_2027"
    games = capture.fetch("games")
    raise "Incomplete NHL schedule" unless games.size == 1344 && games.map { |game| game.fetch("source_id") }.uniq.size == 1344
    changed = 0
    Game.transaction do
      games.each do |incoming|
        game = Game.find_by!(entity_code: "HCK-NHL-GAME_#{incoming.fetch('source_id')}")
        expected = { "home" => incoming.fetch("home"), "away" => incoming.fetch("away") }
        actual = game.contestants.includes(:campaign).to_h { |entry| [ entry.side || entry.tiebreakers.fetch("side"), entry.campaign.abbreviation ] }
        raise "NHL participants changed for #{game.entity_code}" unless actual == expected
        details = game.details.merge(incoming.slice("start_time_utc", "venue", "state"))
        game.assign_attributes(begin_date: incoming.fetch("date"), end_date: incoming.fetch("date"), details: details)
        if game.changed?
          game.save!
          changed += 1
        end
      end
    end
    puts({ games: games.size, changed: changed }.to_json)
  end

  desc "Correct the names of already imported players whose seeds now label their names (DRY_RUN=1 only lists them; run after seeds:import)"
  task correct_names: :environment do
    require Rails.root.join("app/services/seeds/library_importer").to_s
    paths, registry = library_paths
    labeled = Seeds::LibraryImporter.new(registry: registry).read(paths).select { |record| record.type == "Player" && record.attributes.key?("labeled_names") }
    figures = Figure.joins(:players).where(players: { entity_code: labeled.map(&:code) }).preload(:players).flat_map { |figure| figure.players.map { [ it.entity_code, figure ] } }.to_h
    renamed = []
    changed = 0
    Figure.transaction do
      labeled.each do |record|
        figure = figures[record.code] or next
        before = figure.name
        figure.assign_attributes record.attributes.slice("first_name", "last_name", "labeled_names")
        next unless figure.changed?
        figure.valid?
        renamed << "#{before} -> #{figure.name}" if figure.name != before
        figure.save! unless ENV["DRY_RUN"] == "1"
        changed += 1
      end
    end
    puts renamed
    puts({ labeled: labeled.size, found: figures.size, changed: changed, renamed: renamed.size, dry_run: ENV["DRY_RUN"] == "1" }.to_json)
  end

  desc "Move team naming starts back where the library now begins them in an earlier season (run after seeds:import)"
  task apply_earlier_naming_starts: :environment do
    require Rails.root.join("app/services/seeds/library_importer").to_s
    paths, registry = library_paths
    records = Seeds::LibraryImporter.new(registry: registry).read(paths)
    report = Seeds::NamingStartImporter.new(records: records).call
    puts({ naming_starts: report.transform_values(&:length) }.to_json)
    report[:conflicts].each { |conflict| puts conflict.to_json }
  end

  desc "Export the live catalog field contract for portable schema generation (CHECK=1 verifies drift)"
  task schema_contract: :environment do
    require Rails.root.join("app/services/seeds/library_importer").to_s
    path = Rails.root.join("db/seeds/athlete_ace_data/schemas/ala.contract.json")
    contents = JSON.pretty_generate(Seeds::CatalogContract.document) + "\n"
    if ENV["CHECK"] == "1"
      raise "Stale catalog contract: #{path}" unless path.file? && path.read == contents
      puts "Published catalog contract matches the live adapter."
    else
      FileUtils.mkdir_p(path.dirname)
      path.write(contents)
      puts "Exported #{path}"
    end
  end

  def library_paths
    root = Pathname.new(ENV.fetch("SEED_LIBRARY_ROOT", Rails.root.join("db/seeds/athlete_ace_data/yaml").to_s))
    sequence_path = root.join("entity_sequences.yaml")
    paths = Dir.glob(root.join("**/*.{yaml,yml,json}").to_s).sort.reject { |path| Pathname.new(path) == sequence_path }
    raise "No seed files in #{root}" if paths.empty?
    [ paths, MICharismaSeeders::SequenceRegistry.read(sequence_path) ]
  end

  desc "Validate JSON/YAML seed envelopes and optional sequence configuration"
  task validate: :environment do
    require Rails.root.join("app/services/seeds/library_importer").to_s
    paths, registry = library_paths
    puts Seeds::LibraryImporter.new(registry: registry).validate(paths).to_json
  end

  desc "Import the scoped seed library while filling blank fields and preserving existing catalog values"
  task import: :environment do
    require Rails.root.join("app/services/seeds/library_importer").to_s
    paths, registry = library_paths
    importer = Seeds::LibraryImporter.new(registry: registry)
    records = importer.read(paths)
    season_dates = Seeds::SeasonDateImporter.new(records: records).call
    puts({ season_dates: season_dates.transform_values(&:length) }.to_json)
    season_dates[:conflicts].each { |conflict| puts conflict.to_json }
    report = importer.call(paths, records: records)
    puts report.transform_values(&:length).to_json
    report[:conflicts].each { |conflict| puts conflict.to_json }
    Rake::Task["seeds:current_teams"].invoke
    Rake::Task["seeds:assets:import"].invoke
  end

  desc "Assign players the team they are listed with in their league's latest rostered season"
  task current_teams: :environment do
    report = Seeds::CurrentTeamImporter.new.call
    puts({ current_teams: report.transform_values(&:length) }.to_json)
    report[:conflicts].each { |conflict| puts conflict.to_json }
  end
end
