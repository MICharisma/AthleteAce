output_buffer << Phlex::HTML.render_in(self) do |html|
  concat moderation_notice(@spectrum)
  concat render "aces/attribution", ace: @spectrum.created_by
  content_for :title, @spectrum.name
  html.div(class: "w-full") do
    concat(browse_header @spectrum.name do
      if admin_signed_in?
        concat link_to "Edit", edit_spectrum_path(@spectrum), class: "tool-button"
        concat button_to "Delete", @spectrum, method: :delete, class: "tool-button", data: { turbo_confirm: "Are you sure? This will delete all ratings on this spectrum." }
      end
    end)
    if notice.present?
      html.p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice }
    end
    html.div(class: "bg-surface rounded-card overflow-hidden mb-6") do
      html.div(class: "p-6") do
        html.div(class: "mb-6") do
          html.h2(class: "text-lg font-semibold mb-2") { "Description" }
          html.p(class: "text-ink-2") { @spectrum.description }
        end
        html.div(class: "mb-6") do
          html.h2(class: "text-lg font-semibold mb-2") { "Scale" }
          html.div(class: "flex items-center") do
            html.div(class: "w-full bg-line rounded-full h-4") do
              html.div(class: "flex justify-between px-2 text-xs") do
                html.span(class: "text-ink-2") { "-100" }
                html.whitespace
                html.span(class: "text-ink-2") { "500" }
              end
            end
          end
          html.p(class: "text-ink-2 text-xs") { "Neutral: 0" }
          html.div(class: "flex justify-between mt-1") do
            html.span(class: "text-red-500 font-medium") { @spectrum.low_label }
            html.whitespace
            html.span(class: "text-green-500 font-medium") { @spectrum.high_label }
          end
        end
      end
    end
    if ace_signed_in? && @spectrum.ratings.where(ace: current_ace).exists?
      html.div(class: "mb-6") do
        html.h2(class: "font-bold text-2xl mb-4") { "Your Ratings on this Spectrum" }
        html.div(class: "bg-surface rounded-card overflow-hidden") do
          html.ul(class: "divide-y divide-line") do
            @spectrum.ratings.where(ace: current_ace).includes(:rated).order(created_at: :desc).each do |rating|
              html.li(class: "p-4 hover:bg-surface-2") do
                html.div(class: "flex flex-col sm:flex-row sm:items-center justify-between") do
                  html.div do
                    html.div(class: "font-medium") do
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
                    html.div(class: "mt-2") do
                      html.div(class: "w-full bg-line rounded-full h-2.5") do
                        html.div(class: "#{rating.value >= 0 ? 'bg-green-600' : 'bg-red-600'} h-2.5 rounded-full", style: "width: #{rating.percentage_value}%")
                      end
                      html.div(class: "flex justify-between text-xs mt-1") do
                        html.span { rating.value }
                        html.whitespace
                        html.span do
                          concat rating.percentage_value
                          html.plain "%"
                        end
                      end
                    end
                    if rating.notes_for(current_ace).present?
                      html.div(class: "mt-2 text-sm text-ink-2") { rating.notes_for(current_ace) }
                    end
                  end
                  html.div(class: "mt-3 sm:mt-0 flex space-x-2") do
                    concat link_to "Edit", edit_rating_path(rating), class: "text-accent-text hover:text-ink"
                    concat button_to "Delete", rating, method: :delete, class: "text-red-600 hover:text-red-800", data: { turbo_confirm: "Are you sure?" }
                  end
                end
              end
            end
          end
        end
      end
    end
    html.div(class: "mb-6") { link_to "Back to Spectrums", spectrums_path, class: "rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-line inline-block font-medium" }
  end
end
