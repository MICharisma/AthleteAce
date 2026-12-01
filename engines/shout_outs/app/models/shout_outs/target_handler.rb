module ShoutOuts
  class TargetHandler
    class_attribute :registry, default: {}.freeze
    attr_reader :target

    def self.for(target)
      registry.fetch(target.class.name).new(target)
    end

    def self.resolve(type, id, viewer:)
      handler = registry[type]
      return unless handler && (target = type.constantize.find_by(id: id))

      target if handler.new(target).selectable_by?(viewer)
    end

    # A relation over this type's records that selects two columns, target_id and
    # context_id, pairing each record with the context of the given kind it
    # belongs to now. Return nil when records of this type never belong to that
    # kind of context. The relation is only composed into larger queries.
    def self.contexts(_kind)
      nil
    end

    def initialize(target)
      @target = target
    end

    def label
      target.name
    end

    def avatar
      target
    end

    def selectable_by?(_viewer)
      available?
    end

    def available?
      true
    end

    # The record of the given kind this target belongs to now, for display.
    def context(_kind)
      nil
    end
  end
end
