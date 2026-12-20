module RatingsHelper
  def rating_editor_id(rating, on_spectrum: false)
    dom_id rating, on_spectrum ? :spectrum_editor : :editor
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
