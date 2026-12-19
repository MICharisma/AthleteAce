content_for :title, "Play Preview"

output_buffer << Play::Preview.render_in(self) do |preview|
  preview.introduction
  @preview ? preview.team_match(@preview) : preview.unavailable
  preview.ways_to_play
  preview.sign_in
end
