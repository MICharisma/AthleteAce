output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "moderation-shout-out-detail-preview") { render "shout_outs/card", post: record }
end
