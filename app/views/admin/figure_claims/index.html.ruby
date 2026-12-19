output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Figure claims"
  html.div(class: "moderation-page people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Figure claims" }
        html.h1(class: "page-title") { figure_claim_status(@status) }
        html.p { "Business ties, practice relationships and attributed statements. Only published claims are public." }
      end
    end
    html.div(class: "page-actions") do
      concat link_to "New business tie", admin_new_figure_claim_path("business"), class: "tool-button"
      concat link_to "New practice relationship", admin_new_figure_claim_path("practice"), class: "tool-button"
      concat link_to "New statement", admin_new_figure_claim_path("statement"), class: "tool-button"
      concat link_to "Businesses, practices, protocols & topics", admin_claim_identities_path, class: "tool-link"
    end
    html.nav(class: "page-actions", "aria-label": "Filter claims") do
      ReviewedClaim::STATUSES.each do |status|
        concat link_to "#{figure_claim_status(status)} (#{@counts[status]})", admin_figure_claims_path(status: status, kind: @kind), class: "tool-link", aria: { current: (status == @status ? "page" : nil) }
      end
      [ [ "All kinds", nil ], [ "Business", "business" ], [ "Practice", "practice" ], [ "Statements", "statement" ] ].each do |label, kind|
        concat link_to label, admin_figure_claims_path(status: @status, kind: kind), class: "tool-link", aria: { current: (kind == @kind ? "page" : nil) }
      end
    end
    if @claims.empty?
      html.section(class: "round-panel") do
        html.p { "No matching claims." }
      end
    end
    html.ul(class: "wallet-history") do
      @claims.each do |claim|
        html.li(id: (dom_id(claim, :admin_row_for)).to_s) do
          concat link_to figure_claim_summary(claim), admin_figure_claim_path(claim_kind(claim), claim)
          html.p(class: "round-caption") do
            concat claim.entity_code
            html.plain " · revision "
            concat claim.moderation_revision
            html.plain " · "
            concat pluralize claim.attestations.size, "attestation"
            html.plain " · updated "
            concat l claim.updated_at, format: :long
          end
        end
      end
    end
    if @claims.size == Admin::FigureClaimsController::LIST_LIMIT
      html.p(class: "round-caption") do
        html.plain "Showing the "
        concat @claims.size
        html.plain " most recently updated."
      end
    end
  end
end
