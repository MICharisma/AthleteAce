output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Review #{mixing_board_display_for(@item)[:title]}"
  list = @item.is_a?(TierLists::ListedItem) ? @item.list : @item
  concat render "mixing_board/moderation/detail",
    item: @item,
    queue_path: moderation_path(**queue_context),
    decision_path: moderation_item_path(type: @item.class.name, id: @item.id, **queue_context),
    previous_path: @previous_item && moderation_item_path(type: @previous_item.class.name, id: @previous_item.id, **queue_context),
    next_path: @next_item && moderation_item_path(type: @next_item.class.name, id: @next_item.id, **queue_context),
    context_links: @item.is_a?(Rating) ? [] : [["View Playbook", tier_lists.list_path(list)]],
    decisions: @decisions,
    escalation: @escalation,
    can_decide: @escalation.nil? && mixing_board_pending?(@item) && MixingBoard::ActorIdentity.owner_of(@item) != current_ace
end
