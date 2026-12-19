content_for :title, "Escalation: #{@escalation.subject_label}"

output_buffer << Moderation::EscalationPage.new(@escalation, @subject).render_in(self) do |page|
  page.heading
  page.captured_case
  if @escalation.resolved_at?
    page.resolution
  elsif @can_resolve
    page.resolution_form @resolutions, current_content: @current_content
  else
    page.handoff own_report: @own_report
  end
end
