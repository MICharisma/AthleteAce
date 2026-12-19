output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Design tokens"
  html.div(class: "flex flex-col gap-6 pb-12") do
    html.header(class: "flex flex-col gap-2") do
      html.h1(class: "font-display text-display-lg uppercase") { "Design tokens" }
      html.p(class: "max-w-3xl text-body text-ink-2") { "The redesign's type, color, radius and shadow tokens (AA-168). Each panel pins its theme with data-theme; the System panel follows this device's setting." }
    end
    html.div(class: "grid gap-6 xl:grid-cols-2") { render partial: "design/token_sheet", collection: %w[light dark system], as: :theme }
  end
end
