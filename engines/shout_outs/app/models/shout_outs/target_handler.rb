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

    def placement
      {}
    end
  end
end
