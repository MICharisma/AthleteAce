class Stadium < ApplicationRecord
  belongs_to :city
  has_many :teams
  has_many :players, through: :teams
  has_many :memberships, through: :teams
  has_many :divisions, through: :memberships
  has_many :conferences, through: :memberships
  has_many :leagues, -> { distinct }, through: :teams
  has_many :sports, -> { distinct }, through: :leagues
  has_many :seasons, through: :leagues
  has_many :campaigns, through: :teams
  has_many :contracts, through: :teams
  has_many :contests, through: :teams
  has_many :hosted_contests, class_name: "Contest", dependent: :restrict_with_error
  has_many :activations, through: :contracts

  delegate :state, :country, to: :city
  
  def self.ransackable_attributes(auth_object = nil)
    column_names
  end
  
  def self.ransackable_associations(auth_object = nil)
    reflect_on_all_associations.map { |a| a.name.to_s }
  end
end
