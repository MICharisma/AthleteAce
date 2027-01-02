require "rails_helper"

RSpec.describe "Player names", type: :request do
  it "shows a player's other names beside the one they play under" do
    player = create(:player, first_name: "Javier", last_name: "Báez", nicknames: [ "El Mago" ],
      labeled_names: [ { "text" => "Ednel Javier Báez", "labels" => [ "legal" ], "visibility" => "public", "citation" => { "title" => "MLB" } },
        { "text" => "Private Báez", "labels" => [ "birth" ] } ])
    get player_path(player)
    names = Nokogiri::HTML5(response.body).at_css("section[aria-labelledby=player-names-title]")
    expect(names.css("dl > div").map { |row| row.css("dt, dd").map { it.text.strip } }).to eq([ [ "Full legal name", "Ednel Javier Báez" ], [ "Nickname", "El Mago" ] ])
    expect(response.body).not_to include("Private Báez")
  end

  it "has no names section for a player with one name" do
    get player_path(create(:player))
    expect(response.body).not_to include("player-names-title")
  end
end
