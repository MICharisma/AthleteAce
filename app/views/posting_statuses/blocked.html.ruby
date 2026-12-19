output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :posting_status, "shown"
  content_for :title, "Posting paused"
  html.section(class: "round-panel") do
    html.h1(class: "page-title") { "Posting paused" }
    html.p do
      html.plain "You can still play and read. New shout-outs and proposals are blocked until "
      concat @posting_mute.ends_at.utc.strftime("%b %-d, %Y at %H:%M UTC")
      html.plain "."
    end
    html.p { @posting_mute.reason }
    concat link_to "View posting status", posting_status_path, class: "tool-button"
    concat link_to "Continue playing", strength_path, class: "game-button"
  end
end
