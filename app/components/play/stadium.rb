# frozen_string_literal: true

class Play::Stadium < ApplicationComponent
  include Phlex::Rails::Helpers::ImageTag

  def initialize(ace)
    @ace = ace
  end

  def view_template
    header(class: "play-launch play-stadium") do
      div(class: "stadium-pitch") do
        p(class: "eyebrow") { t("play_home.welcome", name: @ace.public_name) }
        h1 do
          plain t("play_home.heading")
          whitespace
          em { t("play_home.emphasis") }
        end
        round_actions
      end
      floodlights
    end
  end

  private

  def round_actions
    div(class: "stadium-actions") do
      button_to play_quick_path, class: "game-button" do
        icon "player-play", size: 19
        plain t("play_home.quick_round")
      end
      link_to t("play_home.pick_game"), new_game_round_path, class: "tool-link"
    end
  end

  def floodlights
    div(class: "stadium-art", data: { controller: "light-study", light_study_height_value: 24 }) do
      canvas(width: 128, height: 128, aria: { hidden: "true" })
      image_tag "stadium.svg", alt: "", width: 1440, height: 720, fetchpriority: "high"
      input(type: "range", min: 0, max: 100, value: 50, hidden: true, aria: { label: t("play_home.floodlight") })
    end
  end
end
