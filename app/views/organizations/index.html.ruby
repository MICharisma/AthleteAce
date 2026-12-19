output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Organizations"
  html.div(class: "w-full space-y-6") do
    concat(browse_header "Organizations" do
      html.span(class: "text-sm text-ink-3") { pluralize(@organizations.size, "organization") }
    end)
    concat browse_empty @organizations, "Organizations"
    html.div(class: "grid grid-cols-1 gap-4 lg:grid-cols-2") do
      @organizations.each do |organization|
        concat(link_to organization_path(organization), class: "rounded-card border border-line bg-surface p-6 transition hover:border-line-2" do
          html.div(class: "flex items-start justify-between gap-4") do
            html.div do
              html.h2(class: "profile-section-title") { organization.name }
              if organization.abbreviation.present?
                html.p(class: "mt-1 text-sm font-semibold uppercase tracking-[0.14em] text-ink-3") { organization.abbreviation }
              end
            end
            html.div(class: "text-sm text-ink-3") { pluralize(organization.current_teams.size, "current team") }
          end
          if organization.description.present?
            html.p(class: "mt-4 text-sm leading-6 text-ink-2") { truncate(organization.description, length: 180) }
          end
          html.div(class: "mt-5 border-t border-line pt-4") do
            html.p(class: "mb-3 text-xs font-semibold uppercase tracking-[0.18em] text-ink-3") { "Current Teams" }
            sorted_teams = organization.current_teams.sort_by { |team| [ team.sport&.name.to_s, team.league&.name.to_s, team.name ] }
            if sorted_teams.any?
              visible_teams = sorted_teams.first(8)
              overflow_count = sorted_teams.size - visible_teams.size
              html.div(class: "flex flex-wrap gap-3") do
                visible_teams.each do |team|
                  html.span(class: "inline-flex rounded-full bg-surface-2 px-3 py-1 text-sm font-medium text-ink") { team_display_name(team, context: sorted_teams.size > 1 ? :always : :auto, style: :short) }
                end
                if overflow_count.positive?
                  html.span(class: "inline-flex rounded-full bg-surface-2 px-3 py-1 text-sm font-medium text-ink-3") { "+#{overflow_count} more" }
                end
              end
            else
              html.p(class: "text-sm text-ink-3") { "No current teams linked." }
            end
          end
        end)
      end
    end
  end
end
