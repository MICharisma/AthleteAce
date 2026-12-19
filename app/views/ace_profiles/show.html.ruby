output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @ace.public_name
  html.section(class: "moderation-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Ace" }
        html.h1(class: "page-title") { @ace.public_name }
        concat ace_identity @ace
        html.p(class: "round-caption") do
          html.plain "Joined "
          concat l @ace.created_at.to_date, format: :long
          if @ace.current_sign_in_at
            html.plain " · Last sign-in "
            concat l @ace.current_sign_in_at, format: :long
            html.plain " UTC"
          end
        end
      end
    end
    html.section(class: "round-panel", "aria-label": "Posting moderation summary") do
      html.p { @active_mute ? "Muted until #{@active_mute.ends_at.utc.strftime('%b %-d, %Y at %H:%M UTC')}" : "Posting active" }
      html.p do
        concat pluralize @warning_count, "warning"
        html.plain " · "
        concat pluralize @mute_count, "mute"
      end
      html.p do
        concat pluralize @submission_counts.values.sum, "submission"
        html.plain " · "
        concat @submission_counts.fetch("approved", 0)
        html.plain " approved · "
        concat @submission_counts.fetch("rejected", 0)
        html.plain " rejected · "
        concat @submission_counts.fetch("pending", 0)
        html.plain " in review · "
        concat @submission_counts.fetch("hidden", 0)
        html.plain " hidden"
      end
      unless @own_profile
        html.p do
          concat @report_count
          html.plain " reports received · "
          concat @open_report_count
          html.plain " open"
        end
      end
    end
    if @can_manage
      concat render "posting_forms"
    else
      html.p(class: "round-caption") { "Self-actions and actions against admins are unavailable. An admin must handle another moderator's account." }
    end
    concat render "escalations/entry", subject: @ace, escalation: @escalation
    html.nav(class: "history-tabs ace-moderation-tabs", "aria-label": "Ace moderation sections") do
      [["submissions", "Submissions"], ["reports", "Reports"], ["actions", "Warnings and mutes"], ["notes", "Moderator notes"]].each do |tab, label|
        concat link_to label, ace_profile_path(@ace, tab: tab), aria: { current: @tab == tab ? "page" : nil }
      end
    end
    if @tab == "submissions"
      html.h2(class: "profile-section-title") { "Recent submissions" }
      html.p(class: "round-caption") { "The 10 most recent funded submissions and proposals." }
      if @submissions.empty?
        html.p { "No submissions yet." }
      end
      html.ol(class: "moderation-list") do
        @submissions.each do |record|
          html.li(class: "moderation-row") do
            html.div do
              html.p(class: "eyebrow") do
                concat record.model_name.human
                html.plain " · "
                concat record.moderation_status
              end
              concat link_to moderation_item_name(record), moderation_item_path(type: record.class.name, id: record.id), class: "tool-link"
            end
          end
        end
      end
    elsif @tab == "reports"
      if @own_profile
        html.p { "Another reviewer handles reports on your posts." }
      else
        if @reports.empty?
          html.p { "No reports received." }
        end
        html.ol(class: "moderation-list") do
          @reports.each do |report|
            html.li(class: "moderation-row") do
              html.div do
                html.p do
                  concat link_to report.shout_out.target_name, report_path(report.shout_out), class: "tool-link"
                  html.plain " · "
                  concat report.reason
                  html.plain " · "
                  concat report.resolution || "Open"
                end
                html.p { report.note }
                html.p(class: "round-caption") do
                  concat report.reporter ? ace_identity(report.reporter) : "Deleted account"
                  html.plain " · "
                  concat l report.created_at, format: :long
                end
              end
            end
          end
        end
        concat raw(@pagy.series_nav) if @pagy.pages > 1
      end
    elsif @tab == "actions"
      html.h2(class: "profile-section-title") { "Warnings" }
      if @warnings.empty?
        html.p { "No warnings." }
      end
      html.ol(class: "moderation-list") do
        @warnings.each do |warning|
          html.li(class: "moderation-row") do
            html.div do
              html.p { warning.reason }
              html.p { warning.subject_name }
              html.p(class: "round-caption") do
                concat warning.moderator ? ace_identity(warning.moderator) : "Deleted reviewer"
                html.plain " · "
                concat l warning.created_at, format: :long
              end
            end
          end
        end
      end
      concat raw(@warnings_pagy.series_nav) if @warnings_pagy.pages > 1
      html.h2(class: "profile-section-title") { "Mutes" }
      if @mutes.empty?
        html.p { "No mutes." }
      end
      html.ol(class: "moderation-list") do
        @mutes.each do |mute|
          html.li(class: "moderation-row") do
            html.div do
              html.p(class: "eyebrow") { mute.active? ? "Active" : mute.ended_at? ? "Ended early" : "Expired" }
              html.p { mute.reason }
              html.p(class: "round-caption") do
                concat mute.moderator ? ace_identity(mute.moderator) : "Deleted reviewer"
                html.plain " · Until "
                concat l mute.ends_at, format: :long
                html.plain " UTC"
              end
              unless @own_profile
                html.p do
                  html.plain "Moderator note: "
                  concat mute.note.presence || "None"
                end
              end
              if mute.ended_at?
                html.p do
                  html.plain "Ended "
                  concat l mute.ended_at, format: :long
                  html.plain " UTC · "
                  concat mute.end_reason
                end
                html.p(class: "round-caption") { mute.ended_by ? ace_identity(mute.ended_by) : "Deleted reviewer" }
              end
            end
          end
        end
      end
      concat raw(@mutes_pagy.series_nav) if @mutes_pagy.pages > 1
    else
      if @own_profile
        html.p { "Internal moderator notes are unavailable on your own account." }
      else
        if @notes.empty?
          html.p { "No moderator notes." }
        end
        html.ol(class: "moderation-list") do
          @notes.each do |note|
            html.li(class: "moderation-row") do
              html.div do
                html.p { note.body }
                html.p(class: "round-caption") do
                  concat note.moderator ? ace_identity(note.moderator) : "Deleted reviewer"
                  html.plain " · "
                  concat l note.created_at, format: :long
                end
              end
            end
          end
        end
        concat raw(@pagy.series_nav) if @pagy.pages > 1
      end
    end
  end
end
