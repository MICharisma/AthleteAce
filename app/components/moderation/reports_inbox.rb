# frozen_string_literal: true

class Moderation::ReportsInbox < Moderation::Reports
  def initialize(status)
    @status = status
  end

  def introduction
    heading "Reports inbox", "Review queue", moderation_path
    p(class: "round-intro") { "Live content aces flagged · most-reported first. Your own posts are excluded." }
  end

  def tabs(open_count, resolved_count)
    nav(class: "history-tabs", aria: { label: "Report status" }) do
      link_to "Open #{open_count}", reports_path, aria: { current: ("page" if @status == "open") }
      link_to "Resolved · #{resolved_count} this week", reports_path(status: "resolved"), aria: { current: ("page" if @status == "resolved") }
    end
  end

  def posts(posts, pagy)
    div(class: "moderation-list") do
      posts.each { |post| reported_post post }
      if posts.empty?
        section(class: "round-panel") do
          h2 { "No #{@status} reports." }
          p { "Reports from signed-in aces appear here." }
        end
      end
    end
    pagination pagy
  end

  private

  def reported_post(post)
    article(class: "moderation-row") do
      div do
        h2 { link_to post.target_name, report_path(post) }
        render partial("aces/attribution", ace: post.created_by)
        p(class: "draft-message") { post.message }
        p { "#{pluralize post.report_count, "report"} · first reported #{time_ago_in_words(post.first_reported_at)} ago" }
      end
      link_to "Review reports", report_path(post), class: "tool-button"
    end
  end
end
