content_for :title, "Teams"

output_buffer << Teams::Index.render_in(self) do |page|
  page.heading @q
  page.sort_links params[:sort]
  page.teams @teams
  page.page_sizes @pagy, params[:per_page] if @pagy.pages > 1
end
