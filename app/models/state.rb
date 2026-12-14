class State < ApplicationRecord
  include AdoptsMainCharacterCode

  belongs_to :country
  has_many :cities
  has_many :players, through: :cities
  has_many :stadiums, through: :cities
  has_many :teams, through: :cities
  has_many :memberships, through: :teams
  has_many :divisions, through: :memberships
  has_many :conferences, through: :memberships
  has_many :leagues, -> { distinct }, through: :teams
  has_many :sports, through: :leagues
  has_many :campaigns, through: :teams
  has_many :contests, through: :teams
  has_many :contracts, through: :teams
  has_many :activations, through: :contracts

  def self.ransackable_attributes auth_object = nil
    column_names
  end
  
  def self.ransackable_associations auth_object = nil
    reflect_on_all_associations.map { |a| a.name.to_s }
  end
end
