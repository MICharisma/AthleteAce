content_for :title, "Topics"

output_buffer << FigureConnections::Directory.new(@people_counts).render_in(self) do |directory|
  directory.heading "Topics", @topics.size, "topic"
  directory.introduction "Topics organize attributed statements. They aren't labels for anyone's character or beliefs."
  directory.entries @topics, empty: "No sourced statements have been recorded yet." do |topic|
    directory.entry topic, topic_path(topic)
  end
end
