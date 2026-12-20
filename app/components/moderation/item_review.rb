# frozen_string_literal: true

class Moderation::ItemReview < ApplicationComponent
  register_value_helper :current_ace
  register_value_helper :turnaround_target_badge
  register_value_helper :mixing_board_pending?
  register_value_helper :mixing_board_editable?
  register_value_helper :mixing_board_editable_fields_for

  def initialize(item, context, navigation)
    @item = item
    @context = context
    @navigation = navigation
  end

  def submission(decisions:, escalation:, links:)
    render MixingBoard::ReviewDetail.new(@item, **review_paths, decisions: decisions, escalation: escalation, context_links: links,
      can_decide: escalation.nil? && mixing_board_pending?(@item) && MixingBoard::ActorIdentity.owner_of(@item) != current_ace)
  end

  def detail(decisions:, escalation:, edit_open:, reason:, &panels)
    render MixingBoard::ReviewDetail.new(@item, **review_paths, decisions: decisions, escalation: escalation,
      badge_html: turnaround_target_badge(@item),
      position_label: @navigation.position_label(type_label: @context[:item_type]&.pluralize, outside: "Outside this queue"),
      can_decide: @item.created_by_id != current_ace.id, allowed_actions: allowed_actions,
      edit_form: edit_form(edit_open, reason), **shout_out_options), &panels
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

  def review_paths
    neighbors = @navigation.paths do |item, **page|
      moderation_item_path(type: item.class.name, id: item.id, **@context.merge(page))
    end
    { queue_path: moderation_path(**@context), decision_path: moderation_item_path(**item_params), **neighbors }
  end

  def item_params
    { type: @item.class.name, id: @item.id, **@context }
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

  def edit_form(open, reason)
    return unless @item.moderation_status == "pending" && mixing_board_editable?(@item)

    fields = Moderation::ProposalFields.new(item: @item, fields: mixing_board_editable_fields_for(@item))
    MixingBoard::EditAndApproveForm.new(@item, path: edit_and_approve_moderation_item_path(**item_params),
      fields: fields, open: open, reason: reason)
  end
end
