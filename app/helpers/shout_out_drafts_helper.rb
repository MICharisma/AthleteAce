module ShoutOutDraftsHelper
  def shout_out_draft_preview_post(draft, ace)
    ShoutOut.new target: draft.target,
      target_name: draft.target ? person_name(draft.target) : t("shout_out_drafts.form.choose_target"),
      message: draft.message.presence || t("shout_out_drafts.form.message_placeholder"),
      created_by: ace, created_at: Time.current, moderation_status: "approved", funding_status: "spent"
  end

  def shout_out_target_choice(record)
    name = person_name(record)
    identity = shout_out_target(ShoutOut.new(target: record, target_name: name), link: false, data: { draft_composer_target: "previewIdentity" })
    button_tag name, type: "button", class: "tool-button draft-target-choice", aria: { label: "Choose #{name}" },
      data: { action: "draft-composer#choose", target_type: record.class.name, target_id: record.id, target_name: name, target_identity: identity }
  end
end
