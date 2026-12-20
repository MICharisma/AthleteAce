# frozen_string_literal: true

class HomePage < ApplicationComponent
  include Phlex::Rails::Helpers::ImageTag

  def view_template
    view_context.set_meta_tags title: copy(:title), description: copy(:description), reverse: false
    yield self
  end

  def welcome
    header(class: "home-hero") do
      div(class: "home-width") do
        div(class: "home-pitch") do
          p(class: "home-kicker") { copy(:kicker) }
          h1 do
            plain copy(:heading)
            whitespace
            em { copy(:highlight) }
          end
          p(class: "home-intro") { copy(:intro) }
          div(class: "home-actions") do
            link_to play_preview_path, class: "home-play" do
              icon "player-play", size: 19
              plain copy(:preview)
            end
            link_to browse_path, class: "home-browse" do
              plain copy(:browse)
              icon "arrow-right", size: 19
            end
          end
        end
        image_tag "athlete-lineup.webp", alt: "", width: 1402, height: 1122, class: "home-lineup", fetchpriority: "high"
      end
    end
  end

  def catalog
    nav(class: "home-catalog", aria: { label: copy(:catalog) }) do
      div(class: "home-width") do
        shortcut :players, "shirt-sport", players_path
        shortcut :teams, "shield", teams_path
        shortcut :leagues, "medal", leagues_path
        shortcut :stadiums, "building-stadium", stadiums_path
        shortcut :sports, "ball-basketball", sports_path
      end
    end
  end

  def fan_guide
    div(class: "home-guide home-width") do
      section do
        icon "target", size: 32
        h2 { copy(:practice_heading) }
        p { copy(:practice) }
        guide_link :ways_to_play, strength_path
        guide_link :playbooks, tier_lists_path
      end
      section do
        icon "speakerphone", size: 32
        h2 { copy(:feed_heading) }
        p { copy(:feed) }
        guide_link :read_feed, feed_path
        guide_link :leaders, shout_out_leaderboard_path
      end
    end
  end

  def footer_links
    footer(class: "home-footer home-width") do
      link_to t("public_pages.faq.heading"), faq_path
      link_to t("public_pages.contact.link"), contact_path
    end
  end

  private

  def copy(key)
    t "public_pages.home.#{key}"
  end

  def shortcut(label, glyph, path)
    link_to path do
      icon glyph, size: 29
      plain copy(label)
    end
  end

  def guide_link(label, path)
    link_to path do
      plain copy(label)
      icon "arrow-up-right", size: 17
    end
  end
end
