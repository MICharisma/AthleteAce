output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :posting_status, "shown"
  content_for :title, "Posting status"
  html.div(class: "moderation-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Your account" }
        html.h1(class: "page-title") { "Posting status" }
        html.p(class: "round-intro") { @posting_mute ? "Posting is paused. You can still play and read." : "You can post." }
      end
    end
    html.h2(class: "profile-section-title") { "Warnings" }
    if @warnings.empty?
      html.p { "No posting warnings." }
    end
    html.ol(class: "moderation-list") do
      @warnings.each do |warning|
        html.li(class: "moderation-row") do
          html.div do
            html.p { warning.reason }
            html.p(class: "round-caption") do
              concat warning.subject_name
              html.plain " · "
              concat l warning.created_at, format: :long
            end
          end
        end
      end
    end
    concat raw(@warnings_pagy.series_nav) if @warnings_pagy.pages > 1
    html.h2(class: "profile-section-title") { "Posting mutes" }
    if @mutes.empty?
      html.p { "No posting mutes." }
    end
    html.ol(class: "moderation-list") do
      @mutes.each do |mute|
        html.li(class: "moderation-row") do
          html.div do
            html.p(class: "eyebrow") { mute.active? ? "Active" : mute.ended_at? ? "Ended early" : "Expired" }
            html.p { mute.reason }
            html.p(class: "round-caption") do
              html.plain "From "
              concat l mute.starts_at, format: :long
              html.plain " until "
              concat l mute.ends_at, format: :long
              html.plain " UTC"
            end
            if mute.ended_at?
              html.p do
                html.plain "Ended "
                concat l mute.ended_at, format: :long
                html.plain " UTC · "
                concat mute.end_reason
              end
            end
          end
        end
      end
    end
    concat raw(@mutes_pagy.series_nav) if @mutes_pagy.pages > 1
  end
end
