output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "moderation-shout-out-preview") { html.render ShoutOuts::PostCard.new(record) }
end
