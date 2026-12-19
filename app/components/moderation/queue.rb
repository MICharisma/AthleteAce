class Moderation::Queue < ApplicationComponent
  register_value_helper :turnaround_target_badge

  def initialize(page, context)
    @page = page
    @context = context
  end

  def submissions(title, links:, escalated:, reason:)
    render partial("mixing_board/moderation/queue",
      title: title, header_links: links, **filters, **pagination_links,
      items: @page.items, item_path_proc: method(:item_path), approve_path_proc: method(:item_path),
      bulk_path: bulk_moderation_path(**@context), bulk_reason: reason, escalated_keys: escalated,
      badge_proc: method(:turnaround_target_badge), preview_partials: { "ShoutOut" => "moderation/shout_out_preview" })
  end

  private

  def filters
    {
      counts: @page.counts, selected_type: @page.type, status: @page.status, statuses: MixingBoard::Queue::STATUSES,
      status_path: ->(status) { moderation_path(queue_status: status, item_type: @page.type) },
      queue_path: ->(type) { moderation_path(queue_status: @page.status, item_type: type) }
    }
  end

  def pagination_links
    {
      total: @page.total, page: @page.page, pages: @page.pages, offset: @page.offset,
      page_path: ->(page) { moderation_path(**@context.merge(page: page)) }
    }
  end

  def item_path(item)
    moderation_item_path(type: item.class.name, id: item.id, **@context)
  end
end
