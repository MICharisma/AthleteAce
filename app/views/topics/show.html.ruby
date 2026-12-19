output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @topic.name
  concat link_to "All topics", topics_path, class: "tool-link"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Topic" }
      html.h1(class: "page-title") { @topic.name }
      if @topic.description
        html.p { @topic.description }
      end
    end
  end
  concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "statement_card", empty: "No published statements on #{@topic.name} yet."
end
