class RizzBackchannelLogoutEvent < ApplicationRecord
  validates :jti, :rizz_sub, :rizz_epoch, :processed_at, presence: true
end
