# frozen_string_literal: true

class Organizations::Affiliation < ApplicationComponent
  register_output_helper :browse_header

  def initialize(affiliation)
    @affiliation = affiliation
    @organization = affiliation.organization
    @team = affiliation.team
  end

  def view_template
    div(class: "w-full space-y-8") { yield }
  end

  def overview
    title = "#{@team.name} Organization Affiliation"
    view_context.content_for :title, title
    browse_header title
    section(class: "related-section") do
      p(class: "mt-3 text-lg text-ink-2") do
        plain "Part of "
        link_to @organization.name, organization_path(@organization), class: "font-semibold text-accent-text hover:underline"
      end
    end
  end

  def columns(&)
    div(class: "grid grid-cols-1 gap-6 lg:grid-cols-2", &)
  end

  def affiliation_details
    panel "Affiliation Details" do
      related "Organization", @organization
      related "Team", @team
      field("Start Date") { @affiliation.start_date&.strftime("%B %d, %Y") || "Unknown" }
      field("End Date") { @affiliation.end_date&.strftime("%B %d, %Y") || "Present" }
    end
  end

  def team_context
    panel "Context" do
      related "League", @team.league
      related "Sport", @affiliation.sport
      if @affiliation.details.present?
        field "Details", classes: "mt-2 text-sm text-ink-2" do
          pre(class: "browse-json") { JSON.pretty_generate(@affiliation.details) }
        end
      end
    end
  end

  private

  def panel(title, &)
    section(class: "rounded-card border border-line bg-surface p-6") do
      h2(class: "profile-section-title") { title }
      dl(class: "mt-5 space-y-4", &)
    end
  end

  def related(label, record)
    field(label) { link_to record.name, record } if record
  end

  def field(label, classes: "mt-2 text-lg font-semibold text-ink", &)
    div(class: "rounded-card bg-surface-2 p-4") do
      dt(class: "text-sm font-semibold uppercase tracking-[0.16em] text-ink-3") { label }
      dd(class: classes, &)
    end
  end
end
