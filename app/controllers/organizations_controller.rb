class OrganizationsController < ApplicationController
  def index
    @organizations = Organization.includes(current_teams: { league: :sport }).order(:name)
  end

  def show
    @organization = Organization.includes(current_teams: { league: :sport }).find(params.expect(:id))
    @current_teams = @organization.sorted_current_teams
    @affiliations = @organization.organization_affiliations.includes(team: { league: :sport }).newest_first.load
    @staff_tenures = @organization.staff_tenures.includes(:figure, :organization, :team).newest_first
  end
end
