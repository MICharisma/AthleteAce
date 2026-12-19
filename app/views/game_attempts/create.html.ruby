output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div do
    html.h1(class: "font-bold text-4xl") { "GameAttempts#create" }
    html.p { "Find me in app/views/game_attempts/create.html.ruby" }
  end
end
