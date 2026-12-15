class MainCharacterPlaceSync
  Outcome = Data.define(:record, :state, :code, :detail)

  def self.client
    require "main_character-client"
    MainCharacter::Client.new(endpoint: ENV.fetch("MAIN_CHARACTER_ENDPOINT"), token: ENV.fetch("MAIN_CHARACTER_API_TOKEN"))
  end

  def initialize(client: self.class.client)
    @client = client
  end

  def call
    Country.order(:id).map { |country| sync(country) { resolve("iso3166-1:alpha2", country.abbreviation, "CTRY") } } +
      State.includes(:country).order(:id).map { |state| sync(state) { resolve("iso3166-2", iso3166_2(state), "DIV") } } +
      City.includes(state: :country).order(:id).map { |city| sync(city) { reconcile(city) } }
  end

  private

  attr_reader :client

  def sync(record)
    return Outcome.new(record, "unchanged", record.entity_code, nil) if record.main_character_code?

    code, detail = yield
    return Outcome.new(record, "missing", nil, detail) unless code
    return Outcome.new(record, "unchanged", code, nil) if record.entity_code == code

    holder = holder_of(code, record)
    return Outcome.new(record, "conflict", code, "#{holder.class.name} #{holder.id} holds #{code}") if holder

    record.adopt_main_character_code!(code)
    Outcome.new(record, "adopted", code, nil)
  rescue MainCharacter::Unavailable, MainCharacter::Error => error
    Outcome.new(record, "failed", nil, "#{error.class}: #{error.message}".truncate(255))
  end

  def holder_of(code, record)
    record.class.where(entity_code: code).where.not(id: record.id).first ||
      EntityCode.find_by(namespace: AdoptsMainCharacterCode::MAIN_CHARACTER_NAMESPACE, catalog: AdoptsMainCharacterCode::MAIN_CHARACTER_CATALOG, code: code.delete_prefix(AdoptsMainCharacterCode::MAIN_CHARACTER_PREFIX))
        &.then { |binding| binding.record unless binding.record_type == record.class.polymorphic_name && binding.record_id == record.id }
  end

  def resolve(namespace, external_id, tier)
    binding = client.resolve_place(namespace: namespace, external_id: external_id)
    code_at(client.entity(binding.fetch("entity_id")), tier)
  rescue MainCharacter::Error => error
    raise unless error.status == 404
    [nil, "no MainCharacter place for #{namespace} #{external_id}"]
  end

  def reconcile(city)
    container = "DIV-#{iso3166_2(city.state)}"
    result = client.reconcile_place(query: city.name, tiers: ["LOC"], within: container)
    if result.fetch("decision") == "matched"
      candidate = result.fetch("candidates").first
      return candidate["qualified_matched_code"] || candidate.fetch("qualified_code")
    end

    candidates = result.fetch("candidates").map { |candidate| candidate.fetch("code") }
    [nil, candidates.empty? ? "no MainCharacter locality named #{city.name} in #{container}" : "ambiguous: #{candidates.join(', ')}"]
  end

  def code_at(place, tier)
    return place.fetch("qualified_code") if place["place_tier"].nil? || place["place_tier"] == tier
    alias_code = place.fetch("alias_codes", []).find { |code| code.start_with?("#{tier}-") }
    alias_code ? "#{AdoptsMainCharacterCode::MAIN_CHARACTER_PREFIX}#{alias_code}" : place.fetch("qualified_code")
  end

  def iso3166_2(state)
    "#{state.country.abbreviation}-#{state.abbreviation}"
  end
end
