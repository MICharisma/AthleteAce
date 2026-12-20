content_for :title, "Moderation queue"

output_buffer << Moderation::Queue.new(@queue, queue_context).render_in(self) do |queue|
  queue.render ResultsFrame.new do
    queue.submissions "Review queue", escalated: @escalated_keys, reason: params[:reason], links: [
      [ "Reports inbox", reports_path ],
      [ "Content reports", moderate_content_reports_path ],
      [ "Escalations", escalations_path ]
    ]
  end
end
