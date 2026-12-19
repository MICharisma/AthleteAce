# frozen_string_literal: true

class Moderation::PostingHistory < ApplicationComponent
  register_output_helper :ace_identity
  register_value_helper :l

  def initialize(audience: :account)
    @audience = audience
  end

  def view_template
    yield self
  end

  def warnings(records, pagy)
    h2(class: "profile-section-title") { "Warnings" }
    empty = account? ? "No posting warnings." : "No warnings."
    render Moderation::HistoryList.new(records, empty: empty, pagy: pagy) do |warning|
      p { warning.reason }
      p { warning.subject_name } unless account?
      p(class: "round-caption") do
        account? ? plain(warning.subject_name.to_s) : reviewer(warning.moderator)
        plain " · #{l warning.created_at, format: :long}"
      end
    end
  end

  def mutes(records, pagy)
    h2(class: "profile-section-title") { account? ? "Posting mutes" : "Mutes" }
    empty = account? ? "No posting mutes." : "No mutes."
    render Moderation::HistoryList.new(records, empty: empty, pagy: pagy) do |mute|
      p(class: "eyebrow") { mute.active? ? "Active" : mute.ended_at? ? "Ended early" : "Expired" }
      p { mute.reason }
      mute_duration mute
      p { "Moderator note: #{mute.note.presence || 'None'}" } if @audience == :reviewer
      early_release mute if mute.ended_at?
    end
  end

  private

  def account?
    @audience == :account
  end

  def mute_duration(mute)
    p(class: "round-caption") do
      if account?
        plain "From #{l mute.starts_at, format: :long} until "
      else
        reviewer mute.moderator
        plain " · Until "
      end
      plain "#{l mute.ends_at, format: :long} UTC"
    end
  end

  def early_release(mute)
    p { "Ended #{l mute.ended_at, format: :long} UTC · #{mute.end_reason}" }
    p(class: "round-caption") { reviewer mute.ended_by } unless account?
  end

  def reviewer(ace)
    ace ? ace_identity(ace) : plain("Deleted reviewer")
  end
end
