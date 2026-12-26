class Brochure < ApplicationRecord
  MAX_FILE_SIZE = 25.megabytes

  belongs_to :uploaded_by, class_name: "User", optional: true
  has_one_attached :file

  validates :title, presence: true, length: { maximum: 120 }
  validates :description, length: { maximum: 280 }, allow_blank: true
  validate :file_must_be_valid_pdf

  class << self
    def current
      includes(:uploaded_by, file_attachment: :blob)
        .order(updated_at: :desc, id: :desc)
        .first
    end

    def available?
      current&.file&.attached? || false
    end
  end

  def file_size_bytes
    file.attached? ? file.blob.byte_size : 0
  end

  def filename
    file.attached? ? file.filename.to_s : nil
  end

  private

  def file_must_be_valid_pdf
    unless file.attached?
      errors.add(:file, "debe adjuntar un archivo PDF")
      return
    end

    blob = file.blob
    return if blob.nil?

    extension = blob.filename.extension.to_s.downcase
    if blob.content_type != "application/pdf" || extension != "pdf"
      errors.add(:file, "debe estar en formato PDF (.pdf)")
    end

    if blob.byte_size > MAX_FILE_SIZE
      errors.add(:file, "no puede superar los 25 MB")
    end
  end
end
