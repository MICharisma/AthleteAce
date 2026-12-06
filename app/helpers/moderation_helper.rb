module ModerationHelper
  def moderation_notice(record)
    return if record.approved?

    tag.aside class: "moderation-notice", role: "status" do
      text = if record.moderation_status == "pending"
        "In review. Only you and reviewers can see this submission."
      elsif record.moderation_status == "rejected"
        "This submission was rejected. #{record.moderation_decisions.where(action: 'rejected').order(id: :desc).first&.reason}"
      else
        "This content is hidden."
      end
      tag.p(text)
    end
  end

  def moderation_item_name(record)
    admin_display_for(record)[:title]
  end

  def moderation_selection_token(item)
    "#{item.class.name}:#{item.id}:#{item.moderation_revision}:#{item.moderation_status}"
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
      {
        type_label: record.class.name.titleize,
        title: record.try(:name) || record.try(:public_name) || "#{record.class.name} ##{record.id}",
        subtitle: nil,
        fields: record.respond_to?(:moderation_snapshot) ? record.moderation_snapshot.except("id", "type").compact_blank.transform_keys(&:humanize) : {}
      }
    end
  end
end
