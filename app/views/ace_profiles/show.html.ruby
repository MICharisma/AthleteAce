content_for :title, @ace.public_name

output_buffer << Moderation::AceProfile.new(@ace, own_profile: @own_profile).render_in(self) do |page|
  page.heading
  page.posting_summary @active_mute, warnings: @warning_count, mutes: @mute_count,
    submissions: @submission_counts, reports: @report_count, open_reports: @open_report_count

  if @can_manage
    page.render Moderation::PostingForms.new(ace: @ace, active_mute: @active_mute, submissions: @submissions, reported_posts: @reported_posts)
  else
    page.unavailable_actions
  end
  page.render Moderation::EscalationEntry.new(subject: @ace, escalation: @escalation)

  page.render ResultsFrame.new do
    page.tabs @tab
    case @tab
    when "submissions" then page.submissions @submissions
    when "reports" then page.reports @reports, @pagy
    when "notes" then page.notes @notes, @pagy
    when "actions"
      page.render Moderation::PostingHistory.new(audience: @own_profile ? :self_review : :reviewer) do |history|
        history.warnings @warnings, @warnings_pagy
        history.mutes @mutes, @mutes_pagy
      end
    end
  end
end
