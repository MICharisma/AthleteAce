# frozen_string_literal: true

class Moderation::ReportReview < Moderation::Reports
  include Phlex::Rails::Helpers::FormWith

  register_output_helper :ace_identity
  register_value_helper :l

  def initialize(post)
    @post = post
  end

  def reported_post
    heading "Review reports", "Reports inbox", reports_path
    render partial("shout_outs/card", post: @post)
  end

  def open_reasons(counts, escalation:, own_report:, last_report_id:)
    render RoundPanel.new("Open report reasons") do
      p { counts.map { |reason, count| "#{reason}: #{count}" }.join(" · ").presence || "No open reports." }
      link_to "Author profile", ace_profile_path(@post.created_by), class: "tool-link"
      link_to "Moderation history", moderation_item_path(type: "ShoutOut", id: @post.id), class: "tool-link"
      if escalation
        p { "An admin must resolve this case through Escalations." }
        link_to "View escalation", escalation_path(escalation), class: "tool-button"
      elsif own_report
        p { "Another reviewer must decide your report." }
      elsif last_report_id && @post.approved? && @post.funding_status == "spent"
        decision_form last_report_id
      end
    end
  end

  def history(reports, pagy)
    render RoundPanel.new("What reporters said") do
      render AccountHistory.new(reports, pagy: pagy) do |report|
        strong { report.reason }
        plain " · "
        report.reporter ? ace_identity(report.reporter) : plain("Former ace")
        p(class: "draft-message") { report.note }
        p(class: "round-caption") { "Reported #{time_ago_in_words(report.created_at)} ago" }
        resolution report if report.resolved_at
      end
    end
  end

  private

  def decision_form(last_report_id)
    form_with url: report_path(@post), method: :patch, class: "payment-form" do |form|
      form.hidden_field :revision, value: @post.moderation_revision
      form.hidden_field :last_report_id, value: last_report_id
      div do
        form.label :reason, "Decision reason"
        form.text_area :reason, required: true, maxlength: 2000, class: "account-input"
      end
      p { "Hiding removes this post from every wall and Feed and returns the full #{usd @post.bid_cents} bid to the author's credit wallet." }
      div(class: "page-actions") do
        form.button "Keep live", name: :decision, value: "keep", class: "tool-button"
        form.button "Hide and refund credit", name: :decision, value: "hide", class: "game-button"
      end
    end
  end

  def resolution(report)
    p do
      plain "#{report.resolution.humanize} · "
      report.resolved_by ? ace_identity(report.resolved_by) : plain("Former reviewer")
      plain " · #{l report.resolved_at, format: :short}"
    end
    p(class: "draft-message") { report.decision_reason }
  end
end
