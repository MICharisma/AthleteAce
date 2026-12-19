# frozen_string_literal: true

class Admin::ClaimsDirectory < Admin::Page
  include Phlex::Rails::Helpers::DOMID

  register_value_helper :figure_claim_summary
  register_value_helper :figure_claim_status
  register_value_helper :claim_kind
  register_value_helper :l

  KINDS = { "business" => "business tie", "practice" => "practice relationship", "statement" => "statement" }.freeze

  def overview(status)
    heading figure_claim_status(status), eyebrow: "Admin · Figure claims" do
      p { "Business ties, practice relationships and attributed statements. Only published claims are public." }
    end
    div(class: "page-actions") do
      KINDS.each do |kind, label|
        link_to "New #{label}", admin_new_figure_claim_path(kind), class: "tool-button"
      end
      link_to "Businesses, practices, protocols & topics", admin_claim_identities_path, class: "tool-link"
    end
  end

  def filters(current_status, current_kind, counts)
    nav(class: "page-actions", "aria-label": "Filter claims") do
      ReviewedClaim::STATUSES.each do |status|
        link_to "#{figure_claim_status(status)} (#{counts[status]})", admin_figure_claims_path(status: status, kind: current_kind), class: "tool-link", aria: { current: (status == current_status ? "page" : nil) }
      end
      [ [ "All kinds", nil ], [ "Business", "business" ], [ "Practice", "practice" ], [ "Statements", "statement" ] ].each do |label, kind|
        link_to label, admin_figure_claims_path(status: current_status, kind: kind), class: "tool-link", aria: { current: (kind == current_kind ? "page" : nil) }
      end
    end
  end

  def results(claims)
    section(class: "round-panel") { p { "No matching claims." } } if claims.empty?
    ul(class: "wallet-history") do
      claims.each do |claim|
        li(id: dom_id(claim, :admin_row_for)) do
          link_to figure_claim_summary(claim), admin_figure_claim_path(claim_kind(claim), claim)
          p(class: "round-caption") do
            plain "#{claim.entity_code} · revision #{claim.moderation_revision} · "
            plain "#{pluralize claim.attestations.size, 'attestation'} · updated #{l claim.updated_at, format: :long}"
          end
        end
      end
    end
    if claims.size == Admin::FigureClaimsController::LIST_LIMIT
      p(class: "round-caption") { "Showing the #{claims.size} most recently updated." }
    end
  end
end
