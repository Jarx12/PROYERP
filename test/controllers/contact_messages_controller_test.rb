require "test_helper"

class ContactMessagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @superuser = users(:superuser)
    @reader = create_user_with_permission("msg_reader", can_write: false)
    @writer = create_user_with_permission("msg_writer", can_write: true)
    @no_access = users(:restricted) # sólo tiene documentos:read
    @message = ContactMessage.create!(
      name: "Carlos Méndez",
      email: "carlos@cliente.com",
      phone: "0414-111-2233",
      subject: "Solicitud de cotización",
      message: "Requerimos cotización de radioenlace."
    )
  end

  test "unauthenticated visitor can submit contactanos form" do
    assert_difference("ContactMessage.count", 1) do
      post contact_messages_path, params: {
        contact_message: {
          name: "Ana Rojas",
          email: "ana@empresa.com",
          phone: "0412-999-8877",
          subject: "Consulta general",
          message: "Quisiera información sobre fibra óptica.",
          status: "archived"
        }
      }
    end

    created = ContactMessage.order(:id).last
    assert_redirected_to contactanos_path
    assert created.unread?, "el formulario público no debe poder forzar status"
    assert_equal "Ana Rojas", created.name
  end

  test "invalid submission renders contactanos with public layout and 422" do
    assert_no_difference("ContactMessage.count") do
      post contact_messages_path, params: {
        contact_message: { name: "", email: "invalido", message: "" }
      }
    end

    assert_response :unprocessable_content
    assert_select "body.public-body", 1
    assert_select ".form-alert--danger", 1
  end

  test "unauthenticated access to inbox is redirected to login" do
    get contact_messages_path
    assert_redirected_to login_path

    get contact_message_path(@message)
    assert_redirected_to login_path
  end

  test "user without contact_messages permission cannot access inbox" do
    sign_in_as @no_access

    get contact_messages_path
    assert_redirected_to dashboard_root_path

    get contact_message_path(@message)
    assert_redirected_to dashboard_root_path
  end

  test "user with read-only permission can view inbox and message without mutating status" do
    sign_in_as @reader

    get contact_messages_path
    assert_response :success
    assert_includes response.body, @message.name

    get contact_message_path(@message)
    assert_response :success
    assert @message.reload.unread?, "un usuario sólo lectura no debe cambiar el estado"

    patch contact_message_path(@message), params: { contact_message: { status: "archived" } }
    assert_redirected_to dashboard_root_path
    assert @message.reload.unread?

    assert_no_difference("ContactMessage.count") do
      delete contact_message_path(@message)
    end
    assert_redirected_to dashboard_root_path
  end

  test "user with write permission and superuser can read, mark read, archive, and delete" do
    sign_in_as @writer

    get contact_messages_path
    assert_response :success
    assert_includes response.body, @message.name

    get contact_message_path(@message)
    assert_response :success
    assert @message.reload.read?, "al abrir un mensaje sin leer con permiso de escritura se marca como leído"

    patch contact_message_path(@message), params: { contact_message: { status: "archived" } }
    assert_redirected_to contact_message_path(@message)
    assert @message.reload.archived?

    sign_in_as @superuser
    assert_difference("ContactMessage.count", -1) do
      delete contact_message_path(@message)
    end
    assert_redirected_to contact_messages_path
  end

  private

  def create_user_with_permission(username, can_write:)
    user = User.create!(username: username, password: "secret123", role: :staff)
    Permission.create!(user: user, module_key: "contact_messages", can_read: true, can_write: can_write)
    user
  end
end
