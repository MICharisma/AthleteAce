class Moderation::Queue < ApplicationComponent
  register_value_helper :turnaround_target_badge

  def initialize(page, context)
    @page = page
    @context = context
  end

  def submissions(title, links:, escalated:, reason:)
    render MixingBoard::ReviewQueue.new(@page, title: title, links: links,
      statuses: MixingBoard::Queue::STATUSES,
      status_path: ->(status) { moderation_path(queue_status: status, item_type: @page.type) },
      queue_path: ->(**filters) { moderation_path(queue_status: @page.status, **filters) },
      page_path: ->(page) { moderation_path(**@context.merge(page: page)) },
      item_path: method(:item_path), bulk_path: bulk_moderation_path(**@context), bulk_reason: reason,
      escalated_keys: escalated, badge: method(:turnaround_target_badge),
      preview_partials: { "ShoutOut" => "moderation/shout_out_preview" })
  end

  private

  def item_path(item)
    moderation_item_path(type: item.class.name, id: item.id, **@context)
  end
end
