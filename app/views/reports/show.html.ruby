content_for :head, tag.meta(name: "turbo-cache-control", content: "no-cache")

output_buffer << Moderation::ReportReview.new(@post).render_in(self) do |review|
  unless @history_only
    review.reported_post
    review.open_reasons @reason_counts, escalation: @escalation, own_report: @own_report, last_report_id: @last_report_id
  end
  review.render ResultsFrame.new do
    review.history @reports, @pagy
  end
end
