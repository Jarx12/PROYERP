require "test_helper"

class BrochureTest < ActiveSupport::TestCase
  test "is valid with a title and PDF file" do
    brochure = build_brochure

    assert brochure.valid?, brochure.errors.full_messages.to_sentence
    assert brochure.file.attached?
    assert_equal "brochure_prueba.pdf", brochure.filename
    assert brochure.file_size_bytes.positive?
  end

  test "is invalid without a title" do
    brochure = build_brochure(title: "")

    assert_not brochure.valid?
    assert_predicate brochure.errors[:title], :any?
  end

  test "is invalid without an attached file" do
    brochure = Brochure.new(title: "Sin PDF")

    assert_not brochure.valid?
    assert_includes brochure.errors[:file], "debe adjuntar un archivo PDF"
  end

  test "is invalid with a non-PDF file" do
    brochure = Brochure.new(title: "Archivo inválido")
    brochure.file.attach(
      io: File.open(Rails.root.join("test/fixtures/files/documento_contrato.txt")),
      filename: "documento_contrato.txt",
      content_type: "text/plain"
    )

    assert_not brochure.valid?
    assert_includes brochure.errors[:file], "debe estar en formato PDF (.pdf)"
  end

  test "is invalid when PDF exceeds maximum size" do
    brochure = build_brochure
    brochure.file.blob.byte_size = Brochure::MAX_FILE_SIZE + 1

    assert_not brochure.valid?
    assert_includes brochure.errors[:file], "no puede superar los 25 MB"
  end

  test "current and available? reflect published brochure" do
    assert_nil Brochure.current
    assert_not Brochure.available?

    brochure = build_brochure
    brochure.save!

    assert_equal brochure, Brochure.current
    assert Brochure.available?
  end

  private

  def build_brochure(attributes = {})
    brochure = Brochure.new({ title: "Brochure Corporativo" }.merge(attributes))
    brochure.file.attach(
      io: File.open(Rails.root.join("test/fixtures/files/brochure_prueba.pdf")),
      filename: "brochure_prueba.pdf",
      content_type: "application/pdf"
    )
    brochure
  end
end
