# frozen_string_literal: true

class Accounts::Following < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :record_identity

  def initialize(follows, pagy)
    @follows = follows
    @pagy = pagy
  end

  def view_template
    render RoundPanel.new("Following", id: "profile-following-title") do
      p(class: "round-caption") { "Followed players and teams help choose your Quick rounds." }
      if @follows.load.any?
        ul(class: "following-list") { @follows.each { |follow| followed_record follow } }
        pagination @pagy
      else
        p { "Follow a team or player from their page to find them here." }
        link_to "Browse teams and players", browse_path, class: "tool-link"
      end
    end
  end

  private

  def followed_record(follow)
    li(id: dom_id(follow)) do
      record_identity follow.followable
      render partial("follows/button", record: follow.followable, following: follow, following_page: page_after_removal)
    end
  end

  def page_after_removal
    @pagy.in == 1 && @pagy.previous ? @pagy.previous : @pagy.page
  end
end
