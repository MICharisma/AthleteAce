# frozen_string_literal: true

class Browse::StudyHeader < ApplicationComponent
  register_value_helper :current_ace

  def initialize(record, practice:)
    @record = record
    @practice = practice
  end

  def view_template
    view_context.content_for :title, @record.name
    render PageHeading.new(@record.name, eyebrow: "Browse") do |heading|
      heading.actions "page-actions" do
        link_to t("study_list.practice"), @practice, class: "game-button"
        render Engagements::ActionBar.new(record: @record, actor: current_ace)
        yield if block_given?
      end
    end
  end
end
