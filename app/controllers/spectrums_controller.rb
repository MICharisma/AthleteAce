class SpectrumsController < ApplicationController
  before_action :authenticate_ace!, except: [:index, :show]
  before_action :require_posting_access!, only: %i[new create]
  before_action :require_admin!, only: [:edit, :update, :destroy]
  before_action :set_spectrum, only: [:show, :edit, :update, :destroy]

  def index
    @spectrums = Spectrum.visible_to(current_ace).order(:name)
  end

  def show
  end

  def new
    @spectrum = Spectrum.new
  end

  def edit
  end

  def create
    @spectrum = Spectrum.new(spectrum_params)
    @spectrum.created_by = current_ace

    if @spectrum.save
      redirect_to @spectrum, notice: 'Spectrum was successfully created.'
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @spectrum.moderation_editor = current_ace
    if @spectrum.update(spectrum_params)
      redirect_to @spectrum, notice: 'Spectrum was successfully updated.'
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @spectrum.destroy
    redirect_to spectrums_url, notice: 'Spectrum was successfully destroyed.'
  end

  private
    def set_spectrum
      @spectrum = Spectrum.visible_to(current_ace).find(params[:id])
    end

    def spectrum_params
      params.require(:spectrum).permit(:name, :description, :low_label, :high_label)
    end
end
