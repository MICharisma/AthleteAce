module AdoptsMainCharacterCode
  extend ActiveSupport::Concern

  MAIN_CHARACTER_NAMESPACE = "MIC".freeze
  MAIN_CHARACTER_CATALOG = "MAIN".freeze
  MAIN_CHARACTER_PREFIX = "#{MAIN_CHARACTER_NAMESPACE}-#{MAIN_CHARACTER_CATALOG}-".freeze

  def main_character_code?
    entity_code.to_s.start_with?(MAIN_CHARACTER_PREFIX)
  end

  # The record's own code, which it keeps as an alias once it adopts MainCharacter's.
  # Seeds give a rebuilt record the same one.
  def catalog_code
    return entity_code unless main_character_code?

    EntityCode.where(namespace: MAIN_CHARACTER_NAMESPACE, catalog: "ALA", record_type: self.class.polymorphic_name, record_id: id)
      .where.not("code LIKE ?", "#{MAIN_CHARACTER_PREFIX}%").order(:created_at, :id).pick(:code)
  end

  def adopt_main_character_code!(qualified_code)
    raise ArgumentError, "#{qualified_code.inspect} is not a MainCharacter code" unless qualified_code.to_s.start_with?(MAIN_CHARACTER_PREFIX)
    return false if entity_code == qualified_code

    transaction do
      lock!
      previous = entity_code
      EntityCode.where(record_type: self.class.polymorphic_name, record_id: id).update_all(canonical_code: qualified_code, updated_at: Time.current)
      if previous.present?
        alias_binding = EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: "ALA", code: previous)
        alias_binding.update!(canonical_code: qualified_code, record: self)
      end
      EntityCode.find_or_initialize_by(namespace: MAIN_CHARACTER_NAMESPACE, catalog: MAIN_CHARACTER_CATALOG, code: qualified_code.delete_prefix(MAIN_CHARACTER_PREFIX))
        .update!(canonical_code: qualified_code, record: self)
      update!(entity_code: qualified_code)
    end
    true
  end
end
