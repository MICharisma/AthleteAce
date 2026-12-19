output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Moderation queue"
  concat render "mixing_board/moderation/queue",
    items: @queue.items,
    counts: @queue.counts,
    selected_type: @queue.type,
    status: @queue.status,
    statuses: MixingBoard::Queue::STATUSES,
    total: @queue.total,
    page: @queue.page,
    pages: @queue.pages,
    offset: @queue.offset,
    title: "Review queue",
    header_links: [
      [ "Reports inbox", reports_path ],
      [ "Content reports", moderate_content_reports_path ],
      [ "Escalations", escalations_path ]
    ],
    status_path: ->(status) { moderation_path(queue_status: status, item_type: @queue.type) },
    queue_path: ->(type) { moderation_path(queue_status: @queue.status, item_type: type) },
    page_path: ->(page) { moderation_path(**queue_context.merge(page: page)) },
    item_path_proc: ->(item) { moderation_item_path(type: item.class.name, id: item.id, **queue_context) },
    approve_path_proc: ->(item) { moderation_item_path(type: item.class.name, id: item.id, **queue_context) },
    bulk_path: bulk_moderation_path(**queue_context),
    bulk_reason: params[:reason],
    escalated_keys: @escalated_keys,
    badge_proc: ->(item) { turnaround_target_badge(item) },
    preview_partials: { "ShoutOut" => "moderation/shout_out_preview" }
end
