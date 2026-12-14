module Seeds
  # Moves a team naming's start back when the library now begins it in an
  # earlier season. The library import keeps existing values, so a database
  # seeded before those seasons were added keeps the later start and reports
  # the naming as a conflict on every import.
  #
  # A naming is changed only when the library lists its earlier code as an
  # alias, the existing start is later than the library's, and every other
  # value matches apart from details.first_season. Anything else is reported
  # and left as it is.
  class NamingStartImporter
    FIELDS = %w[start_date details].freeze

    def initialize(records:)
      @records = records
    end

    def call
      importer = LibraryImporter.new
      report = { updated: [], unchanged: [], conflicts: [] }
      ApplicationRecord.transaction do
        @records.each do |record|
          next unless record.type == "TeamNaming" && record.aliases.any?

          naming = ([ record.code ] + record.aliases).lazy.filter_map { importer.resolve_code("TeamNaming", it) }.first
          next unless naming

          desired = importer.desired_values(record)
          if FIELDS.all? { naming.public_send(it) == desired[it] }
            report[:unchanged] << record.code
          elsif (reason = refusal(naming, desired))
            report[:conflicts] << { code: record.code, naming: naming.entity_code, reason: reason }
          else
            naming.assign_attributes(desired.slice(*FIELDS))
            if naming.save
              report[:updated] << record.code
            else
              report[:conflicts] << { code: record.code, naming: naming.entity_code, reason: naming.errors.full_messages.to_sentence }
            end
          end
        rescue LibraryImporter::MissingReference => e
          report[:conflicts] << { code: record.code, reason: e.message }
        end
      end
      report
    end

    private

    def refusal(naming, desired)
      others = desired.except(*FIELDS)
      differing = others.keys.reject { |key| comparable(naming.public_send(key)) == comparable(others[key]) }
      return "#{differing.join(', ')} also differ" if differing.any?
      unless naming.start_date && desired["start_date"] && desired["start_date"] < naming.start_date
        return "the library start is not earlier"
      end
      unless naming.details.except("first_season") == desired["details"].except("first_season")
        return "details differ beyond the first season"
      end
      nil
    end

    def comparable(value)
      value.is_a?(ActiveRecord::Base) ? value.id : value
    end
  end
end
