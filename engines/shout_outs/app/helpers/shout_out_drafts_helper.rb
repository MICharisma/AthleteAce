module ShoutOutDraftsHelper
  def shout_out_draft_preview_post(draft, account)
    ShoutOut.new targets: draft.targets.compact,
      message: draft.message.presence || t("shout_out_drafts.form.message_placeholder"),
      blast: draft.blast, boom: draft.boom,
      created_by: account, created_at: Time.current, moderation_status: "approved", funding_status: "spent"
  end

  def shout_out_draft_labels(draft)
    draft.target_links.filter_map { |link| link.handler&.label }.to_sentence
  end

  def shout_out_target_choice(record)
    handler = ShoutOuts::TargetHandler.for(record)
    tag.span class: "draft-target-option" do
      button_tag(handler.label, type: "button", class: "tool-button draft-target-choice",
        aria: { label: t("shout_out_drafts.targets.choose", name: handler.label) },
        data: { action: "draft-composer#choose", target_type: record.class.name, target_id: record.id }) +
        tag.template(shout_out_target_chip(handler))
    end
  end

  def shout_out_target_chip(handler)
    record = handler.target
    tag.span class: "draft-target-chip", data: { palette: shout_out_web.palette(self, handler).to_s } do
      tag.input(type: "hidden", name: "shout_out_draft[target_keys][]", value: "#{record.class.name}:#{record.id}") +
        button_tag(type: "button", class: "tool-button", aria: { label: t("shout_out_drafts.targets.remove", name: handler.label) },
          data: { action: "draft-composer#remove" }) {
          tag.span(handler.label) + tag.span("×", aria: { hidden: true })
        } +
        tag.template(shout_out_target(record, handler.label, link: false))
    end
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
