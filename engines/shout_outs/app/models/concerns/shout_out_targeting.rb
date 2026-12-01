module ShoutOutTargeting
  extend ActiveSupport::Concern

  def targets
    target_links.reject(&:marked_for_destruction?).map(&:target)
  end

  def targets=(records)
    records = records.uniq
    return if targets == records

    target_links.each(&:mark_for_destruction)
    records.each_with_index { |record, position| target_links.build(target: record, position: position) }
    self.updated_at = Time.current if persisted?
  end

  def target
    targets.first
  end

  def target=(record)
    self.targets = Array(record)
  end

  def targets_available?
    links = target_links.reject(&:marked_for_destruction?)
    links.any? && links.all? { |link| link.handler&.available? }
  end
end
