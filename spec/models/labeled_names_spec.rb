require "rails_helper"

RSpec.describe "Labeled names", type: :model do
  let(:mlb) { { "title" => "MLB", "url" => "https://statsapi.mlb.com/api/v1/people/595879" } }
  let(:labeled_names) do
    [ { "text" => "Javier Báez", "labels" => [ "professional" ], "citation" => mlb },
      { "text" => "Ednel Javier Báez", "labels" => [ "legal" ], "visibility" => "public", "citation" => mlb },
      { "text" => "Ednel Perez", "labels" => [ "former" ] },
      { "text" => "E. J. Báez Secret", "labels" => [ "birth" ] } ]
  end
  let(:player) { create(:player, first_name: "Javier", last_name: "Báez", nicknames: [ "El Mago" ], labeled_names: labeled_names) }
  let(:figure) { player.figure }

  it "keeps the professional name as the displayed one and lists the others that may be shown" do
    expect(player.display_name).to eq("Javier Báez")
    expect(figure.other_names).to eq("legal" => [ "Ednel Javier Báez" ], "nickname" => [ "El Mago" ])
  end

  it "finds a player by published legal name, but not by private legal, birth, former, or explicitly private names" do
    figure.update!(labeled_names: labeled_names + [
      { "text" => "Private Legal Name", "labels" => [ "legal" ] },
      { "text" => "Secret Nick", "labels" => [ "nickname" ], "visibility" => "private" }
    ])
    expect(Figure.matching_name("Ednel Javier Baez")).to include(figure)
    expect(Figure.matching_name("Ednel Perez")).not_to include(figure)
    expect(Figure.matching_name("Secret")).not_to include(figure)
    expect(Figure.matching_name("Private Legal")).not_to include(figure)
  end

  it "does not match private search_forms or show other names when MainCharacter withholds the display name" do
    figure
    allow(MainCharacterNames).to receive(:enabled?).and_return(true)
    MainCharacterName.create!(
      figure: figure, purpose: "referring", display_name: "Javier Báez",
      search_forms: [
        { "exact_text" => "Ednel Javier Báez", "visibility" => "public" },
        { "exact_text" => "Private Projection Name", "visibility" => "private" }
      ],
      names: [ { "exact_text" => "Ednel Javier Báez", "labels" => [ { "label" => "legal", "visibility" => "public" } ] } ]
    )
    expect(Figure.matching_name("Ednel Javier Baez")).to include(figure)
    expect(Figure.matching_name("Private Projection")).not_to include(figure)

    figure.main_character_names.find_by!(purpose: "referring").update!(display_name: nil)
    expect(figure.reload.other_names).to eq({})
  end

  it "rejects labels MainCharacter doesn't know" do
    figure.labeled_names = [ { "text" => "Javy", "labels" => [ "stage" ] } ]
    expect(figure).not_to be_valid
  end

  it "sends labels to MainCharacter and reads back the names it serves" do
    record = MainCharacter::AthleteAce::FigureRecord.new(figure).to_h(source_revision: "1", identity_evidence: "spec")
    expect(record["labeled_names"]).to eq(labeled_names)
    allow(MainCharacterNames).to receive(:enabled?).and_return(true)
    names = [ { "exact_text" => "Ednel Javier Báez", "labels" => [ { "label" => "legal", "visibility" => "public" } ] },
      { "exact_text" => "Private Báez", "labels" => [ { "label" => "birth", "visibility" => "private" } ] } ]
    MainCharacterName.create!(figure: figure, purpose: "referring", display_name: "Javier Báez", names: names)
    expect(figure.reload.other_names).to eq("legal" => [ "Ednel Javier Báez" ])
  end

  it "leaves names out of the payload until a figure has labels" do
    expect(MainCharacter::AthleteAce::FigureRecord.new(create(:player).figure).to_h(source_revision: "1", identity_evidence: "spec")).not_to have_key("labeled_names")
  end
end
