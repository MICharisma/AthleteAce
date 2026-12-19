output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, figure_claim_summary(@claim)
  kind = claim_kind(@claim)
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to claims", admin_figure_claims_path(status: @claim.moderation_status), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") do
          html.plain "Admin · Figure claim · "
          concat figure_claim_status(@claim)
        end
        html.h1(class: "page-title") { figure_claim_summary(@claim) }
        html.p do
          concat @claim.entity_code
          html.plain " · revision "
          concat @claim.moderation_revision
        end
      end
    end
    if @error
      html.div(role: "alert", class: "round-panel") do
        html.p { @error }
        concat link_to "Reload", admin_figure_claim_path(kind, @claim), class: "tool-link"
      end
    end
    html.div(class: "page-actions") do
      concat link_to "Edit claim", admin_edit_figure_claim_path(kind, @claim), class: "tool-button"
      concat link_to "Add attestation", admin_new_claim_attestation_path(kind, @claim), class: "tool-button"
    end
    html.section(class: "round-panel", "aria-labelledby": "claim-details-title") do
      html.h2(id: "claim-details-title", class: "profile-section-title") { "Claim" }
      html.dl(class: "claim-details") do
        html.dt { "Figure" }
        html.dd do
          concat link_to @claim.figure.name, figure_path(@claim.figure)
          html.plain " · "
          concat @claim.figure.entity_code
        end
        case @claim
        when FigureBusinessRelationship
          html.dt { "Business" }
          html.dd do
            concat @claim.business.name
            html.plain " · "
            concat @claim.business.entity_code
          end
          html.dt { "Relationship" }
          html.dd { @claim.predicate.humanize }
          html.dt { "Compensation" }
          html.dd do
            concat @claim.compensation.humanize
            concat " · #{@claim.compensation_description}" if @claim.compensation_description
          end
          if @claim.vehicle_name
            html.dt { "Investment vehicle" }
            html.dd { @claim.vehicle_name }
          end
        when FigurePracticeRelationship
          html.dt { "Relationship" }
          html.dd { @claim.predicate.humanize }
          html.dt { "Protocol" }
          html.dd { @claim.protocol ? "#{@claim.protocol.name} · #{@claim.protocol.routine.presence || 'no routine recorded'}" : "None" }
          html.dt { "Practices" }
          html.dd { @claim.practices.map(&:name).to_sentence.presence || "None" }
          html.dt { "Their explanation" }
          html.dd { @claim.interpretation.presence || "None recorded" }
        when AttributedStatement
          if @claim.wire_id?
            html.dt { "Submitted by" }
            html.dd do
              html.plain "Wire "
              concat @claim.wire_label
              html.plain " for "
              concat @claim.wire_ace.public_name
            end
          end
          html.dt { "Attribution" }
          html.dd do
            concat @claim.attribution_kind.humanize
            concat " by #{@claim.observer&.name || @claim.observer_name}" if @claim.observer_characterization?
          end
          html.dt { "Text" }
          html.dd do
            html.blockquote { @claim.text }
          end
          html.dt { "Topic" }
          html.dd { @claim.topic&.name || "None" }
          if @claim.figure_practice_relationship
            html.dt { "Practice context" }
            html.dd do
              concat link_to figure_claim_summary(@claim.figure_practice_relationship), admin_figure_claim_path("practice", @claim.figure_practice_relationship)
              html.plain " · "
              concat figure_claim_status(@claim.figure_practice_relationship)
            end
          end
          if @claim.staff_tenure
            html.dt { "Role at the time" }
            html.dd do
              concat @claim.staff_tenure.title
              html.plain " · "
              concat @claim.staff_tenure.organization.name
            end
          end
          html.dt { "Statement date" }
          html.dd { @claim.statement_date || "Unknown" }
        end
        unless @claim.is_a?(AttributedStatement)
          html.dt { "Dates" }
          html.dd { claim_date_range(@claim) || "Unknown" }
          html.dt { "State" }
          html.dd do
            concat @claim.temporal_state.humanize
            concat " as of #{@claim.as_of_date}" if @claim.as_of_date
          end
        end
        html.dt { "Context" }
        html.dd { @claim.context.presence || "None" }
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "claim-evidence-title") do
      html.h2(id: "claim-evidence-title", class: "profile-section-title") { "Evidence" }
      if @claim.attestations.empty?
        html.p { "No attestations yet." }
      end
      html.ul(class: "wallet-history claim-evidence") do
        @claim.attestations.includes(:author, :entered_by).each do |attestation|
          html.li(id: (dom_id(attestation, :preview_for)).to_s) do
            html.p do
              html.strong { attestation.content_form.humanize }
              html.plain " · "
              concat attestation.entity_code
              concat " · incomplete" unless attestation.complete?
            end
            if attestation.body
              html.blockquote { attestation.body }
            end
            [ attestation.url, attestation.media_url ].compact.uniq.each do |url|
              html.p { link_to url, url, rel: "noopener noreferrer nofollow", target: "_blank" }
            end
            if attestation.excerpt
              html.p do
                html.plain "“"
                concat attestation.excerpt
                html.plain "”"
                concat " · #{attestation.locator}" if attestation.locator
              end
            elsif attestation.locator
              html.p { attestation.locator }
            end
            html.p(class: "round-caption") do
              html.plain "By "
              concat attestation.author&.name || attestation.author_name || "unknown author"
              html.plain " · "
              concat [ attestation.source_title, attestation.publisher ].compact.join(", ").presence || "source untitled"
              html.plain " · published "
              concat attestation.published_on || "date unknown"
              html.plain " · captured "
              concat attestation.captured_at ? l(attestation.captured_at, format: :long) : "unknown"
              html.plain " · entered by "
              concat attestation.entered_by&.public_name || "import or maintenance"
            end
            html.p { attestation.context.presence || "No explanation of what this supports." }
            html.div(class: "page-actions") do
              concat link_to "Edit", admin_edit_claim_attestation_path(kind, @claim, attestation), class: "tool-link"
              concat button_to "Remove", admin_claim_attestation_path(kind, @claim, attestation), method: :delete, class: "tool-link", form: { data: { turbo_confirm: "Remove this attestation? The claim returns to pending review." } }
            end
          end
        end
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "claim-review-title") do
      html.h2(id: "claim-review-title", class: "profile-section-title") { "Review" }
      html.p(class: "round-caption") { "Publishing records your editorial review of this exact revision and evidence. It doesn't independently prove the claim. A dead link alone doesn't make a claim false." }
      if @claim.pending? && @problems.any?
        html.p { "Before publishing:" }
        html.ul do
          @problems.each do |problem|
            html.li { problem }
          end
        end
      end
      actions = { "pending" => %w[publish reject], "approved" => %w[withdraw], "rejected" => %w[reopen], "hidden" => %w[reopen] }.fetch(@claim.moderation_status)
      if @claim.is_a?(AttributedStatement) && @claim.proposed_by_wire_of?(current_ace)
        html.p { "Another admin must review your Wire’s statement." }
        actions = []
      end
      actions.each do |action|
        concat(form_with url: admin_review_figure_claim_path(kind, @claim), class: "people-actions" do |form|
          concat hidden_field_tag :review_action, action
          concat hidden_field_tag :revision, @claim.moderation_revision
          concat hidden_field_tag :status, @claim.moderation_status
          concat hidden_field_tag :digest, @digest
          if %w[reject withdraw].include?(action)
            concat label_tag "reason_#{action}", "Reason to #{action}"
            concat text_area_tag :reason, nil, id: "reason_#{action}", rows: 2, maxlength: 2000, class: "moderation-reason", required: true
          end
          concat form.submit({ "publish" => "Publish revision #{@claim.moderation_revision}", "reject" => "Reject", "withdraw" => "Withdraw", "reopen" => "Reopen for review" }.fetch(action), class: "tool-button", disabled: action == "publish" && @problems.any?)
        end)
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "claim-history-title") do
      html.h2(id: "claim-history-title", class: "profile-section-title") { "Decision history" }
      if @decisions.empty?
        html.p { "No decisions yet." }
      end
      html.ul(class: "wallet-history") do
        @decisions.each do |decision|
          html.li do
            concat decision.action.humanize
            html.plain " · revision "
            concat decision.revision
            html.plain " · "
            concat decision.actor&.public_name || "System"
            html.plain " · "
            concat l decision.created_at, format: :long
            if decision.internal_reason
              html.p { decision.internal_reason }
            end
          end
        end
      end
    end
  end
end
