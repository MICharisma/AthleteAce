# frozen_string_literal: true

namespace :moderation do
  desc "Seed full-range moderation scenarios for testing /moderate, reports, escalations, and oversight (set REFRESH=1 to add a fresh pending batch)"
  task seed_scenarios: :environment do
    abort "Refusing to seed test scenarios outside development unless ALLOW_SCENARIO_SEED=1" unless Rails.env.development? || ENV["ALLOW_SCENARIO_SEED"] == "1"

    require "factory_bot_rails"
    FactoryBot.find_definitions if FactoryBot.factories.none?

    refresh = ENV["REFRESH"] == "1"

    reviewer = Ace.where("email ILIKE ?", "wayswemage@gmail%").first ||
      abort("Could not find wayswemage@gmail.com in dev database")
    reviewer.update!(moderator: true, admin: true) unless reviewer.moderator? && reviewer.admin?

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

    borderline_author = muted_fan.active_posting_mute.present? ? fan1 : muted_fan

    players = Player.order(:id).limit(5).to_a
    teams = Team.order(:id).limit(3).to_a
    abort "Need at least 1 Player and 1 Team in dev DB to seed scenario targets" if players.empty? || teams.empty?

    visible_pending = ->(model) {
      escalated_ids = MixingBoard::Escalation.open.where(subject_type: model.name).select(:subject_id)
      scope = model.where(moderation_status: "pending").where.not(id: escalated_ids)
        .where.not(created_by_id: reviewer.id)
      scope = scope.where.not(funding_status: "unfunded") if model == ShoutOut
      scope
    }

    # 1. Pending Quests (clean, needs_edit, borderline, spam, overdue)
    if refresh || visible_pending.call(Quest).count < 5
      FactoryBot.create(:quest, :pending_review,
        name: "Clutch Fourth-Quarter Comebacks",
        description: "Track players who raise scoring efficiency in the final five minutes of one-possession games.",
        created_by: fan1)
      FactoryBot.create(:quest, :needs_edit, created_by: fan1)
      FactoryBot.create(:quest, :borderline, created_by: borderline_author)
      FactoryBot.create(:quest, :spam, created_by: fan2)
      FactoryBot.create(:quest, :pending_review, :overdue,
        name: "Overdue Road Playoff Performers",
        description: "Track stars whose road true shooting beats their home split across playoff rounds.",
        created_by: fan1)
    end

    # 2. Self-authored pending Quest (excluded from queue; verify self-review block directly)
    self_quest = Quest.find_by(created_by: reviewer, moderation_status: "pending") ||
      FactoryBot.create(:quest,
        name: "Reviewer Self-Authored Quest (Guard Check)",
        description: "Verify that another reviewer must decide your own submission.",
        moderation_status: "pending",
        created_by: reviewer)

    # 3. Pending Achievements & Highlights (including Highlight dependency pair for Bulk Approve vs single Approve)
    approved_quest = Quest.find_by(name: "Rising Rookies Under 22", moderation_status: "approved") ||
      FactoryBot.create(:quest, :approved_by_reviewer,
        name: "Rising Rookies Under 22",
        description: "Showcase sophomore and rookie breakouts before All-Star break.",
        created_by: fan1,
        reviewer: peer_mod)

    approved_achievement = Achievement.where(moderation_status: "approved")
      .where.not(id: Highlight.where(quest: approved_quest).select(:achievement_id))
      .first ||
      FactoryBot.create(:achievement, :approved_by_reviewer,
        name: "Floor-Spacing Bigs",
        description: "Frontcourt players shooting 38%+ on catch-and-shoot threes.",
        target: teams.first,
        created_by: fan1,
        reviewer: peer_mod)

    if refresh || visible_pending.call(Achievement).count < 3
      FactoryBot.create(:achievement, :pending_review,
        name: "Road Warriors Starter Roster",
        description: "Master every starter on #{teams.first.name}'s current rotation.",
        target: teams.first,
        created_by: fan1)
      FactoryBot.create(:achievement, :needs_edit,
        target: players.first,
        created_by: fan1)
    end

    if refresh || visible_pending.call(Highlight).count < 2
      unless Highlight.exists?(quest: approved_quest, achievement: approved_achievement)
        FactoryBot.create(:highlight, :pending_review,
          quest: approved_quest,
          achievement: approved_achievement,
          position: 1,
          required: true,
          created_by: fan1)
      end

      pending_linked_achievement = FactoryBot.create(:achievement, :pending_review,
        name: "Clutch Free-Throw Specialists (#{SecureRandom.hex(2)})",
        description: "Pair with Highlight below to test parent dependency vs. bulk approval.",
        target: players.last,
        created_by: fan1)
      FactoryBot.create(:highlight, :pending_review,
        quest: approved_quest,
        achievement: pending_linked_achievement,
        position: 2,
        required: false,
        created_by: fan1)
    end

    # 4. Pending Spectrums (clean, needs_edit with label typos, borderline)
    if refresh || visible_pending.call(Spectrum).count < 3
      create_unique_spectrum!(:pending_review,
        base_name: "Floor General",
        description: "How much a guard dictates tempo vs hunts their own shot.",
        low_label: "Score-First",
        high_label: "Pass-First",
        created_by: fan1)
      create_unique_spectrum!(:needs_edit, base_name: "Ball Control Precision", created_by: fan1)
      create_unique_spectrum!(:borderline, base_name: "Playoff Fraud Meter", created_by: borderline_author)
    end

    # 5. Pending Funded ShoutOuts (clean, borderline, spam, high_bid + overdue)
    if refresh || visible_pending.call(ShoutOut).count < 4
      FactoryBot.create(:funded_shout_out, :clean_praise, author: fan1, target: players[0])
      FactoryBot.create(:funded_shout_out, :borderline, author: borderline_author, target: players[1 % players.size])
      FactoryBot.create(:funded_shout_out, :spam, author: fan2, target: players[2 % players.size])
      FactoryBot.create(:funded_shout_out, :high_bid, :overdue, author: fan1, target: teams.first)
    end

    # 6. Decided tab coverage (Edited & Approved, Rejected, Hidden/Refunded)
    unless MixingBoard::Decision.where(disposition: "approve_after_edit").exists?
      FactoryBot.create(:quest, :edited_and_approved, created_by: fan1, reviewer: peer_mod)
    end
    unless Spectrum.where(moderation_status: "rejected").exists?
      create_unique_spectrum!(:rejected_by_reviewer, base_name: "Crypto Tipster Rating", created_by: fan2, reviewer: peer_mod)
    end
    unless ShoutOut.where(moderation_status: "rejected").exists?
      FactoryBot.create(:funded_shout_out, :rejected_by_reviewer, :spam, author: fan2, target: players[0], reviewer: peer_mod)
    end
    unless ShoutOut.where(moderation_status: "hidden").exists?
      FactoryBot.create(:funded_shout_out, :hidden_by_reviewer, author: fan1, target: teams.last, reviewer: peer_mod)
    end

    # 7. Approved ShoutOut with open ShoutOutReports (/moderate/reports)
    unless ShoutOutReport.open.exists?
      FactoryBot.create(:funded_shout_out, :reported,
        author: fan2,
        target: players[3 % players.size],
        message: "Best lock of the night!! Follow my Telegram channel before tip-off!!",
        reviewer: peer_mod,
        reporters: [ fan1, borderline_author ])
    end

    # 8. Universal Content Reports (/moderate/content-reports)
    defamatory_list = TierLists::List.find_or_create_by!(name: "Biggest Frauds in League History", owner: muted_fan) do |list|
      list.description = "Naming names — no mercy."
      list.privacy = :published
    end
    ensure_open_mb_report!(subject: defamatory_list, reporter: fan1, reason: "harassment",
      note: "Playbook title attacks active athletes without substance")

    approved_spectrum = Spectrum.find_by(moderation_status: "approved") ||
      create_unique_spectrum!(:approved_by_reviewer,
        base_name: "Clutch Poise",
        description: "Composure in high-leverage moments.",
        low_label: "Shaky",
        high_label: "Ice Cold",
        created_by: fan1,
        reviewer: peer_mod)
    rating_player = players.last
    spam_rating = Rating.find_by(ace: fan2, spectrum: approved_spectrum, rated: rating_player, archived: false) ||
      Rating.create!(
        ace: fan2,
        spectrum: approved_spectrum,
        rated: rating_player,
        value: 500,
        notes: "DM @vip_locks on WhatsApp for guaranteed picks!"
      )
    ensure_open_mb_report!(subject: spam_rating, reporter: fan1, reason: "spam",
      note: "Commercial solicitation hidden inside rating notes")
    ensure_open_mb_report!(subject: fan2, reporter: fan1, reason: "impersonation",
      note: "Display name mimics an official league insider account")
    ensure_open_mb_report!(subject: approved_quest, reporter: fan2, reason: "misleading",
      note: "Sample report on an approved Quest for testing Keep/Hide")

    # 9. Open Escalations: one content case + one account case (/moderate/escalations)
    unless MixingBoard::Escalation.open.where.not(subject_type: "Ace").exists?
      escalated_quest = Quest.find_by(name: "Trade Deadline Rumor Mill") ||
        FactoryBot.create(:quest, :pending_review,
          name: "Trade Deadline Rumor Mill",
          description: "Borderline sourcing claims around locker-room chemistry.",
          created_by: fan1)
      FactoryBot.create(:moderation_escalation,
        subject: escalated_quest,
        requested_by: peer_mod,
        reason: "Unverified locker-room rumor claims - needs admin call on whether to approve or reject.",
        request_key: "scenario-esc-content-#{SecureRandom.hex(4)}")
    end

    unless MixingBoard::Escalation.open.where(subject_type: "Ace").exists?
      FactoryBot.create(:moderation_escalation,
        subject: fan2,
        requested_by: peer_mod,
        reason: "Repeat promotional spam and impersonation display name - candidate for admin suspension.",
        request_key: "scenario-esc-ace-#{SecureRandom.hex(4)}")
    end

    # 10. Sanction history: Warning + active 7-day Mute on muted_fan (/moderate/aces/:id)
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

    queue = MixingBoard::Queue.page(actor: reviewer)
    puts "Seeded AthleteAce moderation scenarios for #{reviewer.email} (moderator=#{reviewer.moderator?}, admin=#{reviewer.admin?}):"
    puts "  Pending review queue (/moderate): #{queue.total} total — #{queue.counts.map { |type, count| "#{type}: #{count}" }.join(', ')}"
    puts "  Self-authored guard check URL: /moderate/Quest/#{self_quest.id}"
    puts "  Approved / Rejected / Hidden items: #{Quest.where(moderation_status: 'approved').count + Spectrum.where(moderation_status: 'approved').count} approved (sample), " \
         "#{Spectrum.where(moderation_status: 'rejected').count + ShoutOut.where(moderation_status: 'rejected').count} rejected, " \
         "#{ShoutOut.where(moderation_status: 'hidden').count} hidden"
    puts "  Open ShoutOut reports (/moderate/reports): #{ShoutOutReport.open.count}"
    puts "  Open Content reports (/moderate/content-reports): #{MixingBoard::Report.open.count}"
    puts "  Open Escalations (/moderate/escalations): #{MixingBoard::Escalation.open.count}"
    puts "  Active Mutes: #{Mute.active.count}, Warnings: #{PostingWarning.count}"
  end
end

def find_or_create_scenario_ace!(email:, username:, display_name:, moderator: false, admin: false)
  ace = Ace.find_by(email: email) || FactoryBot.create(:ace,
    email: email,
    password: "ScenarioPassword!2026",
    password_confirmation: "ScenarioPassword!2026",
    username: username,
    display_name: display_name,
    moderator: moderator,
    admin: admin)
  updates = {}
  updates[:moderator] = true if moderator && !ace.moderator?
  updates[:admin] = true if admin && !ace.admin?
  ace.update!(updates) if updates.any?
  ace
end

def create_unique_spectrum!(*traits, base_name:, **attrs)
  candidate = base_name
  if Spectrum.exists?(name: candidate)
    candidate = "#{base_name} (#{SecureRandom.hex(2)})"
  end
  FactoryBot.create(:spectrum, *traits, name: candidate, **attrs)
end

def ensure_open_mb_report!(subject:, reporter:, reason:, note:)
  return if MixingBoard::Report.open.exists?(subject: subject, reporter: reporter)

  FactoryBot.create(:moderation_report, subject: subject, reporter: reporter, reason: reason, note: note)
end
