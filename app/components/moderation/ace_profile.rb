# frozen_string_literal: true

class Moderation::AceProfile < Moderation::ReviewPage
  register_value_helper :moderation_item_name

  TABS = { submissions: "Submissions", reports: "Reports", actions: "Warnings and mutes", notes: "Moderator notes" }.freeze

  def initialize(ace, own_profile:)
    @ace = ace
    @own_profile = own_profile
  end

  def view_template
    section(class: "moderation-page") { yield }
  end

  def heading
    render PageHeading.new(@ace.public_name, eyebrow: "Ace") do
      ace_identity @ace
      p(class: "round-caption") do
        plain "Joined #{l @ace.created_at.to_date, format: :long}"
        plain " · Last sign-in #{l @ace.current_sign_in_at, format: :long} UTC" if @ace.current_sign_in_at
      end
    end
  end

  def posting_summary(active_mute, warnings:, mutes:, submissions:, reports:, open_reports:)
    section(class: "round-panel", aria: { label: "Posting moderation summary" }) do
      p { active_mute ? "Muted until #{active_mute.ends_at.utc.strftime('%b %-d, %Y at %H:%M UTC')}" : "Posting active" }
      p { "#{pluralize warnings, 'warning'} · #{pluralize mutes, 'mute'}" }
      p do
        plain "#{pluralize submissions.values.sum, 'submission'} · "
        plain "#{submissions.fetch("approved", 0)} approved · #{submissions.fetch("rejected", 0)} rejected · "
        plain "#{submissions.fetch("pending", 0)} in review · #{submissions.fetch("hidden", 0)} hidden"
      end
      p { "#{reports} reports received · #{open_reports} open" } unless @own_profile
    end
  end

  def unavailable_actions
    p(class: "round-caption") { "Self-actions and actions against admins are unavailable. An admin must handle another moderator's account." }
  end

  def tabs(current)
    nav(class: "history-tabs ace-moderation-tabs", aria: { label: "Ace moderation sections" }) do
      TABS.each do |tab, label|
        link_to label, ace_profile_path(@ace, tab: tab), aria: { current: current == tab.to_s ? "page" : nil }
      end
    end
  end

  def submissions(records)
    h2(class: "profile-section-title") { "Recent submissions" }
    p(class: "round-caption") { "The 10 most recent funded submissions and proposals." }
    render Moderation::HistoryList.new(records, empty: "No submissions yet.") do |record|
      p(class: "eyebrow") { "#{record.model_name.human} · #{record.moderation_status}" }
      link_to moderation_item_name(record), moderation_item_path(type: record.class.name, id: record.id), class: "tool-link"
    end
  end

  def reports(records, pagy)
    return p { "Another reviewer handles reports on your posts." } if @own_profile

    render Moderation::HistoryList.new(records, empty: "No reports received.", pagy: pagy) do |report|
      p do
        link_to report.shout_out.target_name, report_path(report.shout_out), class: "tool-link"
        plain " · #{report.reason} · #{report.resolution || 'Open'}"
      end
      p { report.note }
      p(class: "round-caption") { byline report.reporter, "Deleted account", report.created_at }
    end
  end

  def notes(records, pagy)
    return p { "Internal moderator notes are unavailable on your own account." } if @own_profile

    render Moderation::HistoryList.new(records, empty: "No moderator notes.", pagy: pagy) do |note|
      p { note.body }
      p(class: "round-caption") { byline note.moderator, "Deleted reviewer", note.created_at }
    end
  end
end
