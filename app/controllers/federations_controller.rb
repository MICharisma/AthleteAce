class FederationsController < ApplicationController
  before_action :set_federation, only: %i[ show ]

  def index
    @federations = Federation.all
  end

  def show
  end

  private
    def set_federation
      @federation = Federation.find(params.expect(:id))
    end
end
