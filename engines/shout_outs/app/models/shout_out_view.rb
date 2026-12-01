class ShoutOutView < ApplicationRecord
  belongs_to :shout_out

  # A view counts once per visitor per post per day. An author's own visits don't count.
  def self.record!(posts, visitor_token:, viewer:)
    ids = posts.reject { |post| viewer && post.created_by_id == viewer.id }.map(&:id)
    return if ids.empty?

    now = Time.current
    rows = ids.map { |id| { shout_out_id: id, visitor_token: visitor_token, viewed_on: now.to_date, created_at: now } }
    transaction do
      counted = insert_all(rows, unique_by: :index_shout_out_views_once_per_visitor_per_day, returning: :shout_out_id).rows.flatten
      ShoutOut.where(id: counted).update_all("views_count = views_count + 1") if counted.any?
    end
  end
end
