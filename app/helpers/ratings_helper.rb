module RatingsHelper
  def ratings_count_display(record)
    if record.ratings.visible_to(current_ace).any?
      tag.div class: "record-stats-count" do
        tag.span pluralize(record.ratings.visible_to(current_ace).count, "rating"), class: "record-stats-count-value"
      end
    end
  end
  
  def ratings_details_display(record)
    return unless record.ratings.visible_to(current_ace).any?
    
    content = "".html_safe
    record.ratings.visible_to(current_ace).group(:spectrum_id).count.first(3).each do |spectrum_id, count|
      spectrum = Spectrum.visible_to(current_ace).find(spectrum_id)
      content += tag.div class: "record-stats-detail" do
        "#{spectrum.name}: #{record.normalized_average_rating_on(spectrum)&.*(100)&.round || 'N/A'}%"
      end
    end
    
    content
  end
  
  def empty_ratings_display
    tag.div "No ratings yet", class: "record-stats-empty"
  end
  
  def ratings_stats_display(record)
    if record.ratings.visible_to(current_ace).any?
      ratings_count_display(record) + ratings_details_display(record)
    else
      empty_ratings_display
    end
  end
  
  def rating_rows_id record
    dom_id record, :rating_rows
  end

  def rating_row_id record, spectrum
    dom_id record, "rating_spectrum_#{spectrum.id}"
  end

  def formatted_rating value
    value.nil? ? "Not rated" : number_with_delimiter(value.round)
  end
end
