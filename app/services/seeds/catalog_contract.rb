# frozen_string_literal: true

module Seeds
  class CatalogContract
    LABELED_NAMES = {
      "type" => "array",
      "items" => {
        "type" => "object", "required" => %w[text labels], "additionalProperties" => false,
        "properties" => {
          "text" => { "type" => "string", "minLength" => 1 },
          "labels" => { "type" => "array", "minItems" => 1, "uniqueItems" => true, "items" => { "type" => "string", "enum" => Figure::NAME_LABELS } },
          "visibility" => { "type" => "string", "enum" => %w[public private] },
          "citation" => { "type" => "object", "required" => %w[title], "additionalProperties" => false,
                          "properties" => { "title" => { "type" => "string" }, "url" => { "type" => "string" } } },
          "language" => { "type" => "string" }, "script" => { "type" => "string" },
          "started_on" => { "type" => "string", "format" => "date" }, "ended_on" => { "type" => "string", "format" => "date" }
        },
        "if" => { "properties" => { "visibility" => { "const" => "public" } }, "required" => %w[visibility] },
        "then" => { "required" => %w[citation] }
      }
    }.freeze

    def self.document
      entities = LibraryImporter::MODELS.sort.to_h do |name, model|
        polymorphic_columns = model.reflect_on_all_associations(:belongs_to).filter_map do |association|
          association.foreign_type if association.polymorphic?
        end
        columns = model.columns + (model == Player ? Figure.columns.select { Player::NAME_ATTRIBUTES.include?(it.name) } : [])
        attributes = columns.sort_by(&:name).filter_map do |column|
          next if LibraryImporter::PROTECTED_ATTRIBUTES.include?(column.name) || column.name.end_with?("_id") || polymorphic_columns.include?(column.name)
          [column.name, column_schema(model, column)]
        end.to_h
        attributes["labeled_names"] = LABELED_NAMES if attributes.key?("labeled_names")
        if model == Player
          attributes["photo_urls"] = { "anyOf" => [{"type" => "array", "items" => {"type" => "string"}}, {"type" => "null"}] }
          attributes = attributes.sort.to_h
        end
        [name, { "attributes" => attributes, "references" => model.reflect_on_all_associations(:belongs_to).map { |association| association.name.to_s }.sort }]
      end
      { "namespace" => "MIC", "catalog" => "ALA", "entities" => entities }
    end

    def self.column_schema(model, column)
      enum = model.defined_enums[column.name]
      schema = if enum
                 { "type" => "string", "enum" => enum.keys }
               else
                 case column.type
                 when :integer, :bigint then { "type" => "integer" }
                 when :float, :decimal then { "type" => "number" }
                 when :boolean then { "type" => "boolean" }
                 when :date then { "type" => "string", "format" => "date" }
                 when :datetime, :timestamp then { "type" => "string", "format" => "date-time" }
                 when :json, :jsonb then {}
                 else { "type" => "string" }
                 end
               end
      schema = { "type" => "array", "items" => schema } if column.respond_to?(:array) && column.array
      column.null && !schema.empty? ? { "anyOf" => [schema, { "type" => "null" }] } : schema
    end
  end
end
