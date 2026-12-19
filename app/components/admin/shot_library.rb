# frozen_string_literal: true

class Admin::ShotLibrary < Admin::Page
  include Phlex::Rails::Helpers::FormWith
  include Phlex::Rails::Helpers::ImageTag

  def initialize(shot)
    @shot = shot
  end

  def toolbar(title, label, path)
    heading title do |header|
      header.actions("page-actions") { link_to label, path, class: "tool-link" }
    end
  end

  def upload
    tags_form t("admin.shots.index.tags"), t("admin.shots.index.upload") do |form|
      form.label :image, t("admin.shots.index.image")
      form.file_field :image, required: true, accept: Shot::IMAGE_TYPES.join(",")
    end
  end

  def filters(tag, unassigned:)
    form_with url: admin_shots_path, method: :get, class: "people-filters" do |form|
      form.label :tag, t("admin.shots.index.tag")
      form.search_field :tag, value: tag, class: "account-input"
      form.check_box :unassigned, checked: unassigned
      form.label :unassigned, t("admin.shots.index.unassigned")
      form.submit t("admin.shots.index.filter"), class: "tool-button"
    end
  end

  def gallery(shots, pagy)
    div(class: "shot-library") do
      shots.each do |shot|
        link_to edit_admin_shot_path(shot), class: "round-panel" do
          image_tag shot.url, alt: t("admin.shots.index.edit_shot"), loading: "lazy"
          span { shot.tags.join(", ") } if shot.tags.any?
        end
      end
    end
    pagination pagy
  end

  def preview
    div(class: "shot-preview") { image_tag @shot.url, alt: t("admin.shots.edit.image") }
  end

  def edit_tags
    tags_form t("admin.shots.edit.tags"), t("admin.shots.edit.save_tags")
  end

  def tagged_players(captures)
    h2(class: "profile-section-title") { t("admin.shots.edit.players") }
    p(class: "round-caption") { t("admin.shots.edit.weight_hint") }
    captures.each { |capture| tagged_player(capture) }
  end

  def player_search(query, players)
    form_with url: edit_admin_shot_path(@shot), method: :get, class: "people-filters" do |form|
      form.label :q, t("admin.shots.edit.find_player")
      form.search_field :q, value: query, class: "account-input"
      form.submit t("admin.shots.edit.search"), class: "tool-button"
    end
    if players.any?
      add_player players
    elsif query.present?
      p { t("admin.shots.edit.no_players") }
    end
  end

  private

  def tags_form(label, submit)
    form_with model: [ :admin, @shot ], class: "round-panel" do |form|
      p(role: "alert") { @shot.errors.full_messages.to_sentence } if @shot.errors.any?
      yield form if block_given?
      form.label :tags, label
      form.text_field :tags, value: @shot.tags.join(", "), class: "account-input"
      form.submit submit, class: "tool-button"
    end
  end

  def tagged_player(capture)
    div(class: "round-panel") do
      link_to capture.player.display_name, player_path(capture.player)
      form_with model: [ :admin, @shot, capture ], namespace: capture.id do |form|
        weight_fields form, t("admin.shots.edit.save_weight")
      end
      button_to t("admin.shots.edit.remove"), admin_shot_capture_path(@shot, capture), method: :delete, class: "tool-button"
    end
  end

  def add_player(players)
    form_with model: [ :admin, @shot, Capture.new ], class: "round-panel" do |form|
      form.label :player_id, t("admin.shots.edit.player")
      form.collection_select :player_id, players, :id, ->(player) { "#{player.display_name} (#{player.entity_code})" }, {}, class: "account-input"
      weight_fields form, t("admin.shots.edit.add_player")
    end
  end

  def weight_fields(form, submit)
    form.label :weight, t("admin.shots.edit.weight")
    form.number_field :weight, min: 0, required: true, class: "account-input"
    form.submit submit, class: "tool-button"
  end
end
