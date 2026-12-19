# frozen_string_literal: true

class Organizations::Profile < ApplicationComponent
  register_output_helper :browse_header
  register_output_helper :display_name_with_lazy_logo
  register_output_helper :external_link_to
  register_value_helper :team_context_label

  def initialize(organization)
    @organization = organization
  end

  def view_template
    div(class: "w-full space-y-8") { yield }
  end

  def overview
    browse_header @organization.name
    section(class: "related-section") do
      if @organization.abbreviation.present?
        p(class: "mt-3 text-lg font-medium text-ink-2") { @organization.abbreviation }
      end
      if @organization.description.present?
        p(class: "mt-4 max-w-3xl text-base leading-7 text-ink-2") { @organization.description }
      end
      if @organization.url.present?
        div(class: "mt-4") { external_link_to @organization.url, class: "text-sm font-semibold text-accent-text hover:underline" }
      end
    end
  end

  def teams_and_affiliations(&)
    div(class: "grid grid-cols-1 gap-8 xl:grid-cols-2", &)
  end

  def current_teams(teams)
    panel "Current Teams", teams.size, "team" do
      if teams.any?
        div(class: "grid grid-cols-1 gap-3 sm:grid-cols-2") { teams.each { |team| team_link team } }
      else
        p(class: "text-sm text-ink-3") { "No current teams linked to this organization." }
      end
    end
  end

  def affiliation_history(affiliations)
    panel "Affiliation History", affiliations.size, "affiliation" do
      if affiliations.any?
        div(class: "space-y-3") { affiliations.each { |record| affiliation_link record } }
      else
        p(class: "text-sm text-ink-3") { "No affiliations recorded for this organization." }
      end
    end
  end

  private

  def panel(title, count, noun)
    section(class: "rounded-card border border-line bg-surface p-6") do
      div(class: "mb-5 flex items-end justify-between gap-4 border-b border-line pb-4") do
        h2(class: "profile-section-title") { title }
        p(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { pluralize(count, noun) }
      end
      yield
    end
  end

  def team_link(team)
    link_to team_path(team), class: "rounded-card border border-line bg-surface-2 px-4 py-4 transition hover:border-line-2 hover:bg-surface" do
      display_name_with_lazy_logo(team, link: false)
      if (context_label = team_context_label(team, style: :full)).present?
        p(class: "mt-2 text-xs text-ink-3") { context_label }
      end
    end
  end

  def affiliation_link(affiliation)
    link_to organization_affiliation_path(affiliation), class: "block rounded-card border border-line bg-surface-2 px-4 py-4 transition hover:border-line-2 hover:bg-surface" do
      div(class: "flex items-start justify-between gap-4") do
        div do
          p(class: "text-base font-semibold text-ink") { affiliation.team.name }
          p(class: "mt-1 text-sm text-ink-3") { team_context_label(affiliation.team, style: :full) }
        end
        div(class: "text-right text-sm text-ink-2") do
          p { affiliation.start_date&.strftime("%Y-%m-%d") || "Unknown start" }
          p { affiliation.end_date&.strftime("%Y-%m-%d") || "Present" }
        end
      end
    end
  end
end
