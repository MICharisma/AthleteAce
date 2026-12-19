# frozen_string_literal: true

class Moderation::ItemReview < ApplicationComponent
  register_value_helper :current_ace
  register_value_helper :turnaround_target_badge
  register_value_helper :mixing_board_pending?
  register_value_helper :mixing_board_editable?
  register_value_helper :mixing_board_editable_fields_for

  def initialize(item, context, previous:, following:)
    @item = item
    @context = context
    @previous = previous
    @following = following
  end

  def submission(decisions:, escalation:, links:)
    render partial("mixing_board/moderation/detail",
      **navigation, item: @item, decisions: decisions, escalation: escalation, context_links: links,
      can_decide: escalation.nil? && mixing_board_pending?(@item) && MixingBoard::ActorIdentity.owner_of(@item) != current_ace)
  end

  def detail(queue, position, decisions:, escalation:, edit_open:, reason:, &panels)
    editable = mixing_board_editable?(@item)
    render partial("mixing_board/moderation/detail",
      **navigation(position), item: @item, decisions: decisions, escalation: escalation,
      badge_html: turnaround_target_badge(@item), position_label: position_label(queue, position),
      can_decide: @item.created_by_id != current_ace.id, allowed_actions: allowed_actions,
      edit_and_approve_path: (edit_and_approve_moderation_item_path(**item_params) if editable),
      edit_panel_open: edit_open, edit_reason: reason,
      edit_fields_html: (edit_fields if editable && @item.moderation_status == "pending"),
      **shout_out_options, extra_panels_html: capture(&panels))
  end

  def overturn(target, outcomes, blocker)
    render Moderation::OverturnForm.new(item: @item, target: target, outcomes: outcomes, blocker: blocker,
      url: overturn_moderation_item_path(**item_params))
  end

  def comparison(providers, evaluations)
    render Moderation::Comparison.new(item: @item, providers: providers, evaluations: evaluations,
      url: compare_moderation_item_path(**item_params))
  end

  private

  def navigation(position = nil)
    page = @context.fetch(:page)
    {
      queue_path: moderation_path(**@context),
      decision_path: moderation_item_path(**item_params),
      previous_path: neighbor_path(@previous, position == 0 ? page - 1 : page),
      next_path: neighbor_path(@following, position == MixingBoard::Queue::DEFAULT_PER_PAGE - 1 ? page + 1 : page)
    }
  end

  def item_params
    { type: @item.class.name, id: @item.id, **@context }
  end

  def neighbor_path(item, page)
    moderation_item_path(type: item.class.name, id: item.id, **@context.merge(page: page)) if item
  end

  def position_label(queue, position)
    place = position ? "#{queue.offset + position + 1} of #{queue.total}" : "Outside this queue"
    "#{place} · #{queue.type&.pluralize || 'All submissions'} · #{queue.status}"
  end

  def allowed_actions
    return %w[approve reject] if @item.moderation_status == "pending"
    return %w[hide] if @item.approved?
    return [] if @item.is_a?(ShoutOut) && @item.funding_status == "refunded"

    %w[reopen]
  end

  def shout_out_options
    return {} unless @item.is_a?(ShoutOut)

    {
      preview_partial: "moderation/shout_out_detail_preview",
      author_feedback_enabled: true,
      immutable_edit_note: "Paid shout-out content is immutable during review."
    }
  end

  def edit_fields
    capture { render Moderation::ProposalFields.new(item: @item, fields: mixing_board_editable_fields_for(@item)) }
  end
end
