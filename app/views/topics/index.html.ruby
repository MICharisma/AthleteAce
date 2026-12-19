output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Topics"
  concat(browse_header "Topics" do
    html.span(class: "round-caption") { pluralize @topics.size, "topic" }
  end)
  html.p(class: "round-caption") { "Topics organize attributed statements. They aren't labels for anyone's character or beliefs." }
  if @topics.empty?
    html.section(class: "round-panel") do
      html.p { "No sourced statements have been recorded yet." }
    end
  else
    html.ul(class: "wallet-history") do
      @topics.each do |topic|
        html.li do
          concat link_to topic.name, topic_path(topic)
          html.whitespace
          html.span(class: "round-caption") do
            html.plain "· "
            concat pluralize @people_counts.fetch(topic.id), "person"
          end
        end
      end
    end
  end
end
