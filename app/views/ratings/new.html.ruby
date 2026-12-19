output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Rate #{@rated.name}"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    html.h1(class: "font-bold text-3xl mb-6") do
      html.plain "Rate "
      concat @rated.name
    end
    html.div(class: "bg-white rounded-lg shadow-md overflow-hidden p-6 mb-6") do
      html.div(class: "mb-6") do
        html.h2(class: "font-semibold text-xl mb-2") do
          html.plain "About "
          concat @rated.name
        end
        if @rated_type == 'player'
          html.p(class: "text-gray-600") do
            html.plain "Team: "
            concat link_to @rated.team.name, team_path(@rated.team), class: "text-blue-600 hover:underline"
          end
          if @rated.primary_position
            html.p(class: "text-gray-600") do
              html.plain "Position: "
              concat @rated.primary_position.name
            end
          end
        elsif @rated_type == 'team'
          html.p(class: "text-gray-600") do
            html.plain "League: "
            concat link_to @rated.league.name, league_path(@rated.league), class: "text-blue-600 hover:underline"
          end
          if @rated.stadium
            html.p(class: "text-gray-600") do
              html.plain "Stadium: "
              concat link_to @rated.stadium.name, stadium_path(@rated.stadium), class: "text-blue-600 hover:underline"
            end
          end
        end
      end
      if @spectrum_id.present?
        html.h2(class: "font-semibold text-xl mb-4") do
          html.plain "Rate on "
          concat @spectrum.name
        end
        concat render "form", rating: @rating, spectrum: @spectrum,
          url: polymorphic_path([@rated, :ratings]),
          cancel_path: polymorphic_path(@rated)
      else
        html.h2(class: "font-semibold text-xl mb-4") { "Select a Spectrum to Rate On" }
        html.div(class: "grid grid-cols-1 md:grid-cols-2 gap-4 mb-6") do
          @spectrums.each do |spectrum|
            concat(link_to new_polymorphic_path([@rated, :rating], spectrum_id: spectrum.id), class: "block p-4 border rounded-lg hover:bg-blue-50 hover:border-blue-300 transition-colors" do
              html.h3(class: "font-medium text-lg mb-1") { spectrum.name }
              html.p(class: "text-gray-600 text-sm mb-2") { spectrum.description }
              html.div(class: "flex justify-between text-xs") do
                html.span(class: "text-red-500") { spectrum.low_label }
                html.whitespace
                html.span(class: "text-green-500") { spectrum.high_label }
              end
            end)
          end
        end
        html.div(class: "mt-4") { link_to "Back", polymorphic_path(@rated), class: "rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-200 inline-block font-medium" }
      end
    end
  end
end
