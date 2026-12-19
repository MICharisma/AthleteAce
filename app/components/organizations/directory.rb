# frozen_string_literal: true

class Organizations::Directory < ApplicationComponent
  register_output_helper :browse_header
  register_output_helper :browse_empty
  register_value_helper :team_display_name
  register_value_helper :truncate

  TEAM_PREVIEW_LIMIT = 8

  def view_template
    div(class: "w-full space-y-6") { yield }
  end

  def heading(title, records, noun)
    view_context.content_for :title, title
    browse_header title do
      span(class: "text-sm text-ink-3") { pluralize(records.size, noun) }
    end
    browse_empty records, title
  end

  def organization_cards(organizations)
    div(class: "grid grid-cols-1 gap-4 lg:grid-cols-2") do
      organizations.each { |organization| organization_card organization }
    end
  end

  def affiliation_cards(affiliations)
    div(class: "space-y-3") { affiliations.each { |record| affiliation_card record } }
  end

  private

  def organization_card(organization)
    link_to organization_path(organization), class: "rounded-card border border-line bg-surface p-6 transition hover:border-line-2" do
      identity organization
      if organization.description.present?
        p(class: "mt-4 text-sm leading-6 text-ink-2") { truncate(organization.description, length: 180) }
      end
      team_preview organization.sorted_current_teams
    end
  end

  def identity(organization)
    div(class: "flex items-start justify-between gap-4") do
      div do
        h2(class: "profile-section-title") { organization.name }
        if organization.abbreviation.present?
          p(class: "mt-1 text-sm font-semibold uppercase tracking-[0.14em] text-ink-3") { organization.abbreviation }
        end
      end
      div(class: "text-sm text-ink-3") { pluralize(organization.current_teams.size, "current team") }
    end
  end

  def team_preview(teams)
    div(class: "mt-5 border-t border-line pt-4") do
      p(class: "mb-3 text-xs font-semibold uppercase tracking-[0.18em] text-ink-3") { "Current Teams" }
      if teams.any?
        div(class: "flex flex-wrap gap-3") do
          teams.first(TEAM_PREVIEW_LIMIT).each do |team|
            span(class: "inline-flex rounded-full bg-surface-2 px-3 py-1 text-sm font-medium text-ink") do
              team_display_name team, context: teams.size > 1 ? :always : :auto, style: :short
            end
          end
          overflow = teams.size - TEAM_PREVIEW_LIMIT
          if overflow.positive?
            span(class: "inline-flex rounded-full bg-surface-2 px-3 py-1 text-sm font-medium text-ink-3") { "+#{overflow} more" }
          end
        end
      else
        p(class: "text-sm text-ink-3") { "No current teams linked." }
      end
    end
  end

  def affiliation_card(affiliation)
    link_to organization_affiliation_path(affiliation), class: "block rounded-card border border-line bg-surface px-5 py-4 transition hover:border-line-2" do
      div(class: "flex flex-col gap-3 md:flex-row md:items-center md:justify-between") do
        div do
          p(class: "text-lg font-semibold text-ink") { affiliation.team.name }
          p(class: "text-sm text-ink-2") { [ affiliation.organization.name, affiliation.team.league&.name ].compact.join(" • ") }
        end
        div(class: "text-sm text-ink-3 md:text-right") do
          div { affiliation.start_date&.strftime("%Y-%m-%d") || "Unknown start" }
          div { affiliation.end_date&.strftime("%Y-%m-%d") || "Present" }
        end
      end
    end
  end
end
