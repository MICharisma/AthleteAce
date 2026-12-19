# frozen_string_literal: true

class Admin::ContentPage < Admin::DirectoryPage
  register_value_helper :number_with_delimiter

  def view_template
    div(class: "content-catalog people-page") { yield }
  end

  def overview
    header(class: "browse-header") do
      div do
        p(class: "eyebrow") { "Admin" }
        h1(class: "page-title") { "Content catalog" }
        p(class: "round-caption") { "Manage quests, achievements, and rating spectrums." }
      end
      div(class: "page-actions") do
        link_to "Review queue", moderation_path, class: "tool-button"
        link_to "Decision log", moderation_log_path, class: "tool-button"
        link_to "Moderation oversight", admin_moderation_oversight_path, class: "tool-button"
      end
    end
  end

  def totals(counts)
    section(class: "content-catalog-totals", "aria-label": "All content totals") do
      counts.each do |type, count|
        div(class: "round-panel") do
          p(class: "eyebrow") { type.pluralize }
          strong { number_with_delimiter count }
          p(class: "round-caption") { "All statuses" }
        end
      end
    end
  end

  def new_records
    div(class: "page-actions") do
      link_to "New quest", new_quest_path(side: "admin"), class: "tool-button"
      link_to "New achievement", new_achievement_path(side: "admin"), class: "tool-button"
      link_to "New Spectrum", new_spectrum_path(side: "admin"), class: "tool-button"
    end
  end

  def content(records, pagy, escalations)
    p(class: "round-caption content-catalog-result-count") do
      "#{pluralize pagy.count, 'matching record'} · #{Admin::ContentDirectory::SORTS.fetch(@directory.sort)}"
    end
    if records.empty?
      render RoundPanel.new("No matching content") do
        p { "Try another name or change the filters." }
      end
    else
      render Admin::ContentTable.new(records, escalations)
    end
    pagination pagy
  end
end
