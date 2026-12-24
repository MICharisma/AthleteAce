# frozen_string_literal: true

# The stadium an ace looks around in.
class StadiumScene < ApplicationComponent
  PLACES = {
    field: "ball-football", box_office: "receipt", locker_room: "shirt-sport", seats: "users",
    utility: "bolt", concessions: "flame", booth: "speakerphone"
  }.freeze
  SKINS = %i[ascii pixels pictures].freeze

  def view_template
    render SignalChainLink::Scene.new(controller: "stadium-scene", scope: "stadium_scene", places: PLACES.keys, skins: SKINS, links:) do |place|
      icon PLACES.fetch(place), size: 20
    end
  end

  private

  # What each page's link looks like in the stadium is in stadium/stadium.js.
  def links
    {
      field: { play: strength_path, games: new_game_round_path, leaders: shout_out_leaderboard_path },
      box_office: {
        quests: quests_path(side: "play"), wallet: wallet_path, saved: engagements.engagements_path,
        ratings: ratings_path, shared_space: shared_space_path
      },
      locker_room: { profile: profile_path, players: players_path(side: "feed"), playbooks: tier_lists_path },
      seats: { teams: teams_path(side: "feed"), leaders: shout_out_leaderboard_path },
      utility: { settings: edit_ace_registration_path, **staff_links },
      concessions: { browse: browse_path(side: "play") },
      booth: { shout_out: new_shout_out_draft_path, latest: feed_path, history: strength_game_attempts_path }
    }
  end

  def staff_links
    { "mod" => { moderate: moderation_path }, "admin" => { admin: admin_path } }
      .slice(*view_context.available_sides).values.reduce({}, :merge)
  end
end
