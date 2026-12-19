content_for :title, "Review #{mixing_board_display_for(@item)[:title]}"
list = @item.is_a?(TierLists::ListedItem) ? @item.list : @item
links = @item.is_a?(Rating) ? [] : [["View Playbook", tier_lists.list_path(list)]]
review = Moderation::ItemReview.new(@item, queue_context, previous: @previous_item, following: @next_item)

output_buffer << review.render_in(self) do |page|
  page.submission decisions: @decisions, escalation: @escalation, links: links
end
