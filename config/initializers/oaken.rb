# frozen_string_literal: true

if defined?(Oaken)
  Rails.application.config.after_initialize do
    oaken_path = Rails.root.join("db/oaken").to_s
    Oaken.loader.lookup_paths.replace([ oaken_path ])
  end
end
