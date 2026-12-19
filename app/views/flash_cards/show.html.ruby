content_for :title, "Flash Cards"

output_buffer << GameRounds::FlashCards.new(@setup, @cards).render_in(self) do |game|
  game.scoreboard
  game.deck
  game.controls
end
