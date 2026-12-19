output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "New round"
  html.div(class: "round-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Your next rep" }
        html.h1(class: "page-title") { "New round" }
        html.p(class: "round-intro") { "Pick your game. Find your teams. Put names to memory." }
      end
      html.div(class: "round-tools") do
        concat render RollCallGuide.new
        concat render NitroKit::Button.new("Game history", href: strength_game_attempts_path)
      end
    end
    html.render GameRounds::SavedRounds.new(@unfinished_rounds) if @unfinished_rounds.any?
    concat(turbo_frame_tag "round_setup", data: { analytics_frame: "round_setup" } do
      concat render "setup"
    end)
  end
end
