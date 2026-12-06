# frozen_string_literal: true

class DatabaseBackupJob < ApplicationJob
  queue_as :default

  def perform(trigger: "scheduled")
    DatabaseBackup::Runner.new(trigger: trigger).call
  end
end
