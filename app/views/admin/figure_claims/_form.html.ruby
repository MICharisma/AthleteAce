output_buffer << Phlex::HTML.render_in(self) do |html|
  kind = params[:kind]
  if @error
    html.div(role: "alert", class: "round-panel") do
      html.p { @error }
      if @claim.persisted?
        concat link_to "Reload current claim", admin_edit_figure_claim_path(kind, @claim), class: "tool-link"
      end
    end
  end
  html.section(class: "round-panel") do
    concat(form_with scope: :claim, url: @claim.persisted? ? admin_figure_claim_path(kind, @claim) : admin_create_figure_claim_path(kind), method: @claim.persisted? ? :patch : :post, class: "people-actions catalog-form" do |form|
      if @claim.persisted?
        concat hidden_field_tag :revision, @claim.moderation_revision
      else
        concat claim_text_field form, :entity_code, @claim.entity_code, label: "Entity code", hint: "Keep the generated code or enter a semantic one, like BUSINESS_TIE-REYES-HARBOR_COFFEE."
      end
      concat claim_text_field form, :figure_code, @figure_code, label: "Figure entity code", hint: "The Figure this claim is about, such as FIGURE-KERR_STEVE.", required: true
      case kind
      when "business"
        concat claim_select form, :business_id, @businesses.map { [ "#{it.name} · #{it.entity_code}", it.id ] }, @claim.business_id, label: "Business", blank: "Choose a business"
        concat claim_select form, :predicate, FigureBusinessRelationship::PREDICATES.map { [ it.humanize, it ] }, @claim.predicate, label: "Relationship"
        concat claim_select form, :compensation, FigureBusinessRelationship::COMPENSATIONS.map { [ it.humanize, it ] }, @claim.compensation, label: "Compensation"
        concat claim_text_area form, :compensation_description, @claim.compensation_description, hint: "The source's own description. Endorsements, promotions and sponsorships only."
        concat claim_text_field form, :vehicle_name, @claim.vehicle_name, label: "Investment vehicle", hint: "A fund or holding company named by the source. Investments only."
      when "practice"
        concat claim_select form, :predicate, FigurePracticeRelationship::PREDICATES.map { [ it.humanize, it ] }, @claim.predicate, label: "Relationship"
        concat claim_select form, :protocol_id, @protocols.map { [ "#{it.name} · #{it.entity_code}", it.id ] }, @claim.protocol_id, label: "Protocol", blank: "No protocol"
        html.fieldset(class: "claim-practices") do
          html.legend { "Practices this Figure connects here" }
          concat hidden_field_tag "claim[practice_ids][]", ""
          selected = params.dig(:claim, :practice_ids)&.compact_blank&.map(&:to_s) || @claim.practice_connections.map(&:practice_id)
          @practices.each do |practice|
            html.label do
              concat check_box_tag "claim[practice_ids][]", practice.id, selected.include?(practice.id), id: "claim_practice_#{practice.id}"
              html.whitespace
              concat practice.name
            end
          end
        end
        concat claim_text_area form, :interpretation, @claim.interpretation, label: "Their explanation", hint: "The Figure's own wording connecting the protocol and practices."
      when "statement"
        concat claim_select form, :attribution_kind, AttributedStatement::KINDS.map { [ it.humanize, it ] }, @claim.attribution_kind, label: "Attribution"
        concat claim_text_area form, :text, @claim.text, hint: "Exact wording for quotes, including qualifiers."
        concat claim_text_field form, :observer_code, @claim.observer&.entity_code, label: "Observer Figure code", hint: "Observer characterizations only."
        concat claim_text_field form, :observer_name, @claim.observer_name, label: "Observer name", hint: "When the observer has no Figure."
        concat claim_select form, :topic_id, @topics.map { [ it.name, it.id ] }, @claim.topic_id, label: "Topic", blank: "No topic"
        concat claim_select form, :figure_practice_relationship_id, @practice_claims.map { [ "#{it.protocol&.name || 'Practices'} · #{it.entity_code}", it.id ] }, @claim.figure_practice_relationship_id, label: "Practice context", blank: "None"
        concat claim_select form, :staff_tenure_id, @staff_tenures.map { [ "#{it.title} · #{it.organization.name}", it.id ] }, @claim.staff_tenure_id, label: "Role at the time", blank: "None"
        concat claim_text_field form, :statement_date, @claim.statement_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
      end
      unless kind == "statement"
        concat claim_text_field form, :start_date, @claim.start_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
        concat claim_text_field form, :end_date, @claim.end_date, hint: FigureClaimsHelper::PARTIAL_DATE_HINT
        concat claim_select form, :temporal_state, TemporalClaim::STATES.map { [ it.humanize, it ] }, @claim.temporal_state, label: "State"
        concat claim_text_field form, :as_of_date, @claim.as_of_date, label: "As of", hint: "Required for reported current. #{FigureClaimsHelper::PARTIAL_DATE_HINT}"
      end
      concat claim_text_area form, :context, @claim.context
      html.p(class: "round-caption") { "Saving a change returns a published claim to pending review." }
      html.div(class: "page-actions") do
        concat form.submit "Save claim", class: "tool-button"
        concat link_to "Cancel", @claim.persisted? ? admin_figure_claim_path(kind, @claim) : admin_figure_claims_path, class: "tool-link"
      end
    end)
  end
end
