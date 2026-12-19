# frozen_string_literal: true

class Moderation::OverturnForm < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :l
  register_value_helper :options_for_select
  register_output_helper :ace_identity
  register_output_helper :label_tag
  register_output_helper :select_tag
  register_output_helper :text_area_tag

  def initialize(item:, target:, outcomes:, blocker:, url:)
    @item = item
    @target = target
    @outcomes = outcomes
    @blocker = blocker
    @url = url
  end

  def view_template
    section(class: "mb-panel", aria: { labelledby: "formal-overturn-heading" }) do
      h2(id: "formal-overturn-heading", class: "profile-section-title") { "Formal overturn" }
      p(class: "mb-caption") do
        plain "Overturning #{@target.action} decision from #{l @target.created_at, format: :long} by "
        @target.actor ? ace_identity(@target.actor) : plain("System or deleted account")
        plain "."
      end
      if @blocker.present?
        p(class: "mb-caption") { @blocker }
      else
        decision_form
      end
    end
  end

  private

  def decision_form
    form_with url: @url, method: :post do |form|
      form.hidden_field :revision, value: @item.moderation_revision
      form.hidden_field :status, value: @item.moderation_status
      form.hidden_field :target_decision_id, value: @target.id
      div(style: "display: grid; gap: 0.75rem;") do
        div(class: "mb-field-group") do
          label_tag :overturn_outcome, "Overturn outcome"
          select_tag :outcome, options_for_select(outcome_options), id: "overturn_outcome", class: "mb-input"
        end
        div(class: "mb-field-group") do
          label_tag :overturn_reason, "Overturn reason"
          text_area_tag :reason, nil, id: "overturn_reason", required: true, maxlength: 2000, class: "mb-reason"
        end
        p(class: "mb-caption") do
          plain "Formal overturns link to the superseded decision in immutable history."
          if @item.is_a?(ShoutOut)
            plain "Hiding a live paid shout-out refunds credit; refunded shout-outs stay offline so the author can copy to a new draft."
          end
        end
        div(class: "mb-actions") { form.submit "Record formal overturn", class: "mb-button" }
      end
    end
  end

  def outcome_options
    @outcomes.map { |key, option| [ option[:label], key ] }
  end
end
