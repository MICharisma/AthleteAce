# frozen_string_literal: true

class FigureConnections::Catalog < ApplicationComponent
  register_output_helper :external_link_to
  register_output_helper :filter_links
  register_value_helper :period_options

  def initialize(predicate: nil, period: nil)
    @predicate = predicate
    @period = period
  end

  def business(record)
    heading record, "Business", "All businesses", businesses_path do
      p { [ ("Founded #{record.founded_year}" if record.founded_year), record.description ].compact.join(" · ") }
      external_link_to record.url, class: "tool-link", rel: "noopener noreferrer nofollow" if record.url.present?
      render partial("figure_connections/catalog_notice")
    end
  end

  def practice(record)
    heading record, "Practice", "All practices", practices_path do
      p { record.description } if record.description
      p(class: "round-caption") { "People whose own sourced associations name #{record.name.downcase}, with the protocol they connect it to." }
    end
  end

  def protocol(record)
    heading record, "Protocol", "All protocols", protocols_path do
      p { [ record.routine, record.description ].compact.join(" · ") } if record.routine || record.description
      p(class: "round-caption") { "Each person below connects this method with practices in their own words. Their interpretations differ and don't carry over to each other." }
    end
  end

  def topic(record)
    heading record, "Topic", "All topics", topics_path do
      p { record.description } if record.description
    end
  end

  def business_filters
    filters "Relationship", FigureConnectionsHelper::BUSINESS_PREDICATES
  end

  def practice_filters
    filters "Connection", FigureConnectionsHelper::PRACTICE_PREDICATES
  end

  def people(people, claims_by_person, pagy, empty:)
    message = @predicate || @period ? "No published connections match these filters." : empty
    render FigureConnections::People.new(people, claims_by_person, pagy, empty: message)
  end

  private

  def heading(record, kind, back, path, &)
    view_context.content_for :title, record.name
    link_to back, path, class: "tool-link"
    render(PageHeading.new(record.name, eyebrow: kind), &)
  end

  def filters(label, predicates)
    filter_links :predicate, predicates.map { |value, name| [ name, value ] }, @predicate, label: label, base: { period: @period }
    filter_links :period, period_options, @period, label: "When", base: { predicate: @predicate }
  end
end
