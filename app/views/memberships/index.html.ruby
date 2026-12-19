output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Memberships"
  concat browse_header "Memberships"
  html.div(id: "memberships") do
    @memberships.each do |membership|
      concat(index_record membership do
        html.div do
          html.span(class: "record-tag") { membership.active? ? "Active" : "Inactive" }
          concat link_to "View", membership, class: "tool-button"
        end
        concat entity_link membership.team
        concat entity_link membership.league
        concat entity_link membership.division
        concat entity_link membership.conference
        html.p(class: "text-sm text-ink-3") do
          concat membership.start_date&.strftime("%Y-%m-%d") || "Unknown start"
          html.plain " to "
          concat membership.end_date&.strftime("%Y-%m-%d") || "Present"
        end
      end)
    end
  end
  concat browse_empty @memberships, "Memberships"
end
