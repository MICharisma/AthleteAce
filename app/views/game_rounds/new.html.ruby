content_for :title, "New round"

output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "round-page") do
    html.render PageHeading.new("New round", eyebrow: "Your next rep") do |title|
      title.intro "Pick your game. Find your teams. Put names to memory."
      title.actions "round-tools" do
        title.render RollCallGuide.new
        title.render NitroKit::Button.new("Game history", href: strength_game_attempts_path)
      end
    end
    html.render GameRounds::SavedRounds.new(@unfinished_rounds) if @unfinished_rounds.any?
    concat turbo_frame_tag("round_setup", data: { analytics_frame: "round_setup" }) { render "setup" }
  end
end
