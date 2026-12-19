content_for :posting_status, "shown"
content_for :title, "Posting status"

output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "moderation-page") do
    html.render PageHeading.new("Posting status", eyebrow: "Your account") do
      html.p(class: "round-intro") { @posting_mute ? "Posting is paused. You can still play and read." : "You can post." }
    end
    html.render Moderation::PostingHistory.new do |history|
      history.warnings @warnings, @warnings_pagy
      history.mutes @mutes, @mutes_pagy
    end
  end
end
