# frozen_string_literal: true

class Admin::ClaimPage < Admin::Page
  register_value_helper :figure_claim_status
  register_value_helper :figure_claim_summary
  register_value_helper :l

  def initialize(claim, kind)
    @claim = claim
    @kind = kind
  end

  def overview
    link_to "Back to claims", admin_figure_claims_path(status: @claim.moderation_status), class: "tool-link"
    heading figure_claim_summary(@claim), eyebrow: "Admin · Figure claim · #{figure_claim_status @claim}" do
      p { revision }
    end
  end

  def edit_heading
    link_to "Back to claim", admin_figure_claim_path(@kind, @claim), class: "tool-link"
    heading "Edit claim", eyebrow: "Admin · Figure claims · #{figure_claim_status @claim}" do
      p { "#{figure_claim_summary @claim} · #{revision}" }
    end
  end

  def evidence_heading(title)
    link_to "Back to claim", admin_figure_claim_path(@kind, @claim), class: "tool-link"
    heading title, eyebrow: "Admin · Figure claims · Evidence" do
      p { figure_claim_summary @claim }
    end
  end

  def actions(error)
    if error
      div(role: "alert", class: "round-panel") do
        p { error }
        link_to "Reload", admin_figure_claim_path(@kind, @claim), class: "tool-link"
      end
    end
    div(class: "page-actions") do
      link_to "Edit claim", admin_edit_figure_claim_path(@kind, @claim), class: "tool-button"
      link_to "Add attestation", admin_new_claim_attestation_path(@kind, @claim), class: "tool-button"
    end
  end

  def history(decisions)
    render RoundPanel.new("Decision history", id: "claim-history-title") do
      render AccountHistory.new(decisions, empty: "No decisions yet.") do |decision|
        plain "#{decision.action.humanize} · revision #{decision.revision} · "
        plain "#{decision.actor&.public_name || 'System'} · #{l decision.created_at, format: :long}"
        p { decision.internal_reason } if decision.internal_reason
      end
    end
  end

  private

  def revision
    "#{@claim.entity_code} · revision #{@claim.moderation_revision}"
  end
end
