module ModerationHelper
  def moderation_notice(record)
    return if record.approved?

    tag.aside class: "moderation-notice", role: "status" do
      text = if record.moderation_status == "pending"
        "In review. Only you and reviewers can see this submission."
      elsif record.moderation_status == "rejected"
        "This submission was rejected. #{record.moderation_decisions.where(action: 'reject').order(created_at: :desc, id: :desc).first&.internal_reason}"
      else
        "This content is hidden."
      end
      tag.p(text)
    end
  end

  def moderation_item_name(record)
    admin_display_for(record)[:title]
  end

  def mixing_board_owner_label(record)
    owner = MixingBoard::ActorIdentity.owner_of(record)
    if owner.is_a?(Ace)
      return owner.handle.present? && owner.public_name != owner.handle ? "#{owner.public_name} (#{owner.handle})" : owner.public_name
    end

    super
  end

  def moderation_selection_token(item)
    mixing_board_selection_token(item)
  end

  def turnaround_target_badge(item)
    return unless item.moderation_status == "pending"

    target = Moderation::Policy.turnaround_target_for(item.class.name)
    return unless Time.current - item.created_at >= target

    tag.span("Past #{(target / 1.hour).to_i}h target", class: "status-badge moderation-overdue-badge", data: { status: "pending" })
  end

  def admin_display_for(record)
    return record.admin_display if record.respond_to?(:admin_display)

    case record
    when TierLists::List
      {
        type_label: "Playbook",
        title: record.name,
        subtitle: nil,
        fields: {
          "Playbook" => record.name,
          "Description" => record.description,
          "Visibility" => record.privacy
        }.compact_blank
      }
    when TierLists::ListedItem
      {
        type_label: "Playbook Item",
        title: record.designation.presence || "Item",
        subtitle: record.list&.name,
        fields: {
          "Playbook" => record.list&.name,
          "Label" => record.designation,
          "Note" => record.expression,
          "Embed URL" => record.embed_url
        }.compact_blank
      }
    else
      MixingBoard::Display.for(record)
    end
  end
end
