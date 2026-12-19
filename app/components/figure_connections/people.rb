# frozen_string_literal: true

class FigureConnections::People < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  def initialize(people, claims_by_person, pagy, empty:)
    @people = people
    @claims_by_person = claims_by_person
    @pagy = pagy
    @empty = empty
  end

  def view_template
    if @people.empty?
      section(class: "round-panel") { p { @empty } }
    else
      p(class: "round-caption") { pluralize @pagy.count, "person" }
      @people.each { |person| connections person }
      pagination @pagy
    end
  end

  private

  def connections(person)
    section(class: "round-panel connection-person", id: dom_id(person, :connections_for)) do
      h2(class: "profile-section-title") { link_to person.display_name, figure_path(person) }
      div(class: "connection-cards") do
        @claims_by_person.fetch(person.id, []).each { |claim| render FigureConnections::Card.new(claim) }
      end
    end
  end
end
