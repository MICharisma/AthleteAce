# Lets a record take a MainCharacter code (MIC-MAIN-..., a figure's person code or a
# place's code such as MIC-MAIN-LOC-US-NY-NEW_YORK) as its canonical
# entity_code. The provisional code and every earlier alias stay bound to the
# record, so seed files, UGC exports and links that use them keep resolving.
module AdoptsMainCharacterCode
  extend ActiveSupport::Concern

  MAIN_CHARACTER_NAMESPACE = "MIC".freeze
  MAIN_CHARACTER_CATALOG = "MAIN".freeze
  MAIN_CHARACTER_PREFIX = "#{MAIN_CHARACTER_NAMESPACE}-#{MAIN_CHARACTER_CATALOG}-".freeze

  def main_character_code?
    entity_code.to_s.start_with?(MAIN_CHARACTER_PREFIX)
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
