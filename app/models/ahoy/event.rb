# frozen_string_literal: true

class Ahoy::Event < ApplicationRecord
  include Ahoy::QueryMethods

  self.table_name = "ahoy_events"

  belongs_to :visit
  belongs_to :user, class_name: "Ace", optional: true

  extend InEarMonitor::AhoyEvents

  # Browser event names are untrusted, even when they match a real accomplishment.
  after_create do
    InEarMonitor::Outbox.record(user, "ahoy_event", attributes.slice("id", "name", "time", "visit_id", "properties")) if user_id
  end
end
