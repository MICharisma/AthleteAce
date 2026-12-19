output_buffer << Phlex::HTML.render_in(self) do |html|
  display = admin_display_for(@item)
  content_for :title, "Review #{display[:type_label]}: #{display[:title]}"
  position_label = "#{@position ? "#{@queue.offset + @position + 1} of #{@queue.total}" : "Outside this queue"} · #{@queue.type&.pluralize || "All submissions"} · #{@queue.status}"
  allowed_actions = if @item.moderation_status == "pending"
    %w[approve reject]
  elsif @item.approved?
    %w[hide]
  else
    (@item.is_a?(ShoutOut) && @item.funding_status == "refunded") ? [] : %w[reopen]
  end
  edit_fields = if @item.moderation_status == "pending" && mixing_board_editable?(@item)
    capture do
      mixing_board_editable_fields_for(@item).each do |field|
        if field == "required"
          html.label(class: "mb-field-checkbox") do
            concat hidden_field_tag "proposal[required]", "0"
            concat check_box_tag "proposal[required]", "1", @item.required?, id: "proposal_required"
            html.span { "Required achievement" }
          end
        elsif field == "description"
          html.div(class: "mb-field-group") do
            concat label_tag "proposal_description", "Description"
            concat text_area_tag "proposal[description]", @item.description, id: "proposal_description", rows: 3, class: "mb-input"
          end
        elsif field == "position"
          html.div(class: "mb-field-group") do
            concat label_tag "proposal_position", "Position"
            concat number_field_tag "proposal[position]", @item.position, id: "proposal_position", min: 0, class: "mb-input"
          end
        else
          html.div(class: "mb-field-group") do
            concat label_tag "proposal_#{field}", field.humanize
            concat text_field_tag "proposal[#{field}]", @item.public_send(field), id: "proposal_#{field}", class: "mb-input"
          end
        end
      end
    end
  end
  extra_panels = capture do
    concat render "escalations/entry", subject: @item, escalation: @escalation
    if current_ace.admin? && @escalation.nil? && @overturn_target.present? && @overturn_outcomes.any?
      html.section(class: "mb-panel", "aria-labelledby": "formal-overturn-heading") do
        html.h2(id: "formal-overturn-heading", class: "profile-section-title") { "Formal overturn" }
        html.p(class: "mb-caption") do
          html.plain "Overturning "
          concat @overturn_target.action
          html.plain " decision from "
          concat l(@overturn_target.created_at, format: :long)
          html.plain " by "
          concat @overturn_target.actor ? ace_identity(@overturn_target.actor) : "System or deleted account"
          html.plain "."
        end
        if @overturn_blocker.present?
          html.p(class: "mb-caption") { @overturn_blocker }
        else
          concat(form_with url: overturn_moderation_item_path(type: @item.class.name, id: @item.id, **queue_context), method: :post do |form|
            concat form.hidden_field :revision, value: @item.moderation_revision
            concat form.hidden_field :status, value: @item.moderation_status
            concat form.hidden_field :target_decision_id, value: @overturn_target.id
            html.div(style: "display: grid; gap: 0.75rem;") do
              html.div(class: "mb-field-group") do
                concat label_tag :overturn_outcome, "Overturn outcome"
                concat select_tag :outcome, options_for_select(@overturn_outcomes.map { |key, opt| [ opt[:label], key ] }), id: "overturn_outcome", class: "mb-input"
              end
              html.div(class: "mb-field-group") do
                concat label_tag :overturn_reason, "Overturn reason"
                concat text_area_tag :reason, nil, id: "overturn_reason", required: true, maxlength: 2000, class: "mb-reason"
              end
              html.p(class: "mb-caption") do
                html.plain "Formal overturns link to the superseded decision in immutable history."
                if @item.is_a?(ShoutOut)
                  html.plain "Hiding a live paid shout-out refunds credit; refunded shout-outs stay offline so the author can copy to a new draft."
                end
              end
              html.div(class: "mb-actions") { form.submit "Record formal overturn", class: "mb-button" }
            end
          end)
        end
      end
    end
    html.section(class: "mb-panel") do
      html.h2(class: "profile-section-title") { "AI comparison" }
      html.p(class: "mb-subtitle") { "Jev and Luna offer recommendations. Your decision controls publication." }
      html.ul(class: "moderation-providers", "aria-label": "AI provider configuration") do
        @providers.each do |client|
          html.li do
            concat client.provider == "jev" ? "Jev" : "OpenAI Luna"
            html.plain " · "
            concat client.configured? ? "Key configured" : "Key missing"
          end
        end
      end
      html.p(class: "mb-caption") { "Configured keys do not confirm provider availability. Each comparison records its result or failure." }
      html.div { button_to "Compare with AI", compare_moderation_item_path(type: @item.class.name, id: @item.id, **queue_context), params: { comparison_key: SecureRandom.uuid }, class: "mb-button" }
      @evaluations.each do |evaluation|
        html.article(class: "moderation-evaluation") do
          html.h3 do
            concat evaluation.provider == "jev" ? "Jev" : "OpenAI Luna"
            html.plain " · "
            concat evaluation.choice&.titleize || evaluation.status.titleize
          end
          html.p(class: "mb-caption") do
            html.plain "Revision "
            concat evaluation.revision
            concat " · older content" if evaluation.revision != @item.moderation_revision
            html.plain " · "
            concat evaluation.model
          end
          if evaluation.status == "completed"
            html.p do
              html.plain "Confidence "
              concat number_to_percentage(evaluation.answer["confidence"] * 100, precision: 1)
              html.plain " · "
              concat evaluation.input_tokens || "Unknown"
              html.plain " input tokens · "
              concat evaluation.estimated_usd ? "$#{format('%.8f', evaluation.estimated_usd)} estimated" : "Cost unknown"
              html.plain " · "
              concat evaluation.latency_ms
              html.plain " ms"
            end
          else
            html.p { evaluation.error_code&.humanize || "Comparison in progress" }
          end
        end
      end
    end
  end
  concat render "mixing_board/moderation/detail",
    item: @item,
    queue_path: moderation_path(**queue_context),
    previous_path: (@previous_item ? moderation_item_path(type: @previous_item.class.name, id: @previous_item.id, **queue_context.merge(page: @position == 0 ? @queue.page - 1 : @queue.page)) : nil),
    next_path: (@next_item ? moderation_item_path(type: @next_item.class.name, id: @next_item.id, **queue_context.merge(page: @position == MixingBoard::Queue::DEFAULT_PER_PAGE - 1 ? @queue.page + 1 : @queue.page)) : nil),
    decision_path: moderation_item_path(type: @item.class.name, id: @item.id, **queue_context),
    badge_html: turnaround_target_badge(@item),
    position_label: position_label,
    can_decide: @item.created_by_id != current_ace.id,
    allowed_actions: allowed_actions,
    preview_partial: (@item.is_a?(ShoutOut) ? "moderation/shout_out_detail_preview" : nil),
    escalation: @escalation,
    edit_and_approve_path: (mixing_board_editable?(@item) ? edit_and_approve_moderation_item_path(type: @item.class.name, id: @item.id, **queue_context) : nil),
    edit_panel_open: @edit_panel_open,
    edit_fields_html: edit_fields,
    author_feedback_enabled: @item.is_a?(ShoutOut),
    edit_reason: params[:reason],
    immutable_edit_note: ("Paid shout-out content is immutable during review." if @item.is_a?(ShoutOut)),
    extra_panels_html: extra_panels,
    decisions: @decisions
end
