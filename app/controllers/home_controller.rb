class HomeController < ApplicationController
  skip_after_action :store_browsing_location, only: :index

  def index
    render :stadium if ace_signed_in?
  end

  def faq = render :faq
  def contact = render :contact
  def payment_terms = render :payment_terms
end
