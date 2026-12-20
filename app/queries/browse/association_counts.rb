# frozen_string_literal: true

class Browse::AssociationCounts
  def initialize(records)
    @ids = records.map(&:id)
    @counts = {}
  end

  def count(record, association)
    totals = @counts[association] ||= counts_for(record, association)
    totals.fetch(record.id, 0)
  end

  private

  def counts_for(record, association)
    owners = record.class.where(id: @ids).joins(association).group(:id)
    children = record.public_send(association)
    # For example, a conference can reach the same team through multiple memberships.
    return owners.distinct.count(children.klass.arel_table[:id]) if children.distinct_value

    owners.count
  end
end
