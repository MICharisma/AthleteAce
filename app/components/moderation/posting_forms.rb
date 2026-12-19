# frozen_string_literal: true

class Moderation::PostingForms < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_output_helper :hidden_field_tag
  register_value_helper :moderation_item_name

  def initialize(ace:, active_mute:, submissions:, reported_posts:)
    @ace = ace
    @active_mute = active_mute
    @submissions = submissions
    @reported_posts = reported_posts
  end

  def view_template
    div(class: "posting-action-forms") do
      warning
      @active_mute ? end_mute : start_mute
      moderator_note
    end
  end

  private

  def warning
    action_form "warn", "Warn" do |form|
      reason form, "Warning reason", "warning-reason"
      form.label :related_item, "Related submission", for: "warning-related"
      form.select :related_item, submission_options, { include_blank: "No related submission" }, id: "warning-related", class: "account-input"
      p(class: "round-caption") { "The ace can see this warning reason. It does not hide content." }
      form.submit "Record warning", class: "tool-button"
    end
  end

  def submission_options
    @submissions.map { |record| [ moderation_item_name(record), "#{record.class.name}:#{record.id}" ] }
  end

  def end_mute
    action_form "end_mute", "End mute early" do |form|
      form.hidden_field :mute_id, value: @active_mute.id
      reason form, "Reason for ending mute", "end-mute-reason"
      p(class: "round-caption") { "The ace can see this reason. The original mute remains in history." }
      form.submit "End mute", class: "tool-button"
    end
  end

  def start_mute
    description = "They can still play and read. New shout-outs and proposals are blocked until the mute ends."
    action_form "mute", "Mute from posting", description: description do |form|
      form.label :duration_hours, "Duration"
      form.select :duration_hours, Mute::DURATIONS, { selected: 168 }, class: "account-input"
      reason form, "Mute reason", "mute-reason"
      form.label :note, "Private note for moderators"
      form.text_area :note, maxlength: 2000, class: "account-input"
      form.label :hide_post_id, "Hide their live shout-out that was reported"
      form.select :hide_post_id, post_options, { include_blank: "Do not hide a post" }, class: "account-input"
      p(class: "round-caption") { "Hiding returns the full bid as wallet credit. Mute and hide succeed together." }
      form.submit "Mute from posting", class: "tool-button"
    end
  end

  def post_options
    @reported_posts.map { |post| [ "#{post.target_name}: #{post.message}", post.id ] }
  end

  def moderator_note
    action_form "note", "Add moderator note" do |form|
      form.label :body, "Internal note"
      form.text_area :body, required: true, maxlength: 2000, class: "account-input"
      p(class: "round-caption") { "Reviewers can read this note. It stays private from this ace, including if they are a reviewer." }
      form.submit "Save moderator note", class: "tool-button"
    end
  end

  def action_form(kind, title, description: nil)
    details(class: "round-panel") do
      summary(class: "profile-section-title") { title }
      p { description } if description
      form_with url: ace_profile_posting_actions_path(@ace), scope: :posting_action, class: "posting-action-form" do |form|
        hidden_field_tag :kind, kind
        form.hidden_field :request_key, value: SecureRandom.uuid unless kind == "end_mute"
        yield form
      end
    end
  end

  def reason(form, label, id)
    form.label :reason, label, for: id
    form.text_area :reason, id: id, required: true, maxlength: 2000, class: "account-input"
  end
end
