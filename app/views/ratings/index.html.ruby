output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Your Ratings"
  html.div(class: "w-full") do
    if notice.present?
      html.p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice }
    end
    html.div(class: "flex justify-between items-center mb-6") { browse_header "Your Ratings" }
    if @ratings.any?
      html.div(class: "bg-surface rounded-card overflow-hidden mb-6") do
        html.ul(class: "divide-y divide-line") do
          @ratings.each do |rating|
            html.li(class: "p-4 hover:bg-surface-2") do
              html.div(class: "flex flex-col sm:flex-row sm:items-center justify-between") do
                html.div(class: "flex-1") do
                  html.div(class: "flex justify-between mb-2") do
                    html.div do
                      html.span(class: "font-medium") do
                        if rating.rated_type == 'Player'
                          concat link_to rating.rated.display_name, player_path(rating.rated), class: "text-accent-text hover:underline"
                          html.whitespace
                          html.span(class: "text-ink-3 text-sm") { "(Player)" }
                        elsif rating.rated_type == 'Team'
                          concat link_to rating.rated.name, team_path(rating.rated), class: "text-accent-text hover:underline"
                          html.whitespace
                          html.span(class: "text-ink-3 text-sm") { "(Team)" }
                        end
                      end
                      html.whitespace
                      html.span(class: "ml-2 text-sm text-ink-3") do
                        html.plain "on "
                        concat link_to rating.spectrum.name, spectrum_path(rating.spectrum), class: "text-accent-text hover:underline"
                      end
                    end
                    html.span(class: "text-sm text-ink-3") { rating.created_at.strftime("%b %d, %Y") }
                  end
                  html.div(class: "mt-2") do
                    html.div(class: "w-full bg-line rounded-full h-2.5") do
                      html.div(class: "#{rating.value >= 0 ? 'bg-green-600' : 'bg-red-600'} h-2.5 rounded-full", style: "width: #{rating.percentage_value}%")
                    end
                    html.div(class: "flex justify-between text-xs mt-1") do
                      html.span { rating.spectrum.low_label }
                      html.whitespace
                      html.span { rating.value }
                      html.whitespace
                      html.span { rating.spectrum.high_label }
                    end
                  end
                  if rating.notes_for(current_ace).present?
                    html.div(class: "mt-2 text-sm text-ink-2") { rating.notes_for(current_ace) }
                  end
                end
                html.div(class: "mt-3 sm:mt-0 sm:ml-4 flex space-x-2") do
                  concat link_to "Edit", edit_rating_path(rating), class: "text-accent-text hover:text-ink"
                  concat button_to "Delete", rating, method: :delete, class: "text-red-600 hover:text-red-800", data: { turbo_confirm: "Are you sure?" }
                end
              end
            end
          end
        end
      end
    else
      html.div(class: "bg-surface rounded-card  p-6 text-center") do
        html.p(class: "text-ink-3 mb-4") { "You haven't rated any players or teams yet." }
        html.p do
          html.plain "Browse "
          concat link_to "players", players_path, class: "text-accent-text hover:underline"
          html.plain " or"
          concat link_to "teams", teams_path, class: "text-accent-text hover:underline"
          html.plain " to start rating them."
        end
      end
    end
  end
end
