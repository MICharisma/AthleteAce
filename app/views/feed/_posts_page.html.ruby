output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(turbo_frame_tag "shout-out-posts-page-#{pagy.page}", class: "shout-out-posts-page", target: "_top" do
    posts.each do |post|
      concat render "shout_outs/card", post: post, reactions: reactions
    end
    if pagy.next
      concat(turbo_frame_tag "shout-out-posts-page-#{pagy.next}", src: next_path, loading: "lazy", class: "shout-out-posts-page feed-next-page-frame", target: "_top", data: { turbo_permanent: true } do
        html.div(class: "feed-next-page") do
          html.p(class: "round-caption") { "Loading more shout-outs…" }
          concat link_to "Load more", next_path, class: "tool-button", rel: "next", data: { turbo_frame: "shout-out-posts-page-#{pagy.next}" }
        end
      end)
    end
  end)
end
