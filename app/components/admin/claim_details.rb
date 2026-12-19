# frozen_string_literal: true

class Admin::ClaimDetails < ApplicationComponent
  register_value_helper :claim_date_range
  register_value_helper :figure_claim_summary
  register_value_helper :figure_claim_status

  def initialize(claim)
    @claim = claim
  end

  def view_template
    render RoundPanel.new("Claim", id: "claim-details-title") do
      dl(class: "claim-details") do
        figure_link
        case @claim
        when FigureBusinessRelationship then business
        when FigurePracticeRelationship then practice
        when AttributedStatement then statement
        end
        dates unless @claim.is_a?(AttributedStatement)
        detail "Context", @claim.context.presence || "None"
      end
    end
  end

  private

  def detail(label, value)
    dt { label }
    dd { value }
  end

  def figure_link
    dt { "Figure" }
    dd do
      link_to @claim.figure.name, figure_path(@claim.figure)
      plain " · #{@claim.figure.entity_code}"
    end
  end

  def business
    detail "Business", "#{@claim.business.name} · #{@claim.business.entity_code}"
    detail "Relationship", @claim.predicate.humanize
    detail "Compensation", [ @claim.compensation.humanize, @claim.compensation_description ].compact.join(" · ")
    detail "Investment vehicle", @claim.vehicle_name if @claim.vehicle_name
  end

  def practice
    protocol = @claim.protocol
    detail "Relationship", @claim.predicate.humanize
    detail "Protocol", protocol ? "#{protocol.name} · #{protocol.routine.presence || 'no routine recorded'}" : "None"
    detail "Practices", @claim.practices.map(&:name).to_sentence.presence || "None"
    detail "Their explanation", @claim.interpretation.presence || "None recorded"
  end

  def statement
    detail "Submitted by", "Wire #{@claim.wire_label} for #{@claim.wire_ace.public_name}" if @claim.wire_id?
    attribution = @claim.attribution_kind.humanize
    attribution += " by #{@claim.observer&.name || @claim.observer_name}" if @claim.observer_characterization?
    detail "Attribution", attribution
    dt { "Text" }
    dd { blockquote { @claim.text } }
    detail "Topic", @claim.topic&.name || "None"
    practice_context @claim.figure_practice_relationship if @claim.figure_practice_relationship
    if (tenure = @claim.staff_tenure)
      detail "Role at the time", "#{tenure.title} · #{tenure.organization.name}"
    end
    detail "Statement date", @claim.statement_date || "Unknown"
  end

  def practice_context(practice)
    dt { "Practice context" }
    dd do
      link_to figure_claim_summary(practice), admin_figure_claim_path("practice", practice)
      plain " · #{figure_claim_status practice}"
    end
  end

  def dates
    detail "Dates", claim_date_range(@claim) || "Unknown"
    state = @claim.temporal_state.humanize
    state += " as of #{@claim.as_of_date}" if @claim.as_of_date
    detail "State", state
  end
end
