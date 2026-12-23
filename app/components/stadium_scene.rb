# frozen_string_literal: true

# The stadium an ace looks around in. The canvas is decorative: every location
# is also a button, so the scene works by keyboard and without WebGL.
class StadiumScene < ApplicationComponent
  PLACES = {
    field: "ball-football", box_office: "receipt", locker_room: "shirt-sport", seats: "users",
    utility: "bolt", concessions: "flame", booth: "speakerphone"
  }.freeze
  SKINS = %i[ascii pixels pictures].freeze

  def view_template
    section(class: "stadium-scene", tabindex: 0, aria: { label: copy(:label) }, data: controls) do
      canvas(aria: { hidden: true }, data: { stadium_scene_target: "canvas", action: gestures })
      markers
      div(class: "scene-heading") do
        p(class: "eyebrow") { copy(:here) }
        h1(aria: { live: "polite" }, data: { stadium_scene_target: "name" }) { place_name(:field) }
        p(class: "scene-hint") { copy(:hint) }
        p(class: "scene-fallback") { copy(:fallback) }
      end
      skin_choices if SKINS.many?
      places
    end
  end

  private

  def copy(key) = t("stadium_scene.#{key}")
  def place_name(place) = copy("places.#{place}")

  def controls
    {
      controller: "stadium-scene", stadium_scene_place_value: "field", stadium_scene_skin_value: SKINS.first,
      action: %w[left right up down].map { |key| "keydown.#{key}->stadium-scene#turn:prevent" }.join(" ")
    }
  end

  def gestures
    %w[
      pointerdown->stadium-scene#grab pointermove->stadium-scene#drag pointerup->stadium-scene#release
      pointercancel->stadium-scene#release pointerleave->stadium-scene#rest
    ].join(" ")
  end

  def markers
    div(class: "scene-markers", aria: { hidden: true }) do
      PLACES.each_key do |place|
        button(type: "button", tabindex: -1, hidden: true, class: "scene-marker", data: {
          place: place.to_s, stadium_scene_target: "marker",
          action: "stadium-scene#go pointerenter->stadium-scene#point pointerleave->stadium-scene#rest"
        }) { place_name(place) }
      end
    end
  end

  def places
    nav(class: "scene-places", aria: { label: copy(:places_label) }) do
      PLACES.each do |place, glyph|
        button(type: "button", data: {
          place: place.to_s, stadium_scene_target: "place",
          action: "stadium-scene#go focus->stadium-scene#face blur->stadium-scene#rest pointerenter->stadium-scene#point pointerleave->stadium-scene#rest"
        }) do
          icon glyph, size: 20
          span { place_name(place) }
        end
      end
    end
  end

  def skin_choices
    div(class: "scene-skins", role: "group", aria: { label: copy(:skins_label) }) do
      SKINS.each do |skin|
        button(type: "button", value: skin, aria: { pressed: (skin == SKINS.first).to_s },
          data: { stadium_scene_target: "skin", action: "stadium-scene#wear" }) { copy("skins.#{skin}") }
      end
    end
  end
end
