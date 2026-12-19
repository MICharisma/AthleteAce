output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Reports inbox"
  concat(browse_header "Reports inbox", eyebrow: "Moderate" do
    concat link_to "Review queue", moderation_path, class: "tool-button"
  end)
  html.p(class: "round-intro") { "Live content aces flagged · most-reported first. Your own posts are excluded." }
  html.nav(class: "history-tabs", "aria-label": "Report status") do
    concat link_to "Open #{@open_count}", reports_path, aria: { current: @status == "open" ? "page" : nil }
    concat link_to "Resolved · #{@resolved_count} this week", reports_path(status: "resolved"), aria: { current: @status == "resolved" ? "page" : nil }
  end
  html.div(class: "moderation-list") do
    @posts.each do |post|
      html.article(class: "moderation-row") do
        html.div do
          html.h2 { link_to post.target_name, report_path(post) }
          concat render "aces/attribution", ace: post.created_by
          html.p(class: "draft-message") { post.message }
          html.p do
            concat pluralize post.report_count, "report"
            html.plain " · first reported "
            concat time_ago_in_words(post.first_reported_at)
            html.plain " ago"
          end
        end
        concat link_to "Review reports", report_path(post), class: "tool-button"
      end
    end
    if @posts.empty?
      html.section(class: "round-panel") do
        html.h2 do
          html.plain "No "
          concat @status
          html.plain " reports."
        end
        html.p { "Reports from signed-in aces appear here." }
      end
    end
  end
  concat raw(@pagy.series_nav) if @pagy.pages > 1
end
