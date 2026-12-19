# frozen_string_literal: true

class Admin::ClaimReview < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :current_ace
  register_output_helper :hidden_field_tag
  register_output_helper :label_tag
  register_output_helper :text_area_tag

  def initialize(claim:, kind:, digest:, problems:)
    @claim = claim
    @kind = kind
    @digest = digest
    @problems = problems
  end

  def view_template
    render RoundPanel.new("Review", id: "claim-review-title") do
      p(class: "round-caption") { "Publishing records your editorial review of this exact revision and evidence. It doesn't independently prove the claim. A dead link alone doesn't make a claim false." }
      if @claim.pending? && @problems.any?
        p { "Before publishing:" }
        ul { @problems.each { |problem| li { problem } } }
      end
      if @claim.is_a?(AttributedStatement) && @claim.proposed_by_wire_of?(current_ace)
        p { "Another admin must review your Wire’s statement." }
      else
        FigureClaims::Review.actions_for(@claim).each { |action| review_form action }
      end
    end
  end

  private

  def review_form(action)
    form_with url: admin_review_figure_claim_path(@kind, @claim), class: "people-actions" do |form|
      hidden_field_tag :review_action, action
      hidden_field_tag :revision, @claim.moderation_revision
      hidden_field_tag :status, @claim.moderation_status
      hidden_field_tag :digest, @digest
      if %w[reject withdraw].include?(action)
        label_tag "reason_#{action}", "Reason to #{action}"
        text_area_tag :reason, nil, id: "reason_#{action}", rows: 2, maxlength: 2000, class: "moderation-reason", required: true
      end
      form.submit(label_for(action), class: "tool-button", disabled: action == "publish" && @problems.any?)
    end
  end

  def label_for(action)
    return "Publish revision #{@claim.moderation_revision}" if action == "publish"

    { "reject" => "Reject", "withdraw" => "Withdraw", "reopen" => "Reopen for review" }.fetch(action)
  end
end
