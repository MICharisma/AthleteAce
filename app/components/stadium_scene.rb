# frozen_string_literal: true

# The stadium an ace looks around in.
class StadiumScene < ApplicationComponent
  PLACES = {
    field: "ball-football", box_office: "receipt", locker_room: "shirt-sport", seats: "users",
    utility: "bolt", concessions: "flame", booth: "speakerphone"
  }.freeze
  SKINS = %i[ascii pixels pictures].freeze

  def view_template
    render SignalChainLink::Scene.new(controller: "stadium-scene", scope: "stadium_scene", places: PLACES.keys, skins: SKINS) do |place|
      icon PLACES.fetch(place), size: 20
    end
  end
end
