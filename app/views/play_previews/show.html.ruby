content_for :title, "Play Preview"

output_buffer << Play::Preview.render_in(self) do |preview|
  preview.introduction
  preview.turbo_frame_tag "play_preview" do
    preview.p(role: "alert", class: "flash-alert") { alert } if turbo_frame_request? && alert
    @preview ? preview.team_match(@preview) : preview.unavailable
  end
  preview.ways_to_play
  preview.sign_in
end
