# frozen_string_literal: true

# One directory, one viewer. The picker needs every visible answer, even when
# the directory only displays sliders for a few selected spectrums.
class Ratings::Summary
  Total = Data.define(:spectrum, :count, :average) do
    def percentage
      scale = Rating::SCALE
      ((average - scale.minimum) / (scale.maximum - scale.minimum) * 100).round
    end
  end

  attr_reader :catalog

  def initialize(records, ace:, catalog:, spectrums: catalog)
    @ratings = Rating.active.where(rated: records.to_a)
    @ace = ace
    @catalog = catalog
    @spectrums = spectrums.index_by(&:id)
  end

  def scores_for(record)
    return {} unless @ace

    @scores ||= @ratings.where(ace: @ace, spectrum: @catalog)
      .pluck(:rated_id, :spectrum_id, :value).each_with_object({}) do |(id, spectrum, value), scores|
        (scores[id] ||= {})[spectrum] = value
      end
    @scores.fetch(record.id, {})
  end

  def totals_for(record)
    @totals ||= @ratings.where(spectrum_id: @spectrums.keys).group(:rated_id, :spectrum_id)
      .pluck(:rated_id, :spectrum_id, Arel.sql("COUNT(*)"), Arel.sql("AVG(value)"))
      .each_with_object({}) do |(id, spectrum, count, average), totals|
        (totals[id] ||= {})[spectrum] = Total.new(@spectrums.fetch(spectrum), count, average.to_f)
      end
    @totals.fetch(record.id, {})
  end
end
