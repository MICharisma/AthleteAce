require "rails_helper"

RSpec.describe PlainText do
  # Every field an ace writes that other people read.
  let(:fields) do
    {
      Quest => %i[name description],
      Achievement => %i[name description],
      Spectrum => %i[name description low_label high_label],
      Rating => %i[notes],
      ShoutOut => %i[message],
      ShoutOutDraft => %i[message],
      TierLists::List => %i[name description],
      Ace => %i[display_name]
    }
  end

  it "drops direction controls and invisible word splitters from text aces write" do
    fields.each do |model, attributes|
      attributes.each do |attribute|
        record = model.new(attribute => "Free\u202E SDT\u202C solicit\u200Bation\u2066 \u2069ma\u2060rket\uFEFF")
        expect(record.public_send(attribute)).to eq("Free SDT solicitation market"), "#{model}##{attribute}"
      end
    end
  end

  it "keeps the joiners that emoji sequences and Persian spelling need" do
    family = "👨\u200D👩\u200D👧 at the game"
    persian = "می\u200Cخواهم"
    fields.each do |model, attributes|
      attributes.each do |attribute|
        expect(model.new(attribute => family).public_send(attribute)).to eq(family), "#{model}##{attribute}"
        expect(model.new(attribute => persian).public_send(attribute)).to eq(persian), "#{model}##{attribute}"
      end
    end
  end
end
