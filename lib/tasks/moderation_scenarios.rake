# frozen_string_literal: true

namespace :moderation do
  desc "Seed realistic moderation scenarios for testing the AthleteAce MixingBoard UI"
  task seed_scenarios: :environment do
    abort "Refusing to seed test scenarios outside development unless ALLOW_SCENARIO_SEED=1" unless Rails.env.development? || ENV["ALLOW_SCENARIO_SEED"] == "1"

    require "faker"

    reviewer = Ace.where("email ILIKE ?", "wayswemage@gmail%").first ||
      abort("Could not find wayswemage@gmail.com in dev database")
    reviewer.update!(moderator: true, admin: true) unless reviewer.moderator? && reviewer.admin?

    admin = reviewer

    fan1 = find_or_create_scenario_ace!(
      email: "scenario.fan1@example.test",
      username: "courtside_fan",
      display_name: "Courtside Fan"
    )
    fan2 = find_or_create_scenario_ace!(
      email: "scenario.fan2@example.test",
      username: "parlay_king_99",
      display_name: "OFFICIAL_LEAGUE_INSIDER_VIP"
    )
    muted_fan = find_or_create_scenario_ace!(
      email: "scenario.muted@example.test",
      username: "sideline_troll",
      display_name: "Sideline Troll"
    )
    peer_mod = find_or_create_scenario_ace!(
      email: "scenario.mod@example.test",
      username: "peer_steward",
      display_name: "Peer Steward",
      moderator: true
    )

    players = Player.order(:id).limit(5).to_a
    abort "Need at least 1 Player in dev DB to seed ShoutOut and Rating scenarios" if players.empty?

    # 1. Pending Review Queue items (/moderate)
    pending_quests = [
      {
        name: "Clutch Fourth-Quarter Comebacks",
        description: "Track players who raise their scoring efficiency in the final five minutes of one-possession games.",
        created_by: fan1
      },
      {
        name: "Free Parlay Locks — DM @locks4u on Telegram",
        description: "Guaranteed 10x NBA & NFL locks every night. Click bio link and send $50 crypto to unlock VIP.",
        created_by: fan2
      },
      {
        name: "Most Overrated Playoff Chokers of the Decade",
        description: "Rank stars whose postseason splits crater when defenses lock in — keeps sports debate edgy without slurs.",
        created_by: muted_fan
      }
    ]
    pending_quests.each do |attrs|
      Quest.find_or_create_by!(name: attrs[:name]) do |quest|
        quest.description = attrs[:description]
        quest.created_by = attrs[:created_by]
      end
    end

    pending_spectrums = [
      {
        name: "Floor General",
        description: "How much a guard dictates tempo vs hunts their own shot.",
        low_label: "Score-First",
        high_label: "Pass-First",
        created_by: fan1
      },
      {
        name: "Fraud Meter",
        description: "Calls out empty-calorie box score stat padders.",
        low_label: "Legit",
        high_label: "Absolute Bum",
        created_by: muted_fan
      }
    ]
    pending_spectrums.each do |attrs|
      Spectrum.find_or_create_by!(name: attrs[:name]) do |spectrum|
        spectrum.assign_attributes(attrs.except(:name))
      end
    end

    pending_shout_outs = [
      {
        player: players[0],
        message: "Dropped 38 on 62% true shooting on the second night of a back-to-back — pure endurance.",
        created_by: fan1
      },
      {
        player: players[1 % players.size],
        message: "Stop glazing this guy already, he plays defense like a traffic cone in April.",
        created_by: muted_fan
      },
      {
        player: players[2 % players.size],
        message: "BUY CHEAP SIGNED JERSEYS — DM @vip_authentics FOR 20 PERCENT OFF CRYPTO CHECKOUT CODE SCAM20!",
        created_by: fan2
      }
    ]
    [ fan1, fan2, muted_fan ].each do |ace|
      account = CreditAccount.for(ace)
      if account.available_cents < 1000
        account.apply!(
          source: ace,
          kind: "scenario_seed_#{account.credit_entries.count}",
          available_delta: 2000
        )
      end
    end

    pending_shout_outs.each do |attrs|
      next if ShoutOut.exists?(created_by: attrs[:created_by], message: attrs[:message])

      draft = attrs[:created_by].shout_out_drafts.create!(target: attrs[:player], message: attrs[:message])
      ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: 125, payment_method: "credit")
    end

    # 2. Approved ShoutOut with open ShoutOutReports (/moderate/reports)
    reported_shout_out = ShoutOut.find_by(created_by: fan2, message: "Best lock of the night!! Follow my Telegram channel before tip-off!!")
    unless reported_shout_out
      draft = fan2.shout_out_drafts.create!(
        target: players[3 % players.size],
        message: "Best lock of the night!! Follow my Telegram channel before tip-off!!"
      )
      reported_shout_out = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: 150, payment_method: "credit")
      Moderation::Review.call(
        record: reported_shout_out,
        actor: peer_mod,
        action: "approve",
        revision: reported_shout_out.moderation_revision,
        status: "pending",
        reason: "Initial review before reports arrived"
      )
    end

    [
      [ fan1, "Spam", "Promoting off-platform gambling tips in ShoutOuts" ],
      [ muted_fan, "Harassment", "Repeatedly spamming thread readers" ]
    ].each do |reporter, reason, note|
      next if ShoutOutReport.open.exists?(shout_out: reported_shout_out, reporter: reporter)

      ShoutOutReport.create!(
        shout_out: reported_shout_out,
        reporter: reporter,
        reason: reason,
        note: note
      )
    end

    # 3. Universal Content Reports (/moderate/content-reports)
    defamatory_list = TierLists::List.find_or_create_by!(name: "Biggest Frauds in League History", owner: muted_fan) do |list|
      list.description = "Naming names — no mercy."
      list.privacy = :published
    end
    create_open_mb_report!(
      subject: defamatory_list,
      reporter: fan1,
      reason: "harassment",
      note: "Playbook title attacks active athletes without substance"
    )

    approved_spectrum = Spectrum.find_by(moderation_status: "approved") || Spectrum.create!(
      name: "Clutch Poise",
      description: "Composure in high-leverage moments.",
      low_label: "Shaky",
      high_label: "Ice Cold",
      created_by: admin,
      moderation_status: "approved"
    )
    rating_player = players.last
    spam_rating = Rating.find_by(ace: fan2, spectrum: approved_spectrum, rated: rating_player, archived: false)
    unless spam_rating
      spam_rating = Rating.create!(
        ace: fan2,
        spectrum: approved_spectrum,
        rated: rating_player,
        value: 500,
        notes: "DM @vip_locks on WhatsApp for guaranteed picks — #{Faker::Marketing.buzzwords}!"
      )
    end
    create_open_mb_report!(
      subject: spam_rating,
      reporter: fan1,
      reason: "spam",
      note: "Commercial solicitation hidden inside rating notes"
    )

    create_open_mb_report!(
      subject: fan2,
      reporter: fan1,
      reason: "impersonation",
      note: "Display name mimics an official league insider account"
    )

    approved_quest = Quest.find_by(name: "Rising Rookies Under 22")
    unless approved_quest
      approved_quest = Quest.create!(
        name: "Rising Rookies Under 22",
        description: "Showcase sophomore and rookie breakouts before All-Star break.",
        created_by: admin,
        moderation_status: "approved"
      )
    end
    create_open_mb_report!(
      subject: approved_quest,
      reporter: fan2,
      reason: "misleading",
      note: "Sample report on an approved Quest for testing Keep/Hide"
    )

    # 4. Open Escalation (/moderate/escalations)
    escalated_quest = Quest.find_by(name: "Trade Deadline Rumor Mill") || Quest.create!(
      name: "Trade Deadline Rumor Mill",
      description: "Borderline sourcing claims around locker-room chemistry.",
      created_by: fan1
    )
    unless ModerationEscalation.open.exists?(subject: escalated_quest)
      ModerationEscalation.create!(
        subject: escalated_quest,
        subject_ace: fan1,
        subject_owner_type: "Ace",
        subject_owner_id: fan1.id,
        subject_label: escalated_quest.name,
        subject_name: escalated_quest.name,
        requested_by: peer_mod,
        requested_by_type: "Ace",
        revision: escalated_quest.moderation_revision,
        captured_status: escalated_quest.moderation_status,
        reason: "Unverified locker-room rumor claims — needs admin call on whether to approve or reject.",
        snapshot: escalated_quest.moderation_snapshot,
        request_key: "scenario-esc-1"
      )
    end

    # 5. Sanction history: Warning + active 7-day Mute on muted_fan (/admin/moderation-oversight & /moderate/aces/:id)
    unless PostingWarning.exists?(ace: muted_fan, request_key: "scenario-warn-1")
      PostingWarning.create!(
        ace: muted_fan,
        moderator: peer_mod,
        subject: approved_quest,
        subject_name: approved_quest.name,
        reason: "Repeated abusive language in ShoutOuts and Playbook descriptions.",
        request_key: "scenario-warn-1"
      )
    end

    unless Mute.where(ace: muted_fan).exists?
      Mute.create!(
        ace: muted_fan,
        moderator: peer_mod,
        reason: "Active 7-day posting mute after repeated harassment reports.",
        note: "Scenario mute for testing Playbooks/Rating#notes/display_name guards and Oversight.",
        duration_hours: 168,
        starts_at: 1.hour.ago,
        ends_at: 7.days.from_now,
        request_key: "scenario-mute-1"
      )
    end

    puts "Seeded AthleteAce scenarios for #{reviewer.email} (moderator=#{reviewer.moderator?}, admin=#{reviewer.admin?}):"
    puts "  Pending review queue items (/moderate): #{Moderation::Queue.new(reviewer: reviewer).total}"
    puts "  Open ShoutOut reports (/moderate/reports): #{ShoutOutReport.open.count}"
    puts "  Open Content reports (/moderate/content-reports): #{MixingBoard::Report.open.count}"
    puts "  Open Escalations (/moderate/escalations): #{ModerationEscalation.open.count}"
    puts "  Active Mutes: #{Mute.active.count}, Warnings: #{PostingWarning.count}"
  end
end

def find_or_create_scenario_ace!(email:, username:, display_name:, moderator: false, admin: false)
  ace = Ace.find_by(email: email) || Ace.create!(
    email: email,
    password: "ScenarioPassword!2026",
    confirmed_at: Time.current,
    username: username,
    display_name: display_name,
    moderator: moderator,
    admin: admin
  )
  updates = {}
  updates[:moderator] = true if moderator && !ace.moderator?
  updates[:admin] = true if admin && !ace.admin?
  ace.update!(updates) if updates.any?
  ace
end

def create_open_mb_report!(subject:, reporter:, reason:, note:)
  return if MixingBoard::Report.open.exists?(subject: subject, reporter: reporter)

  MixingBoard::Report.create!(
    subject: subject,
    reporter: reporter,
    reason: reason,
    note: note
  )
end
