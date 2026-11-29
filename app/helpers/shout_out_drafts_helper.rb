module ShoutOutDraftsHelper
  def shout_out_draft_preview_post(draft, ace)
    ShoutOut.new target: draft.target, team: shout_out_palette_team(draft.target),
      target_name: draft.target ? person_name(draft.target) : t("shout_out_drafts.form.choose_target"),
      message: draft.message.presence || t("shout_out_drafts.form.message_placeholder"),
      blast: draft.blast, boom: draft.boom,
      created_by: ace, created_at: Time.current, moderation_status: "approved", funding_status: "spent"
  end

  def shout_out_palette_team(record)
    record.is_a?(Player) ? record.team : record
  end

  def shout_out_target_choice(record)
    name = person_name(record)
    identity = shout_out_target(ShoutOut.new(target: record, target_name: name), link: false, data: { draft_composer_target: "previewIdentity" })
    button_tag name, type: "button", class: "tool-button draft-target-choice", aria: { label: "Choose #{name}" },
      data: { action: "draft-composer#choose", target_type: record.class.name, target_id: record.id, target_name: name,
        target_identity: identity, target_palette: shout_out_palette(shout_out_palette_team(record)).to_s }
  end

  def shout_out_blast_choice(form, blast)
    name = t("shout_out_drafts.form.blasts.#{blast}.name")
    tag.label class: "draft-style-option blast-option", data: { blast: blast } do
      shout_out_style_radio(form, :blast, blast) +
        tag.span(shout_out_lettering(name), class: "shout-out-message") +
        tag.span(t("shout_out_drafts.form.blasts.#{blast}.hint"), class: "draft-style-hint")
    end
  end

  def shout_out_boom_choice(form, boom)
    tag.label class: "draft-style-option boom-option" do
      shout_out_style_radio(form, :boom, boom) +
        tag.span(t("shout_out_drafts.form.booms.#{boom}.name"), class: "boom-swatch", data: { boom: boom }) +
        tag.span(t("shout_out_drafts.form.booms.#{boom}.hint"), class: "draft-style-hint")
    end
  end

  private

  def shout_out_style_radio(form, kind, value)
    form.radio_button kind, value, class: "sr-only",
      data: { action: "draft-composer#restyle", draft_composer_kind_param: kind }
  end
end
