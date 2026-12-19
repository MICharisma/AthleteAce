# frozen_string_literal: true

class Admin::FigureClaimForm < Admin::ClaimForm
  register_output_helper :hidden_field_tag
  register_output_helper :check_box_tag

  def initialize(claim:, kind:, error:)
    @claim = claim
    @kind = kind
    @error = error
  end

  def view_template
    persisted = @claim.persisted?
    url = persisted ? admin_figure_claim_path(@kind, @claim) : admin_create_figure_claim_path(@kind)
    reload = admin_edit_figure_claim_path(@kind, @claim) if persisted
    editor :claim, url, method: persisted ? :patch : :post, reload: reload do
      yield self
      paragraph :context, @claim.context
      p(class: "round-caption") { "Saving a change returns a published claim to pending review." }
      actions "Save claim", cancel: persisted ? url : admin_figure_claims_path
    end
  end

  def identity(figure_code)
    if @claim.persisted?
      hidden_field_tag :revision, @claim.moderation_revision
    else
      field :entity_code, @claim.entity_code, label: "Entity code", hint: "Keep the generated code or enter a semantic one, like BUSINESS_TIE-REYES-HARBOR_COFFEE."
    end
    field :figure_code, figure_code, label: "Figure entity code", hint: "The Figure this claim is about, such as FIGURE-KERR_STEVE.", required: true
  end

  def business(businesses)
    choices :business_id, businesses.map { [ "#{it.name} · #{it.entity_code}", it.id ] }, @claim.business_id, label: "Business", blank: "Choose a business"
    choices :predicate, FigureBusinessRelationship::PREDICATES.map { [ it.humanize, it ] }, @claim.predicate, label: "Relationship"
    choices :compensation, FigureBusinessRelationship::COMPENSATIONS.map { [ it.humanize, it ] }, @claim.compensation, label: "Compensation"
    paragraph :compensation_description, @claim.compensation_description, hint: "The source's own description. Endorsements, promotions and sponsorships only."
    field :vehicle_name, @claim.vehicle_name, label: "Investment vehicle", hint: "A fund or holding company named by the source. Investments only."
  end

  def practice(protocols, practices, selected_ids)
    choices :predicate, FigurePracticeRelationship::PREDICATES.map { [ it.humanize, it ] }, @claim.predicate, label: "Relationship"
    choices :protocol_id, protocols.map { [ "#{it.name} · #{it.entity_code}", it.id ] }, @claim.protocol_id, label: "Protocol", blank: "No protocol"
    practice_choices practices, selected_ids
    paragraph :interpretation, @claim.interpretation, label: "Their explanation", hint: "The Figure's own wording connecting the protocol and practices."
  end

  def statement(topics, practice_claims, staff_tenures)
    choices :attribution_kind, AttributedStatement::KINDS.map { [ it.humanize, it ] }, @claim.attribution_kind, label: "Attribution"
    paragraph :text, @claim.text, hint: "Exact wording for quotes, including qualifiers."
    field :observer_code, @claim.observer&.entity_code, label: "Observer Figure code", hint: "Observer characterizations only."
    field :observer_name, @claim.observer_name, label: "Observer name", hint: "When the observer has no Figure."
    choices :topic_id, topics.map { [ it.name, it.id ] }, @claim.topic_id, label: "Topic", blank: "No topic"
    choices :figure_practice_relationship_id, practice_claims.map { [ "#{it.protocol&.name || 'Practices'} · #{it.entity_code}", it.id ] }, @claim.figure_practice_relationship_id, label: "Practice context", blank: "None"
    choices :staff_tenure_id, staff_tenures.map { [ "#{it.title} · #{it.organization.name}", it.id ] }, @claim.staff_tenure_id, label: "Role at the time", blank: "None"
    field :statement_date, @claim.statement_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
  end

  def dates
    field :start_date, @claim.start_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
    field :end_date, @claim.end_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
    choices :temporal_state, TemporalClaim::STATES.map { [ it.humanize, it ] }, @claim.temporal_state, label: "State"
    field :as_of_date, @claim.as_of_date, label: "As of", hint: "Required for reported current. #{FigureClaimsHelper::PARTIAL_DATE_HINT}"
  end

  private

  def practice_choices(practices, selected_ids)
    fieldset(class: "claim-practices") do
      legend { "Practices this Figure connects here" }
      hidden_field_tag "claim[practice_ids][]", ""
      selected = selected_ids&.compact_blank&.map(&:to_s) || @claim.practice_connections.map(&:practice_id)
      practices.each do |practice|
        label do
          check_box_tag "claim[practice_ids][]", practice.id, selected.include?(practice.id), id: "claim_practice_#{practice.id}"
          whitespace
          plain practice.name
        end
      end
    end
  end
end
