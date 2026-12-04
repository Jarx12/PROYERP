class Document < ApplicationRecord
  belongs_to :employee, optional: true
  belongs_to :user, optional: true
  has_one_attached :file

  enum :category, { contract: 0, invoice: 1, legal: 2, manual: 3 }, default: :contract
  enum :status, { draft: 0, active: 1, archived: 2 }, default: :draft
  enum :visibility, { private_access: 0, public_read: 1, public_read_write: 2 }, default: :public_read

  # Validaciones
  validates :title, :category, :status, :visibility, presence: true
  validates :file, presence: true # Hace obligatorio subir el archivo adjunto

  scope :visible_to, ->(user) {
    return none if user.nil?
    return all if user.superuser?

    where(visibility: [ visibilities[:public_read], visibilities[:public_read_write] ])
      .or(where(user_id: user.id))
  }
  scope :owned_by, ->(user) { user.present? ? where(user_id: user.id) : none }

  def owned_by?(user)
    user.present? && user_id.present? && user_id == user.id
  end

  def viewable_by?(user)
    return false if user.nil?
    return true if user.superuser? || owned_by?(user)

    public_read? || public_read_write?
  end

  def editable_by?(user)
    return false if user.nil?
    return true if user.superuser?
    return false unless user.can?("documents", :write)

    owned_by?(user) || public_read_write?
  end

  def deletable_by?(user)
    editable_by?(user)
  end

  def can_change_visibility?(user)
    return false if user.nil?
    return true if user.superuser?

    new_record? || owned_by?(user)
  end
end
