class RatingsController < ApplicationController
  before_action :authenticate_ace!, except: :for_spectrums
  before_action :set_rating, only: [:show, :edit, :update, :destroy]
  before_action :set_rated, only: [:new, :create, :for_spectrums, :dimension, :suggest_dimensions]
  before_action :authorize_rating, only: [:edit, :update, :destroy]

  def index
    @ratings = if params[:spectrum_id].present?
      Spectrum.visible_to(current_ace).find(params[:spectrum_id]).ratings.active.includes(:ace, :rated).order(created_at: :desc)
    else
      current_ace.ratings.visible_to(current_ace).includes(:ace, :spectrum, :rated).order(created_at: :desc)
    end
  end

  def show
    render html: helpers.turbo_frame_tag(turbo_frame_request_id) if history_editor?
  end

  def new
    if params[:spectrum_id].present?
      @spectrum = Spectrum.visible_to(current_ace).find(params[:spectrum_id])
      @rating = current_ace.ratings.active.find_or_initialize_by(rated: @rated, spectrum: @spectrum)
    else
      @rating = Rating.new(rated: @rated)
      @spectrums = Spectrum.visible_to(current_ace)
    end
  end

  def edit
    @spectrum = @rating.spectrum
    render_history_editor if history_editor?
  end

  def create
    require_posting_access! if rating_attributes[:notes].present?
    @rating = RatingService.replace(ace: current_ace, rated: @rated, **rating_attributes)

    respond_to do |format|
      format.html { redirect_to after_rating_path }
      format.json { render json: { success: true, rating: @rating }, status: :created }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(helpers.rating_row_id(@rated, @rating.spectrum),
          Ratings::Sliders.new(@rated, [ @rating.spectrum ], saved: true))
      end
      format.js { head :ok }
    end
  rescue ActiveRecord::RecordInvalid => e
    @rating = e.record
    respond_to do |format|
      format.html do
        @spectrum = Spectrum.visible_to(current_ace).find_by(id: @rating.spectrum_id)
        @spectrums = Spectrum.visible_to(current_ace) unless @spectrum
        render :new, status: :unprocessable_content
      end
      format.json { render json: { success: false, errors: @rating.errors.full_messages }, status: :unprocessable_content }
      format.turbo_stream { head :unprocessable_content }
      format.js { head :unprocessable_content }
    end
  end

  def update
    original = @rating
    @rated = original.rated
    @rated_type = original.rated_type.underscore
    attrs = rating_attributes
    require_posting_access! if attrs[:notes].present? && attrs[:notes] != original.notes
    @rating = RatingService.replace(ace: current_ace, rated: @rated, **attrs.merge(spectrum_id: original.spectrum_id))

    return refresh_history(original) if history_editor?(original)

    redirect_to after_rating_path
  rescue ActiveRecord::RecordInvalid => e
    @rating = original
    @rating.assign_attributes(rating_attributes.except(:spectrum_id))
    @rating.errors.merge!(e.record.errors)
    @spectrum = @rating.spectrum
    return render_history_editor(status: :unprocessable_content) if history_editor?

    render :edit, status: :unprocessable_content
  end

  def destroy
    @rating.destroy
    if history_editor?
      render turbo_stream: [
        turbo_stream.remove(@rating),
        turbo_stream.update("rating-history-status", t(".success"))
      ]
    else
      redirect_to ratings_url, notice: t(".success")
    end
  end

  def for_spectrums
    spectrum_ids = params[:spectrum_ids].presence || []
    spectrum_ids = spectrum_ids.split(',') if spectrum_ids.is_a?(String)
    spectrum_ids = Array(spectrum_ids).map(&:to_s).select { |id| id.match?(ApplicationRecord::UUID_FORMAT) }
    spectrums = Spectrum.visible_to(current_ace).where(id: spectrum_ids)

    respond_to do |format|
      format.json { render json: { ratings: scores_on(spectrums) } }
      format.turbo_stream do
        render turbo_stream: turbo_stream.update(helpers.rating_rows_id(@rated),
          Ratings::Sliders.new(@rated, spectrums.order(:name)))
      end
    end
  end

  def suggest_dimensions
    response.headers["Cache-Control"] = "no-store"
    render json: RatingDimensions.new(ace: current_ace, rated: @rated).suggestions
  end

  def dimension
    spectrum = Spectrum.visible_to(current_ace).find(params[:spectrum_id])
    render turbo_stream: turbo_stream.append(helpers.rating_rows_id(@rated),
      Ratings::Sliders.new(@rated, [ spectrum ]))
  end

  private
    def history_editor?(rating = @rating)
      turbo_frame_request? && (turbo_frame_request_id == helpers.rating_editor_id(rating) || spectrum_editor?(rating))
    end

    def spectrum_editor?(rating)
      turbo_frame_request_id == helpers.rating_editor_id(rating, on_spectrum: true)
    end

    def render_history_editor(status: :ok)
      render Ratings::ScoreForm.new(@rating, @spectrum, cancel: rating_path(@rating), frame: turbo_frame_request_id),
        status: status
    end

    def refresh_history(original)
      on_spectrum = spectrum_editor?(original)
      entry = Ratings::HistoryEntry.new(@rating, on_spectrum: on_spectrum, saved: true)
      changes = [ turbo_stream.update("rating-history-status", t(".saved")) ]
      # The spectrum keeps past scores. My ratings only shows the current one.
      if on_spectrum && original != @rating
        changes << turbo_stream.replace(original, Ratings::HistoryEntry.new(original.reload, on_spectrum: true))
        changes << turbo_stream.prepend("rating-history-items", entry)
      else
        changes << turbo_stream.replace(original, entry)
      end
      render turbo_stream: changes
    end

    def scores_on(spectrums)
      return {} unless current_ace

      current_ace.ratings.active.where(rated: @rated, spectrum: spectrums).includes(:spectrum).to_h do |rating|
        score = { id: rating.id, value: rating.value, spectrum_id: rating.spectrum_id, spectrum_name: rating.spectrum.name }
        [ rating.spectrum_id, score ]
      end
    end

    def set_rating
      @rating = Rating.where(spectrum: Spectrum.visible_to(current_ace)).find(params[:id])
    end
    
    def set_rated
      target_param = find_rated_param
      
      if target_param
        model_name, id = target_param
        model_class = model_name.classify.constantize
        @rated = model_class.find(id)
        @rated_type = model_name.singularize
      else
        redirect_to root_path, alert: 'Invalid rated for rating.'
      end
    end
    
    def find_rated_param
      Rails.application.config.ratable_models.each do |model_name|
        param_name = "#{model_name.underscore}_id"
        return [model_name.underscore, params[param_name]] if params[param_name].present?
      end
      nil
    end
    
    def rating_params
      params.require(:rating).permit(:spectrum_id, :value, :notes)
    end

    def rating_attributes
      rating_params.to_h.symbolize_keys.slice(:spectrum_id, :value, :notes)
    end
    
    def authorize_rating
      unless @rating.ace == current_ace
        redirect_to ratings_path, alert: "You can only modify your own ratings."
      end
    end
    
    def after_rating_path
      if @rated && @rated_type && Rails.application.config.ratable_models_hash[@rated_type.classify]
        send("#{@rated_type}_path", @rated)
      else
        ratings_path
      end
    end
end
