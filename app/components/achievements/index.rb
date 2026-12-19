class Achievements::Index < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :draggable_listable_attrs
  register_output_helper :moderation_notice
  register_output_helper :link_to_name
  register_output_helper :curation_bar_for
  register_output_helper :browse_empty

  def initialize(summary)
    @summary = summary
  end

  def view_template
    div(class: "w-full") { yield self }
  end

  def message(notice)
    p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice } if notice.present?
  end

  def heading(title)
    render PageHeading.new(title, eyebrow: "Browse") do |heading|
      heading.actions("page-actions") { link_to t("achievements.index.new"), new_achievement_path, class: "tool-button" }
    end
  end

  def catalog(achievements, highlights)
    div(id: "achievements", class: "min-w-full divide-y divide-line space-y-5") do
      achievements.each do |achievement|
        record achievement, highlights.fetch(achievement.id, [])
      end
      browse_empty achievements, t("achievements.index.title") if achievements.empty?
    end
  end

  private

  def record(achievement, highlights)
    div(class: "catalog-record achievement-catalog-record", **draggable_listable_attrs(achievement, data: { entity: "achievement" })) do
      div(id: dom_id(achievement), class: "w-full sm:w-auto my-5 space-y-5") do
        moderation_notice achievement
        field(:name) { plain achievement.name }
        field(:description) { plain achievement.description }
        field(:quests) { quests highlights }
        field(:target) { link_to_name achievement.target }
      end
      curation_bar_for achievement, summary: @summary
      actions achievement
    end
  end

  def field(key)
    div do
      strong(class: "block font-medium mb-1") { t("achievements.index.#{key}") }
      yield
    end
  end

  def quests(highlights)
    if highlights.any?
      ul(class: "list-disc ml-5") do
        highlights.each do |highlight|
          li { link_to highlight.quest.name, highlight.quest, class: "text-accent-text hover:underline" }
        end
      end
    else
      span(class: "text-ink-3 italic") { t("achievements.index.no_quests") }
    end
  end

  def actions(achievement)
    div(class: "w-full sm:w-auto flex flex-col sm:flex-row space-x-2 space-y-2 mt-4") do
      link_to t("achievements.index.show"), achievement, class: "w-full sm:w-auto text-center rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-surface-2 inline-block font-medium"
      link_to t("achievements.index.add"), new_highlight_path(achievement_id: achievement.id),
        class: "w-full sm:w-auto text-center rounded-md px-3.5 py-2.5 bg-accent text-on-accent hover:opacity-90 inline-block font-medium"
    end
  end
end
