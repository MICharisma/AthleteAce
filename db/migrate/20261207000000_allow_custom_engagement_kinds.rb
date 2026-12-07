# frozen_string_literal: true

class AllowCustomEngagementKinds < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :engagements, "kind ~ '^[a-z][a-z0-9_]*$'", name: "engagements_kind_has_valid_format"
    remove_check_constraint :engagements, "kind IN ('bookmark', 'favorite', 'follow', 'hide')", name: "engagements_kind_is_known"
  end
end
