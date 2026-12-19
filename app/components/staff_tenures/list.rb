# frozen_string_literal: true

class StaffTenures::List < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :external_link_to

  HEADING = "Coaches, staff and broadcasters"

  def initialize(tenures)
    @tenures = tenures
  end

  def view_template
    section(class: "round-panel", aria: { label: HEADING }) do
      h2(class: "profile-section-title") { HEADING }
      if @tenures.any?
        ul(class: "wallet-history") do
          @tenures.each { |tenure| li(id: dom_id(tenure)) { appointment tenure } }
        end
      else
        p(class: "round-caption") { "No coaching, staff or broadcasting appointments recorded." }
      end
    end
  end

  private

  def appointment(tenure)
    p do
      link_to tenure.figure.display_name, figure_path(tenure.figure), class: "tool-link"
      plain " · #{tenure.title} · #{tenure.role.humanize}"
    end
    organization_and_team tenure.organization, tenure.team
    p(class: "round-caption") do
      start = tenure.start_date.presence || "Unknown start"
      finish = tenure.end_date.presence || (tenure.ongoing? ? "Present" : "Unknown end")
      plain "#{start} to #{finish}"
    end
    appointment_source tenure.source
  end

  def organization_and_team(organization, team)
    p do
      link_to organization.name, organization_path(organization), class: "tool-link"
      if team
        plain " · Team context: "
        link_to team.name, team_path(team, tab: "staff"), class: "tool-link"
      else
        plain " · Organization-wide"
      end
    end
  end

  def appointment_source(record)
    return if record["url"].blank? && record["title"].blank?

    p(class: "round-caption") { "Source: #{record["title"].presence || "Appointment record"}" }
    external_link_to record["url"], class: "tool-link" if record["url"].present?
  end
end
