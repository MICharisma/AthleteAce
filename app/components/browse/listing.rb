class Browse::Listing < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :browse_header
  register_output_helper :browse_empty
  register_output_helper :link_to_name
  register_output_helper :quiz_link
  register_output_helper :display_name_with_lazy_logo
  register_output_helper :logo_bank_for
  register_output_helper :entity_avatar
  register_output_helper :league_sort_links
  register_output_helper :division_sort_links

  def initialize(title)
    @title = title
  end

  def view_template
    view_context.content_for :title, @title
    browse_header @title
    render ResultsFrame.new do
      yield self
    end
  end

  def records(id, records)
    @counts = Browse::AssociationCounts.new records
    div(id: id) do
      records.each do |record|
        div(id: dom_id(record), class: "index-record") { yield record }
      end
    end
    browse_empty records, @title
  end

  def association_links(record)
    model = record.model_name.singular
    div(class: "association-links #{model}") do
      FilterableAssociations.from(model.to_sym).each do |association|
        count = @counts.count(record, association)
        next if count.zero?

        entity = association.to_s.singularize
        div(class: "association-to-collection #{association}", data: { entity: entity }) do
          link_to pluralize(count, entity), [record, association]
        end
      end
    end
  end

  def count_link(record, association)
    link_to pluralize(@counts.count(record, association), association.to_s.singularize), [record, association]
  end

  def guess_the_division
    div(class: "mb-4 text-center") do
      link_to "Play: Guess the Division", new_game_round_path(game_type: "guess_the_division"), class: "game-button"
    end
  end

  def flag(record)
    display_name_with_lazy_logo record, logo_attribute: :flag_url
  end

  def team_logos(teams)
    return if teams.empty?

    ul(class: "team-logos") do
      teams.sort_by(&:name).each do |team|
        li { link_to(team, title: team.name, aria: { label: team.name }) { entity_avatar team, size: :tiny, lazy: true } }
      end
    end
  end

  def team_quiz(record)
    quiz_link record, title: "Test your knowledge of teams in #{record.name}" if @counts.count(record, :teams).positive?
  end
end
