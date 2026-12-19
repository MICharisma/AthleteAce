output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit Rating"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    html.h1(class: "font-bold text-3xl mb-6") { "Edit Rating" }
    html.div(class: "bg-white rounded-lg shadow-md overflow-hidden p-6 mb-6") do
      html.div(class: "mb-6") do
        html.h2(class: "font-semibold text-xl mb-2") do
          if @rating.rated_type == 'Player'
            concat link_to @rating.rated.display_name, player_path(@rating.rated), class: "text-blue-600 hover:underline"
            html.whitespace
            html.span(class: "text-gray-500 text-sm") { "(Player)" }
          elsif @rating.rated_type == 'Team'
            concat link_to @rating.rated.name, team_path(@rating.rated), class: "text-blue-600 hover:underline"
            html.whitespace
            html.span(class: "text-gray-500 text-sm") { "(Team)" }
          end
        end
      end
      html.h2(class: "font-semibold text-xl mb-4") { "Update Your Rating" }
      concat render "form", rating: @rating, spectrum: @spectrum,
        url: rating_path(@rating),
        cancel_path: rating_path(@rating)
    end
  end
end
