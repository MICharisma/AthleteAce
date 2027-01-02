class MainCharacterFigureSync
  def self.client
    require "main_character-client"
    MainCharacter::Client.new(endpoint: ENV.fetch("MAIN_CHARACTER_ENDPOINT"), token: ENV.fetch("MAIN_CHARACTER_API_TOKEN"))
  end

  def self.figures
    Figure.where(id: Player.unscoped.select(:figure_id)).includes(:players, :main_character_sync)
  end

  def initialize(client: self.class.client)
    @client = client
  end

  def call(figure)
    sync = figure.main_character_sync || figure.build_main_character_sync
    record = MainCharacter::AthleteAce::FigureRecord.new(figure)
    evidence = evidence_for(figure)
    revision = Digest::SHA256.hexdigest(JSON.generate(snapshot(figure, record, source_revision: "", identity_evidence: evidence).sort.to_h))
    return sync if sync.persisted? && sync.state == "synced" && sync.source_revision == revision

    attempt(sync, figure, record, evidence, revision)
  rescue ArgumentError => error
    sync.update!(state: "skipped", last_error: error.message.truncate(255))
    sync
  rescue MainCharacter::Unavailable, MainCharacter::Error => error
    sync.update!(state: "failed", source_revision: revision, last_error: "#{error.class}: #{error.message}".truncate(255))
    sync
  end

  private

  attr_reader :client

  def attempt(sync, figure, record, evidence, revision, retried: false)
    expected_version = sync.main_character_version if sync.main_character_entity_id
    payload = snapshot(figure, record, source_revision: revision, identity_evidence: evidence, expected_version: expected_version)
    result = client.import_athleteace_person(payload, idempotency_key: "figure-#{figure.id}-#{revision}")
    return hold_for_review(sync, result, revision) if result["status"] == "review_required"

    place(sync, figure, result, revision)
  rescue MainCharacter::Error => error
    raise if error.status != 409 || retried
    sync.main_character_entity_id ||= known_entity_id(figure, payload["person_code"]) || raise
    sync.main_character_version = client.entity(sync.main_character_entity_id).fetch("version")
    attempt(sync, figure, record, evidence, revision, retried: true)
  end

  # The figure's own code goes with its ID, so MainCharacter recognizes the
  # figure after a database rebuild gives it a new ID.
  def snapshot(figure, record, **options)
    code = figure.catalog_code
    record.to_h(**options).merge({ "person_code" => ("MIC-ALA-#{code}" if code) }.compact)
  end

  # The person MainCharacter already holds for this figure: by ID when a held
  # review was decided since the last sync, by code when the ID is new.
  def known_entity_id(figure, code)
    resolve_person(external_id: figure.id.to_s) || (resolve_person(code: code) if code)
  end

  def resolve_person(**key)
    client.resolve_binding(namespace: MainCharacterNames.namespace, **key).fetch("entity_id")
  rescue MainCharacter::Error => error
    raise unless error.status == 404
  end

  def hold_for_review(sync, result, revision)
    sync.update!(state: "review", review_id: result.fetch("review_id"), source_revision: revision, last_error: nil)
    sync
  end

  def place(sync, figure, result, revision)
    code = result.fetch("qualified_code")
    holder = Figure.where(entity_code: code).where.not(id: figure.id).first ||
      MainCharacterSync.where(main_character_entity_id: result.fetch("entity_id")).where.not(figure_id: figure.id).first&.figure
    sync.assign_attributes(main_character_entity_id: result.fetch("entity_id"), main_character_version: result.fetch("version"), main_character_code: code,
      source_revision: revision, review_id: nil, synced_at: Time.current)
    if holder
      sync.update!(state: "merge_needed", last_error: "MainCharacter places this figure in #{code}, which Figure #{holder.id} holds")
    else
      Figure.transaction do
        figure.adopt_main_character_code!(code)
        sync.update!(state: "synced", last_error: nil)
      end
    end
    sync
  end

  def evidence_for(figure)
    profiles = figure.players.map { |player| player.entity_code.presence || "Player #{player.id}" }.sort
    source = figure.source["url"].presence if figure.source.is_a?(Hash)
    ["AthleteAce Figure #{figure.id} holds #{profiles.join(', ')}", ("source #{source}" if source)].compact.join("; ").truncate(512)
  end
end
