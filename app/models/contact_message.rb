class ContactMessage < ApplicationRecord
  enum :status, { unread: 0, read: 1, archived: 2 }, default: :unread

  validates :name, :email, :message, :status, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }

  scope :recent, -> { order(created_at: :desc) }
end
