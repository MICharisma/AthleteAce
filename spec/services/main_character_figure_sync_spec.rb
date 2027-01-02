require "rails_helper"

RSpec.describe MainCharacterFigureSync do
  let(:client) { double("MainCharacter client") }
  let(:service) { described_class.new(client: client) }
  let(:figure) { create(:player, first_name: "Mark", last_name: "Scheifele", entity_code: "PLAYER-SCHEIFELE_MARK").figure }
  let(:record) { double("MainCharacter person record") }
  let(:entity_id) { SecureRandom.uuid }
  let(:code) { "MIC-MAIN-SCHE_MARK_7KM3" }
  let(:placement) { { "entity_id" => entity_id, "version" => 1, "qualified_code" => code } }

  before do
    stub_const("MainCharacter::Error", Class.new(StandardError) { attr_accessor :status })
    stub_const("MainCharacter::Unavailable", Class.new(MainCharacter::Error))
    stub_const("MainCharacter::AthleteAce::FigureRecord", Struct.new(:figure))
    allow(MainCharacter::AthleteAce::FigureRecord).to receive(:new).with(figure).and_return(record)
    allow(record).to receive(:to_h) { |**options| { "name" => figure.name }.merge(options.stringify_keys) }
  end

  it "selects each figure with an athletic profile once and excludes staff-only figures" do
    create :player, figure: figure
    create :figure, name: "María Calderón"

    expect(described_class.figures).to contain_exactly(figure)
  end

  it "sends the figure through the existing SDK and adopts its code with Figure aliases" do
    original_code = figure.entity_code
    expect(client).to receive(:import_athleteace_person) do |payload, idempotency_key:|
      expect(payload.fetch("name")).to eq("Mark Scheifele")
      expect(payload.fetch("identity_evidence")).to include("AthleteAce Figure #{figure.id}", "PLAYER-SCHEIFELE_MARK")
      expect(payload.fetch("expected_version")).to be_nil
      expect(idempotency_key).to eq("figure-#{figure.id}-#{payload.fetch('source_revision')}")
      placement
    end

    sync = service.call(figure)

    expect(sync).to have_attributes(figure: figure, state: "synced", main_character_entity_id: entity_id, main_character_version: 1, main_character_code: code)
    expect(figure.reload.entity_code).to eq(code)
    expect(EntityCode.resolve(Figure, original_code)).to eq(figure)
    expect(EntityCode.where(record: figure).pluck(:record_type).uniq).to eq([ "Figure" ])
  end

  it "skips an unchanged synced snapshot and sends a changed name" do
    expect(client).to receive(:import_athleteace_person).twice.and_return(placement)

    sync = service.call(figure)
    revision = sync.source_revision
    expect(service.call(figure).source_revision).to eq(revision)
    figure.update! first_name: "Marcus"
    expect(service.call(figure).source_revision).not_to eq(revision)
  end

  it "records an identity review and completes it on a later sync" do
    original_code = figure.entity_code
    review_id = SecureRandom.uuid
    expect(client).to receive(:import_athleteace_person).and_return({ "status" => "review_required", "review_id" => review_id }, placement)

    expect(service.call(figure)).to have_attributes(state: "review", review_id: review_id)
    expect(figure.reload.entity_code).to eq(original_code)
    expect(service.call(figure)).to have_attributes(state: "synced", review_id: nil)
  end

  it "records a needed merge when another figure already holds the MainCharacter entity" do
    holder = create :figure, entity_code: code
    expect(client).to receive(:import_athleteace_person).and_return(placement)

    expect(service.call(figure)).to have_attributes(state: "merge_needed", main_character_entity_id: entity_id)
    expect(figure.reload.entity_code).not_to eq(code)
    expect(holder.reload.entity_code).to eq(code)
  end

  it "also detects another figure holding the MainCharacter entity through its sync" do
    holder = create :figure
    holder.create_main_character_sync! state: "synced", main_character_entity_id: entity_id
    expect(client).to receive(:import_athleteace_person).and_return(placement)

    expect(service.call(figure)).to have_attributes(state: "merge_needed")
    expect(figure.reload.entity_code).not_to eq(code)
  end

  it "refreshes a conflicting version once and retries the same snapshot" do
    figure.create_main_character_sync! state: "failed", main_character_entity_id: entity_id, main_character_version: 1
    conflict = MainCharacter::Error.new("Version conflict")
    conflict.status = 409
    first_key = nil
    expect(client).to receive(:import_athleteace_person).ordered do |payload, idempotency_key:|
      expect(payload.fetch("expected_version")).to eq(1)
      first_key = idempotency_key
      raise conflict
    end
    expect(client).to receive(:entity).with(entity_id).ordered.and_return({ "version" => 2 })
    expect(client).to receive(:import_athleteace_person).ordered do |payload, idempotency_key:|
      expect(payload.fetch("expected_version")).to eq(2)
      expect(idempotency_key).to eq(first_key)
      placement.merge("version" => 3)
    end

    expect(service.call(figure)).to have_attributes(state: "synced", main_character_version: 3)
  end

  context "when MainCharacter refuses a figure this database has never synced" do
    let(:person_code) { "MIC-ALA-#{figure.entity_code}" }
    let(:conflict) { MainCharacter::Error.new("conflict").tap { it.status = 409 } }
    let(:not_found) { MainCharacter::Error.new("not_found").tap { it.status = 404 } }

    around do |example|
      previous, ENV["MAIN_CHARACTER_SCOPE"] = ENV["MAIN_CHARACTER_SCOPE"], "athleteace.test"
      example.run
    ensure
      ENV["MAIN_CHARACTER_SCOPE"] = previous
    end

    it "finds the person by the figure's own code, as after a database rebuild" do
      expect(client).to receive(:import_athleteace_person).with(hash_including("person_code" => person_code, "expected_version" => nil), anything).ordered.and_raise(conflict)
      expect(client).to receive(:resolve_binding).with(namespace: "athleteace.test:person", external_id: figure.id.to_s).ordered.and_raise(not_found)
      expect(client).to receive(:resolve_binding).with(namespace: "athleteace.test:person", code: person_code).ordered.and_return("entity_id" => entity_id)
      expect(client).to receive(:entity).with(entity_id).ordered.and_return("version" => 4)
      expect(client).to receive(:import_athleteace_person).with(hash_including("person_code" => person_code, "expected_version" => 4), anything).ordered.and_return(placement.merge("version" => 5))

      expect(service.call(figure)).to have_attributes(state: "synced", main_character_entity_id: entity_id, main_character_version: 5)
      expect(figure.reload.entity_code).to eq(code)
    end

    it "finds the person by the figure's ID, as after a held review is decided and the figure has changed" do
      expect(client).to receive(:import_athleteace_person).ordered.and_raise(conflict)
      expect(client).to receive(:resolve_binding).with(namespace: "athleteace.test:person", external_id: figure.id.to_s).ordered.and_return("entity_id" => entity_id)
      expect(client).to receive(:entity).with(entity_id).ordered.and_return("version" => 1)
      expect(client).to receive(:import_athleteace_person).with(hash_including("expected_version" => 1), anything).ordered.and_return(placement)

      expect(service.call(figure)).to have_attributes(state: "synced", main_character_entity_id: entity_id)
    end

    it "records the conflict when MainCharacter has neither the figure's ID nor its code" do
      expect(client).to receive(:import_athleteace_person).once.and_raise(conflict)
      expect(client).to receive(:resolve_binding).twice.and_raise(not_found)

      expect(service.call(figure)).to have_attributes(state: "failed", main_character_entity_id: nil, last_error: "MainCharacter::Error: conflict")
    end
  end

  it "keeps sending the figure's own code after it adopts MainCharacter's" do
    own_code = "MIC-ALA-#{figure.entity_code}"
    expect(client).to receive(:import_athleteace_person).with(hash_including("person_code" => own_code), anything).twice.and_return(placement)

    service.call(figure)
    figure.update! first_name: "Marcus"
    service.call(figure)
  end

  it "records an unavailable service without changing the figure's code" do
    original_code = figure.entity_code
    expect(client).to receive(:import_athleteace_person).and_raise(MainCharacter::Unavailable, "Offline")

    expect(service.call(figure)).to have_attributes(state: "failed", last_error: "MainCharacter::Unavailable: Offline")
    expect(figure.reload.entity_code).to eq(original_code)
  end

  it "records a skipped snapshot when the SDK rejects it" do
    allow(MainCharacter::AthleteAce::FigureRecord).to receive(:new).with(figure).and_raise(ArgumentError, "No athletic profile")
    expect(client).not_to receive(:import_athleteace_person)

    expect(service.call(figure)).to have_attributes(state: "skipped", last_error: "No athletic profile")
  end
end
