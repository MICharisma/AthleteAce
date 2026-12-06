module Moderation
  # Applies an approve or reject decision independently across a bounded batch of queue selection tokens.
  class BulkReview
    ACTIONS = %w[approve reject].freeze
    MAX_ITEMS = Moderation::Queue::PAGE_SIZE
    Result = Data.define(:applied, :skipped)

    def self.call(tokens:, actor:, action:, reason: nil)
      raise Review::Forbidden, "Review requires a moderator or admin." unless actor.can_moderate?
      raise ArgumentError, "Unknown bulk review action." unless ACTIONS.include?(action)

      parsed = parse_tokens(tokens)
      raise ArgumentError, "Give a reason when rejecting submissions." if action == "reject" && reason.blank?
      raise ArgumentError, "The reason is too long." if reason.to_s.length > 2000

      ordered = order_entries(parsed, action)
      applied = []
      skipped = []

      ordered.each do |entry|
        record = entry[:model].find_by(id: entry[:id])
        unless record
          skipped << { type: entry[:type], id: entry[:id], label: "#{entry[:type]} ##{entry[:id]}", error: "Submission no longer exists." }
          next
        end

        begin
          Review.call(record: record, actor: actor, action: action, revision: entry[:revision], status: entry[:status], reason: reason.presence)
          applied << { record: record, type: entry[:type], id: entry[:id] }
        rescue Review::Conflict, Review::Forbidden => error
          skipped << { type: entry[:type], id: entry[:id], label: record.admin_display[:title], error: error.message }
        end
      end

      Result.new(applied: applied, skipped: skipped)
    end

    def self.parse_tokens(tokens)
      raw_tokens = Array(tokens).compact_blank
      raise ArgumentError, "Select at least one submission." if raw_tokens.empty?
      raise ArgumentError, "Select at most #{MAX_ITEMS} submissions at a time." if raw_tokens.size > MAX_ITEMS

      seen = Set.new
      raw_tokens.each_with_object([]) do |token, list|
        parts = token.to_s.split(":", 4)
        raise ArgumentError, "Invalid selection token." unless parts.size == 4

        type, id, revision_str, status = parts
        model = Moderation::Queue::TYPES[type]
        raise ArgumentError, "Unsupported submission type." unless model
        raise ArgumentError, "Invalid submission id." if id.blank?
        raise ArgumentError, "Invalid revision." unless revision_str.match?(/\A[1-9]\d*\z/)
        raise ArgumentError, "Unsupported submission status." unless Moderation::Queue::STATUSES.include?(status)

        next unless seen.add?([ type, id ])

        list << { type: type, model: model, id: id, revision: revision_str.to_i, status: status }
      end
    end

    def self.order_entries(entries, action)
      return entries unless action == "approve"

      entries.each_with_index.sort_by { |entry, index| [ entry[:type] == "Highlight" ? 1 : 0, index ] }.map(&:first)
    end

    private_class_method :parse_tokens, :order_entries
  end
end
