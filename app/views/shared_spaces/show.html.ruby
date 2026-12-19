output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, t("shared_space.title")
  html.div(class: "shared-space-page") do
    concat(browse_header t("shared_space.title"), eyebrow: t("shared_space.eyebrow") do
      if @manage_places_url.present?
        concat(link_to @manage_places_url, class: "tool-button", target: "_blank", rel: "noopener" do
          html.span { t("shared_space.manage_in_rizz") }
          concat icon "arrow-up-right", size: 16
        end)
      end
      concat link_to t("shared_space.saved_teams"), engagements.engagements_path, class: "tool-button"
      concat link_to t("shared_space.browse_all_teams"), teams_path, class: "tool-link"
    end)
    html.p(class: "shared-space-subtitle") { t("shared_space.subtitle") }
    if @state == :ready
      html.section(class: "play-scoreboard shared-space-summary", aria: { label: t("shared_space.eyebrow") }) do
        html.div do
          html.span(class: "eyebrow") { t("shared_space.stats.homes") }
          html.whitespace
          html.strong { @shared_space.home_eras.size }
          html.whitespace
          html.span { t("shared_space.stats.eras") }
        end
        html.div do
          html.span(class: "eyebrow") { t("shared_space.stats.trips") }
          html.whitespace
          html.strong { @shared_space.trip_eras.size }
          html.whitespace
          html.span { t("shared_space.trips_heading") }
        end
        html.div do
          html.span(class: "eyebrow") { t("shared_space.stats.local_teams") }
          html.whitespace
          html.strong { @shared_space.direct_team_count }
          html.whitespace
          html.span { t("shared_space.direct_teams_count", count: @shared_space.direct_team_count) }
        end
      end
      concat shared_space_jump_nav @shared_space
      if @shared_space.home_eras.any?
        html.section(class: "shared-space-section", aria: { labelledby: "shared-space-homes-heading" }) do
          html.div(class: "shared-space-section-head") do
            concat icon "home", size: 20
            html.h2(id: "shared-space-homes-heading", class: "profile-section-title") { t("shared_space.homes_heading") }
          end
          html.div(class: "shared-space-timeline") { safe_join(@shared_space.home_eras.map { |era| shared_space_era_card(era, summary: @engagement_summary) }) }
        end
      end
      if @shared_space.trip_eras.any?
        html.section(class: "shared-space-section", aria: { labelledby: "shared-space-trips-heading" }) do
          html.div(class: "shared-space-section-head") do
            concat icon "compass", size: 20
            html.h2(id: "shared-space-trips-heading", class: "profile-section-title") { t("shared_space.trips_heading") }
          end
          html.div(class: "shared-space-timeline") { safe_join(@shared_space.trip_eras.map { |era| shared_space_era_card(era, summary: @engagement_summary) }) }
        end
      end
    else
      concat shared_space_empty_state @state, manage_url: @manage_places_url
    end
  end
end
