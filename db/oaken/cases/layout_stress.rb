# frozen_string_literal: true

seed "base"

seed_value = (ENV["SCENARIO_SEED"].presence || AthleteAce::Lab::Corpus::DEFAULT_SEED).to_i
corpus = AthleteAce::Lab::Corpus.new(seed: seed_value)
layout = AthleteAce::Lab::Corpus::LAYOUT_CASES

approve = ->(record, reason: "Approved for layout geometry & variance testing.") do
  return record if record.moderation_status == "approved"

  MixingBoard::Review.call(
    record: record,
    actor: aces.steward,
    action: "approve",
    revision: record.moderation_revision,
    status: record.moderation_status,
    internal_reason: reason
  )
  record.reload
end

players_pool = Player.order(:id).limit(12).to_a
teams_pool = Team.order(:id).limit(6).to_a

section :layout_extreme_authors do
  short_ace = Ace.find_by(email: "lab.layout.short@example.test") ||
    Ace.create!(
      email: "lab.layout.short@example.test",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: "x_#{seed_value % 100}",
      display_name: layout[:short_author_display_name],
      confirmed_at: Time.current
    )
  aces.label short_author: short_ace

  max_ace = Ace.find_by(email: "lab.layout.max@example.test") ||
    Ace.create!(
      email: "lab.layout.max@example.test",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: "maxlen_#{seed_value % 1_000_000}".ljust(24, "x")[0, 24],
      display_name: layout[:max_author_display_name],
      confirmed_at: Time.current
    )
  aces.label max_author: max_ace
end

short_author = aces.short_author
max_author = aces.max_author

section :layout_length_and_script_quests do
  variant_quests = [
    { name: layout[:single_char_name], description: nil, count: 0, author: short_author },
    { name: "#{layout[:long_hyphenated_name]} (#{seed_value})", description: layout[:max_paragraph], count: 1, author: max_author },
    { name: "#{layout[:unbroken_token_80]}_#{seed_value}", description: layout[:unbroken_token_80], count: 2, author: max_author },
    { name: "#{layout[:diacritics_intl]} (#{seed_value})", description: "Tests UTF-8 diacritic line metrics cleanly.", count: 2, author: aces.fan_alpha },
    { name: "#{layout[:non_latin_scripts]} (#{seed_value})", description: "Tests CJK/Cyrillic/RTL rendering alongside Latin metadata.", count: 1, author: aces.fan_beta },
    { name: "Dense 25-Achievement Stress Quest (#{seed_value})", description: "Tests card grids, pagination, and high achievement counts.", count: layout[:high_cardinality_count], author: aces.fan_gamma }
  ]

  variant_quests.each do |spec|
    quest = Quest.find_by(name: spec[:name]) ||
      quests.create(
        name: spec[:name],
        description: spec[:description],
        moderation_status: "pending",
        created_by: spec[:author]
      )
    approve.call(quest)

    spec[:count].times do |slot|
      target = slot.even? ? players_pool[slot % players_pool.length] : teams_pool[slot % teams_pool.length]
      achievement = achievements.create(
        name: slot.zero? && spec[:count] == layout[:high_cardinality_count] ? layout[:diacritics_intl] : "#{corpus.achievement_title(target.name)} [#{slot + 1}]",
        description: slot == 1 ? layout[:max_paragraph] : nil,
        target: target,
        moderation_status: "pending",
        created_by: spec[:author]
      )
      approve.call(achievement)

      next if Highlight.exists?(quest: quest, achievement: achievement)

      highlight = highlights.create(
        quest: quest,
        achievement: achievement,
        position: slot + 1,
        required: slot < 3,
        moderation_status: "pending",
        created_by: spec[:author]
      )
      approve.call(highlight)
    end
  end
end

section :layout_spectrums_shout_outs_and_playbooks do
  [
    { name: "W (#{seed_value})", description: nil, low_label: "0", high_label: "1" },
    { name: "#{layout[:diacritics_intl]} Axis (#{seed_value})", description: layout[:max_paragraph], low_label: "Sub-Replacement Bench Depth", high_label: "Perennial All-NBA Anchoring" }
  ].each do |spec|
    next if Spectrum.exists?(name: spec[:name])

    spectrum = spectrums.create(
      name: spec[:name],
      description: spec[:description],
      low_label: spec[:low_label],
      high_label: spec[:high_label],
      moderation_status: "pending",
      created_by: max_author
    )
    approve.call(spectrum)
  end

  account = CreditAccount.for(max_author)
  needed = layout[:high_bid_cents] + 1000
  if account.available_cents < needed
    account.apply!(source: max_author, kind: "lab_layout_credit_#{seed_value}", available_delta: needed)
  end

  [
    [ layout[:emoji_dense_message], layout[:high_bid_cents], players_pool.first ],
    [ layout[:unbroken_token_80], 125, teams_pool.first ],
    [ layout[:non_latin_scripts], 500, players_pool.last ]
  ].each do |message, bid_cents, target|
    draft = max_author.shout_out_drafts.create!(target: target, message: message)
    so = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: bid_cents, payment_method: "credit")
    approve.call(so)
  end

  [
    { name: layout[:single_char_name], description: nil },
    { name: "#{layout[:long_hyphenated_name]} Playbook (#{seed_value})", description: layout[:max_paragraph] }
  ].each do |spec|
    next if TierLists::List.exists?(name: spec[:name], owner: max_author)

    TierLists::List.create!(
      name: spec[:name],
      description: spec[:description],
      owner: max_author,
      privacy: :published
    )
  end
end
