output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Review reports"
  concat(browse_header "Review reports", eyebrow: "Moderate" do
    concat link_to "Reports inbox", reports_path, class: "tool-button"
  end)
  concat render "shout_outs/card", post: @post
  html.section(class: "round-panel") do
    html.h2(class: "profile-section-title") { "Open report reasons" }
    html.p { @reason_counts.map { |reason, count| "#{reason}: #{count}" }.join(" · ").presence || "No open reports." }
    concat link_to "Author profile", ace_profile_path(@post.created_by), class: "tool-link"
    concat link_to "Moderation history", moderation_item_path(type: "ShoutOut", id: @post.id), class: "tool-link"
    if @escalation
      html.p { "An admin must resolve this case through Escalations." }
      concat link_to "View escalation", escalation_path(@escalation), class: "tool-button"
    elsif @own_report
      html.p { "Another reviewer must decide your report." }
    elsif @last_report_id && @post.approved? && @post.funding_status == "spent"
      concat(form_with url: report_path(@post), method: :patch, class: "payment-form" do |form|
        concat form.hidden_field :revision, value: @post.moderation_revision
        concat form.hidden_field :last_report_id, value: @last_report_id
        html.div do
          concat form.label :reason, "Decision reason"
          concat form.text_area :reason, required: true, maxlength: 2000, class: "account-input"
        end
        html.p do
          html.plain "Hiding removes this post from every wall and Feed and returns the full "
          concat number_to_currency @post.bid_cents / 100.to_d
          html.plain " bid to the author's credit wallet."
        end
        html.div(class: "page-actions") do
          concat form.button "Keep live", name: :decision, value: "keep", class: "tool-button"
          concat form.button "Hide and refund credit", name: :decision, value: "hide", class: "game-button"
        end
      end)
    end
  end
  html.section(class: "round-panel") do
    html.h2(class: "profile-section-title") { "What reporters said" }
    html.ul(class: "wallet-history") do
      @reports.each do |report|
        html.li do
          html.strong { report.reason }
          html.plain " · "
          concat report.reporter ? ace_identity(report.reporter) : "Former ace"
          html.p(class: "draft-message") { report.note }
          html.p(class: "round-caption") do
            html.plain "Reported "
            concat time_ago_in_words(report.created_at)
            html.plain " ago"
          end
          if report.resolved_at
            html.p do
              concat report.resolution.humanize
              html.plain " · "
              concat report.resolved_by ? ace_identity(report.resolved_by) : "Former reviewer"
              html.plain " · "
              concat l report.resolved_at, format: :short
            end
            html.p(class: "draft-message") { report.decision_reason }
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
