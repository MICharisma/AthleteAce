output_buffer << Phlex::HTML.render_in(self) do |html|
  mute = current_ace.active_posting_mute
  warning_count = current_ace.warnings.count
  if mute || warning_count.positive?
    html.aside(class: "moderation-notice", role: "status") do
      if mute
        html.p do
          html.plain "Posting is paused until "
          concat mute.ends_at.utc.strftime("%b %-d, %Y at %H:%M UTC")
          html.plain ". You can still play and read."
        end
      else
        html.p do
          html.plain "You have "
          concat pluralize warning_count, "posting warning"
          html.plain "."
        end
      end
      concat link_to "View posting status", posting_status_path, class: "tool-link"
    end
  end
end
