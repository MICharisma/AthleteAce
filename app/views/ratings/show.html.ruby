output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Rating Details"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    if notice.present?
      html.p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice }
    end
    concat browse_header "Rating Details"
    html.div(class: "bg-surface rounded-card overflow-hidden mb-6") do
      html.div(class: "p-6") do
        html.div(class: "mb-4") do
          html.h2(class: "text-xl font-semibold mb-2") { "Target" }
          html.p(class: "text-ink-2") do
            if @rating.rated_type == 'Player'
              concat link_to @rating.rated.display_name, player_path(@rating.rated), class: "text-accent-text hover:underline"
              html.whitespace
              html.span(class: "text-ink-3 text-sm") { "(Player)" }
            elsif @rating.rated_type == 'Team'
              concat link_to @rating.rated.name, team_path(@rating.rated), class: "text-accent-text hover:underline"
              html.whitespace
              html.span(class: "text-ink-3 text-sm") { "(Team)" }
            end
          end
        end
        html.div(class: "mb-4") do
          html.h2(class: "text-xl font-semibold mb-2") { "Spectrum" }
          html.p(class: "text-ink-2") { link_to @rating.spectrum.name, spectrum_path(@rating.spectrum), class: "text-accent-text hover:underline" }
          html.p(class: "text-ink-3 text-sm mt-1") { @rating.spectrum.description }
        end
        html.div(class: "mb-4") do
          html.h2(class: "text-xl font-semibold mb-2") { "Your Rating" }
          html.div(class: "w-full bg-line rounded-full h-4 mb-2") do
            html.div(class: "#{@rating.value >= 0 ? 'bg-green-600' : 'bg-red-600'} h-4 rounded-full", style: "width: #{@rating.percentage_value}%")
          end
          html.div(class: "flex justify-between text-sm") do
            html.span(class: "text-red-500") do
              concat @rating.spectrum.low_label
              html.plain " (-100)"
            end
            html.span(class: "font-bold") { @rating.value }
            html.whitespace
            html.span(class: "text-green-500") do
              concat @rating.spectrum.high_label
              html.plain " (500)"
            end
          end
        end
        if @rating.notes_for(current_ace).present?
          html.div(class: "mb-4") do
            html.h2(class: "text-xl font-semibold mb-2") { "Notes" }
            html.p(class: "text-ink-2") { @rating.notes_for(current_ace) }
          end
        end
        html.div(class: "mb-4") do
          html.h2(class: "text-xl font-semibold mb-2") { "Rating Date" }
          html.p(class: "text-ink-2") { @rating.created_at.strftime("%B %d, %Y at %I:%M %p") }
        end
        html.div(class: "flex space-x-2 mt-6") do
          concat link_to "Edit", edit_rating_path(@rating), class: "rounded-md px-3.5 py-2.5 bg-accent text-on-accent hover:opacity-90 inline-block font-medium"
          concat button_to "Delete", @rating, method: :delete, class: "rounded-md px-3.5 py-2.5 bg-red-600 hover:bg-red-500 text-white inline-block font-medium", data: { turbo_confirm: "Are you sure?" }
          concat link_to "Back to Ratings", ratings_path, class: "rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-line inline-block font-medium"
        end
      end
    end
  end
end
