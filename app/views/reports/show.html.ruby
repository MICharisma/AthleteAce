output_buffer << Moderation::ReportReview.new(@post).render_in(self) do |review|
  review.reported_post
  review.open_reasons @reason_counts, escalation: @escalation, own_report: @own_report, last_report_id: @last_report_id
  review.history @reports, @pagy
end
