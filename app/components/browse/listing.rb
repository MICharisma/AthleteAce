class Browse::Listing < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :browse_header
  register_output_helper :browse_empty
  register_output_helper :association_links
  register_output_helper :link_to_name
  register_output_helper :quiz_link
  register_output_helper :display_name_with_lazy_logo
  register_output_helper :logo_bank_for
  register_output_helper :rating_slider_container
  register_output_helper :league_sort_links
  register_output_helper :division_sort_links

  def initialize(title)
    @title = title
  end

  def view_template
    view_context.content_for :title, @title
    browse_header @title
    yield
  end

  def records(id, records)
    div(id: id) do
      records.each do |record|
        div(id: dom_id(record), class: "index-record") { yield record }
      end
    end
    browse_empty records, @title
  end

  def guess_the_division
    div(class: "mb-4 text-center") do
      link_to "Play: Guess the Division", new_game_round_path(game_type: "guess_the_division"), class: "game-button"
    end
  end

  def flag(record)
    display_name_with_lazy_logo record, logo_attribute: :flag_url
  end

  def team_quiz(record)
    quiz_link record, title: "Test your knowledge of teams in #{record.name}" if record.teams.any?
  end
end
