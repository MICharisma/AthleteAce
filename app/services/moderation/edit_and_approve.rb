module Moderation
  # Atomically saves reviewer edits on supported non-paid proposals and approves them in one lock.
  class EditAndApprove
    EDITABLE_FIELDS = {
      "Quest" => %w[name description],
      "Achievement" => %w[name description],
      "Spectrum" => %w[name description low_label high_label],
      "Highlight" => %w[position required]
    }.freeze

    def self.editable?(record)
      EDITABLE_FIELDS.key?(record.class.name)
    end

    def self.editable_fields_for(record)
      EDITABLE_FIELDS.fetch(record.class.name, [])
    end

    def self.call(record:, actor:, revision:, status:, attributes:, reason: nil)
      raise Review::Forbidden, "Review requires a moderator or admin." unless actor.can_moderate?
      raise Review::Forbidden, "Another reviewer must decide your submission." if record.created_by_id == actor.id
      raise Review::Forbidden, "Paid shout-outs are immutable and cannot be edited during review." unless editable?(record)
      raise ArgumentError, "The reason is too long." if reason.to_s.length > 2000

      record.with_lock(requires_new: true) do
        if ModerationEscalation.open.exists?(subject: record)
          raise Review::Forbidden, "This submission is escalated. An admin must resolve it through Escalations."
        end
        if record.moderation_revision != revision || record.moderation_status != status
          raise Review::Conflict, "This item changed or another reviewer already decided it. Reload before reviewing."
        end
        raise Review::Conflict, "Only pending submissions can be edited and approved." unless record.moderation_status == "pending"
        if record.is_a?(Highlight) && (!record.quest.approved? || !record.achievement.approved?)
          raise Review::Conflict, "Approve the linked quest and achievement first."
        end

        filtered = attributes.to_h.stringify_keys.slice(*editable_fields_for(record))
        record.moderation_editor = actor
        record.assign_attributes(filtered)
        edited = (record.changes.keys & Moderatable::CONTENT_FIELDS).any?
        record.save! if edited

        Review.call(
          record: record,
          actor: actor,
          action: "approve",
          revision: record.moderation_revision,
          status: record.moderation_status,
          reason: reason.presence || (edited ? "Edited and approved" : nil),
          disposition: edited ? "approve_after_edit" : "clean_approve"
        )
      end

      record
    end
  end
end
