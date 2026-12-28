# == Schema Information
#
# Table name: canned_response_favorites
#
#  id                 :bigint           not null, primary key
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  canned_response_id :bigint           not null
#  user_id            :bigint           not null
#
# Indexes
#
#  index_canned_response_favorites_on_account_id          (account_id)
#  index_canned_response_favorites_on_canned_response_id  (canned_response_id)
#  index_canned_response_favorites_on_user_and_response   (user_id,canned_response_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (canned_response_id => canned_responses.id)
#  fk_rails_...  (user_id => users.id)
#
class CannedResponseFavorite < ApplicationRecord
  LIMIT = 15

  belongs_to :account
  belongs_to :user
  belongs_to :canned_response

  validates :canned_response_id, uniqueness: { scope: :user_id }
  validate :canned_response_belongs_to_account
  validate :limit_not_reached, on: :create

  # Maps each favorited canned response id to the time it was favorited
  def self.favorited_at_for(user, account)
    where(user: user, account: account).pluck(:canned_response_id, :created_at).to_h
  end

  # Favorites of responses the user can no longer use are hidden, so they do not take up the limit.
  # Responses tied to other inboxes still count.
  def self.count_for(user, account)
    accessible_ids = account.canned_responses.accessible_to(user).select(:id)
    where(user: user, account: account, canned_response_id: accessible_ids).count
  end

  private

  def canned_response_belongs_to_account
    return if canned_response.blank? || canned_response.account_id == account_id

    errors.add(:canned_response, :invalid)
  end

  def limit_not_reached
    return if user.blank? || account.blank?
    return if self.class.count_for(user, account) < LIMIT

    errors.add(:base, I18n.t('errors.canned_response_favorites.limit_reached', limit: LIMIT))
  end
end
