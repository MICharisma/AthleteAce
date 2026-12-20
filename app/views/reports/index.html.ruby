content_for :head, tag.meta(name: "turbo-cache-control", content: "no-cache")

output_buffer << Moderation::ReportsInbox.new(@status).render_in(self) do |inbox|
  inbox.introduction
  inbox.render ResultsFrame.new do
    inbox.tabs @open_count, @resolved_count
    inbox.posts @posts, @pagy
  end
end
