# frozen_string_literal: true

class Players::Breadcrumbs < ApplicationComponent
  register_value_helper :player_display_name
  register_value_helper :polymorphic_path
  register_output_helper :entity_mark

  def initialize(player, path:, filters:)
    @player, @path, @filters = player, path, filters
  end

  def view_template
    nav(class: "player-breadcrumbs", aria: { label: "Breadcrumb" }) do
      ol do
        crumbs.each_with_index do |crumb, index|
          li do
            icon "arrow-right", size: 14 if index.positive?
            crumb[:current] ? current_player : record_link(crumb)
          end
        end
      end
    end
  end

  private

  def crumbs
    if @filters.present?
      @path.map { |crumb| crumb.merge(record: @filters[crumb[:type].to_s.underscore.to_sym]) }
    else
      team = @player.team
      [@player.sport, @player.league, team&.conference, team&.division, team].compact.map do |record|
        { label: record.name, path: polymorphic_path(record), type: record.model_name.singular, record: record }
      end
    end
  end

  def current_player
    span(aria: { current: "page" }) { player_display_name(@player) }
  end

  def record_link(crumb)
    record = crumb[:record]
    logo = record.primary_logo&.image if record.is_a?(HasLogos)
    kind = crumb[:type].to_s.underscore.singularize
    link_to crumb[:path], class: ["entity-chip", ("breadcrumb-with-logo" if logo)],
      aria: { label: crumb[:label] }, data: { entity: kind, controller: ("entity-image" if logo) } do
      entity_mark kind, (view_context.url_for(logo) if logo), logo_class: "breadcrumb-logo"
      span(class: "breadcrumb-label") { crumb[:label] }
    end
  end
end
