# frozen_string_literal: true

class Moderation::DecisionFilters < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  register_output_helper :check_box_tag

  def initialize(log, url)
    @log = log
    @url = url
  end

  def view_template
    form_with url: @url, method: :get, class: "decision-log-filters" do |form|
      @form = form
      date_field :from, "From (UTC)", @log.from
      date_field :through, "Through (UTC)", @log.through
      yield self
      div(class: "page-actions") do
        form.submit "Apply filters", class: "tool-button"
        link_to "Clear filters", @url, class: "tool-link"
      end
    end
  end

  def content_type
    types = Moderation::Policy::QUEUE_TYPES.keys.map { |type| [ yield(type), type ] }
    choices :item_type, "Content type", types, "All types", @log.type
  end

  def decisions(actors)
    actions = Moderation::DecisionLog::ACTIONS.map { |action| [ action.titleize, action ] }
    reviewers = actors.map { |actor| [ actor.handle || "Ace ##{actor.id}", actor.id.to_s ] }
    reviewers.unshift [ "System or deleted account", "unattributed" ]
    choices :decision_action, "Action", actions, "All actions", @log.action
    choices :actor_id, "Recorded actor", reviewers, "All actors", @log.actor_id
    div do
      label do
        check_box_tag :reviews_only, "1", @log.reviews_only?
        plain " Review transitions only"
      end
    end
  end

  private

  def date_field(key, label, date)
    div do
      @form.label key, label
      @form.date_field key, value: date.iso8601, required: true, max: @log.as_of.to_date.iso8601, class: "account-input"
    end
  end

  def choices(key, label, options, blank, selected)
    div do
      @form.label key, label
      @form.select key, options, { include_blank: blank, selected: selected }, class: "account-input"
    end
  end
end
