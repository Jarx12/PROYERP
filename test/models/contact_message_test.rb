require "test_helper"

class ContactMessageTest < ActiveSupport::TestCase
  test "valid contact message defaults to unread" do
    msg = ContactMessage.new(
      name: "María López",
      email: "maria@empresa.com",
      phone: "0412-555-1234",
      subject: "Solicitud de cotización",
      message: "Necesitamos enlace de fibra entre dos sedes."
    )

    assert msg.valid?
    assert msg.unread?
  end

  test "requires name, email, and message" do
    msg = ContactMessage.new
    assert_not msg.valid?
    assert msg.errors.added?(:name, :blank)
    assert msg.errors.added?(:email, :blank)
    assert msg.errors.added?(:message, :blank)
  end

  test "validates email format" do
    msg = ContactMessage.new(name: "Test", email: "correo-invalido", message: "Hola")
    assert_not msg.valid?
    assert msg.errors[:email].any?
  end
end
