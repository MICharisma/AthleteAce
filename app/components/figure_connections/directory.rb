class FigureConnections::Directory < ApplicationComponent
  register_output_helper :browse_header

  def initialize(people_counts)
    @people_counts = people_counts
  end

  def heading(title, count, noun, suffix: "")
    browse_header title do
      span(class: "round-caption") { "#{pluralize(count, noun)}#{suffix}" }
    end
  end

  def introduction(description)
    p(class: "round-caption") { description }
  end

  def entries(records, empty:, pagy: nil)
    if records.empty?
      section(class: "round-panel") { p { empty } }
    else
      ul(class: "wallet-history") do
        records.each { |record| li { yield record } }
      end
      pagination pagy if pagy
    end
  end

  def entry(record, path, detail: nil)
    link_to record.name, path
    whitespace
    span(class: "round-caption") do
      plain "· #{pluralize(@people_counts.fetch(record.id), "person")}"
      plain " · #{detail}" if detail
    end
  end
end
