# frozen_string_literal: true

require "set"

module DatabaseBackup
  # Plans Grandfather-Father-Son (GFS) retention over UTC-timestamped .dump keys.
  module Retention
    TIMESTAMP_PATTERN = /_(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})(\d{2})Z\.dump\z/

    module_function

    def parse_timestamp(key)
      match = key.to_s.match(TIMESTAMP_PATTERN)
      return nil unless match

      parts = match.captures.map(&:to_i)
      Time.utc(*parts)
    rescue ArgumentError
      nil
    end

    def plan(objects, daily: 7, weekly: 4, monthly: 6, protect_keys: [])
      parsed = objects.filter_map do |entry|
        key = entry.is_a?(Hash) ? (entry[:key] || entry["key"]) : entry.key
        timestamp = parse_timestamp(key)
        next unless timestamp

        { key: key, timestamp: timestamp }
      end

      sorted = parsed.sort_by { |item| [ -item[:timestamp].to_i, item[:key] ] }
      protected_set = protect_keys.compact.to_set

      keep_set = Set.new
      keep_set.merge(select_period_keys(sorted, daily) { |ts| ts.strftime("%Y-%m-%d") })
      keep_set.merge(select_period_keys(sorted, weekly) { |ts| ts.strftime("%G-W%V") })
      keep_set.merge(select_period_keys(sorted, monthly) { |ts| ts.strftime("%Y-%m") })
      keep_set.merge(sorted.map { |item| item[:key] }.select { |key| protected_set.include?(key) })

      keep_keys = []
      delete_keys = []
      sorted.each do |item|
        key = item[:key]
        if keep_set.include?(key)
          keep_keys << key
        else
          delete_keys << key
        end
      end

      { keep: keep_keys, delete: delete_keys }
    end

    def select_period_keys(sorted, limit)
      return [] if limit <= 0

      seen_periods = Set.new
      selected = []

      sorted.each do |item|
        period = yield(item[:timestamp])
        next if seen_periods.include?(period)

        seen_periods.add(period)
        selected << item[:key]
        break if seen_periods.size >= limit
      end

      selected
    end
  end
end
