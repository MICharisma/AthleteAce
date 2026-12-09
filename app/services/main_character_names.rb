# Keeps main_character_names in step with MainCharacter, using the client's projection sync
# (MainCharacter::Projection::Sync) against AthleteAce's own tables. Each Figure is
# referred to by its MainCharacter person binding, "<MAIN_CHARACTER_SCOPE>:person" and its ID.
#
#   refresh(figures)  fetch these Figures' names now
#   poll              read the event feed; clear changed rows, then refetch them
#   revalidate        refetch every Figure with an athletic profile (daily),
#                     which also adds rows for newly synced Figures
#
# Each returns { "referring" => :ok | :unavailable | :reset, "short" => ... }.
# An outage changes nothing: pages keep showing the stored names.
#
# Needs the main_character-client gem, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN and MAIN_CHARACTER_SCOPE.
class MainCharacterNames
  NEUTRAL = "Player".freeze

  def self.enabled?
    ENV["MAIN_CHARACTER_ENDPOINT"].present?
  end

  def self.namespace
    "#{ENV.fetch('MAIN_CHARACTER_SCOPE')}:person"
  end

  def self.reference(figure_id)
    { namespace: namespace, external_id: figure_id.to_s }
  end

  def initialize(client: MainCharacterFigureSync.client)
    @syncs = MainCharacterName::PURPOSES.to_h do |purpose|
      [purpose, MainCharacter::Projection::Sync.new(client: client, store: Store.new(purpose), purpose: purpose)]
    end
  end

  def refresh(figures)
    references = figures.map { self.class.reference it.id }
    each_purpose { it.refresh references }
  end

  def poll
    each_purpose(&:poll)
  end

  def revalidate
    results = Hash.new { |hash, key| hash[key] = [] }
    Figure.where(id: Player.unscoped.select(:figure_id)).in_batches(of: MainCharacter::Client::DISPLAY_BATCH_LIMIT) do |batch|
      refresh(batch.select(:id)).each { |purpose, result| results[purpose] << result }
    end
    results.transform_values { |list| list.find { it != :ok } || :ok }
  end

  private

  def each_purpose
    @syncs.transform_values { yield it }
  end

  # The store interface MainCharacter::Projection::Sync expects, over main_character_names and
  # main_character_feed_cursors for one purpose.
  class Store
    def initialize(purpose)
      @purpose = purpose
    end

    def get(key)
      record = rows.find_by(figure_id: figure_id(key))
      record && to_row(record)
    end

    def put(key, row)
      id = figure_id(key) or return
      record = rows.find_or_initialize_by figure_id: id
      record.update!(
        state: row["state"], main_character_entity_id: row["entity_id"], main_character_code: row["code"], display_name: row["display_name"],
        sort_key: row["sort_key"], search_forms: row["search_forms"] || [], form_id: row["form_id"], rule_id: row["rule_id"],
        view_version: row["view_version"], fetched_at: row["fetched_at"]
      )
    end

    def delete(key)
      rows.where(figure_id: figure_id(key)).delete_all
    end

    def keys
      rows.pluck(:figure_id).map { key_for it }
    end

    def keys_for_entity(entity_id)
      rows.where(main_character_entity_id: entity_id).pluck(:figure_id).map { key_for it }
    end

    def cursor
      MainCharacterFeedCursor.find_by(purpose: @purpose)&.cursor
    end

    def save_cursor(cursor)
      MainCharacterFeedCursor.find_or_initialize_by(purpose: @purpose).update! cursor: cursor
    end

    def transaction(&)
      MainCharacterName.transaction(&)
    end

    def purge!
      rows.delete_all
    end

    private

    def rows
      MainCharacterName.where purpose: @purpose
    end

    def key_for(figure_id)
      MainCharacter::Projection.key MainCharacterNames.reference(figure_id)
    end

    # MainCharacter may still hold bindings made with pre-UUID integer Figure IDs; they match no Figure, so skip them.
    def figure_id(key)
      reference = JSON.parse key
      raise ArgumentError, "not an AthleteAce Figure reference: #{key}" unless reference["namespace"] == MainCharacterNames.namespace
      id = reference.fetch("external_id").to_s
      return id if id.match? ApplicationRecord::UUID_FORMAT
      Rails.logger.info "Skipping MainCharacter reference to a pre-UUID Figure ID: #{key}"
      nil
    end

    def to_row(record)
      {
        "reference" => MainCharacterNames.reference(record.figure_id).transform_keys(&:to_s), "entity_id" => record.main_character_entity_id,
        "code" => record.main_character_code, "state" => record.state, "display_name" => record.display_name, "sort_key" => record.sort_key,
        "search_forms" => record.search_forms, "form_id" => record.form_id, "rule_id" => record.rule_id,
        "view_version" => record.view_version, "fetched_at" => record.fetched_at&.utc&.iso8601
      }
    end
  end
end
