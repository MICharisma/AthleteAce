# Sends a Figure's names to MainCharacter and takes up the code MainCharacter assigns. Seeding
# never calls MainCharacter; this runs as its own step (rake main_character:sync_figures).
#
# Each Figure's snapshot gets a revision from its contents, so an unchanged
# figure is skipped and a retry of the same snapshot is idempotent. When MainCharacter
# places the figure in an entity, the figure adopts its MIC-MAIN code and keeps
# its provisional code as an alias. When MainCharacter holds the figure for an identity
# review, the sync records the review; syncing again after the decision
# completes it. When MainCharacter places two local figures in one entity, the second is
# left for a local merge rather than given a code another figure holds.
#
# Needs the main_character-client gem, MAIN_CHARACTER_ENDPOINT and MAIN_CHARACTER_API_TOKEN.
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
    revision = Digest::SHA256.hexdigest(JSON.generate(record.to_h(source_revision: "", identity_evidence: evidence).sort.to_h))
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
    payload = record.to_h(source_revision: revision, identity_evidence: evidence, expected_version: expected_version)
    result = client.import_athleteace_person(payload, idempotency_key: "figure-#{figure.id}-#{revision}")
    return hold_for_review(sync, result, revision) if result["status"] == "review_required"

    place(sync, figure, result, revision)
  rescue MainCharacter::Error => error
    # Another source record may have changed the entity since the last sync.
    raise unless error.status == 409 && sync.main_character_entity_id && !retried
    sync.main_character_version = client.entity(sync.main_character_entity_id).fetch("version")
    attempt(sync, figure, record, evidence, revision, retried: true)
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
