display = admin_display_for(@item)
content_for :title, "Review #{display[:type_label]}: #{display[:title]}"
review = Moderation::ItemReview.new(@item, queue_context, previous: @previous_item, following: @next_item)

output_buffer << review.render_in(self) do |page|
  page.detail @queue, @position, decisions: @decisions, escalation: @escalation, edit_open: @edit_panel_open, reason: params[:reason] do
    page.render Moderation::EscalationEntry.new(subject: @item, escalation: @escalation)
    if current_ace.admin? && @escalation.nil? && @overturn_target.present? && @overturn_outcomes.any?
      page.overturn @overturn_target, @overturn_outcomes, @overturn_blocker
    end
    page.comparison @providers, @evaluations
  end
end
