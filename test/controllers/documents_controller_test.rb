require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @superuser = users(:superuser)
    @owner = create_user_with_documents_permission("doc_owner_ctrl", can_write: true)
    @collaborator = create_user_with_documents_permission("doc_collab_ctrl", can_write: true)
    @reader = users(:restricted) # sólo lectura sobre documentos

    sign_in_as @superuser
    @document = documents(:one)
  end

  test "should get index" do
    get documents_url
    assert_response :success
  end

  test "should get new" do
    get new_document_url
    assert_response :success
  end

  test "should create document and assign current user and visibility" do
    sign_in_as @owner

    assert_difference("Document.count") do
      post documents_url, params: { document: {
        category: "contract",
        status: "draft",
        title: "Nuevo contrato privado",
        visibility: "private_access",
        user_id: @collaborator.id,
        file: fixture_file_upload("documento_contrato.txt", "text/plain")
      } }
    end

    created = Document.order(:id).last
    assert_redirected_to document_url(created)
    assert created.file.attached?, "el documento debe quedar con archivo adjunto"
    assert_equal @owner.id, created.user_id
    assert created.private_access?
  end

  test "should not create a document without a file" do
    assert_no_difference("Document.count") do
      post documents_url, params: { document: { category: "contract", status: "draft", title: "Sin archivo" } }
    end

    assert_response :unprocessable_content
  end

  test "should show document" do
    get document_url(@document)
    assert_response :success
  end

  test "should get edit" do
    get edit_document_url(@document)
    assert_response :success
  end

  test "should update document" do
    patch document_url(@document), params: { document: { category: @document.category, status: @document.status, title: "Contrato actualizado" } }
    assert_redirected_to document_url(@document)
    assert_equal "Contrato actualizado", @document.reload.title
  end

  test "should destroy document" do
    assert_difference("Document.count", -1) do
      delete document_url(@document)
    end

    assert_redirected_to documents_url
  end

  test "private_access document is only accessible to owner and superuser" do
    private_doc = create_document(title: "Secreto", visibility: :private_access, user: @owner)

    # Owner can view, download, edit, update
    sign_in_as @owner
    get documents_url
    assert_response :success
    assert_includes response.body, private_doc.title

    get document_url(private_doc)
    assert_response :success

    get download_document_url(private_doc)
    assert_response :success
    assert_includes response.body, "Contrato de prueba"

    get edit_document_url(private_doc)
    assert_response :success

    patch document_url(private_doc), params: { document: { title: "Secreto Editado" } }
    assert_redirected_to document_url(private_doc)
    assert_equal "Secreto Editado", private_doc.reload.title

    # Collaborator with documents:write cannot see, download, edit, update, or destroy
    sign_in_as @collaborator
    get documents_url
    assert_response :success
    assert_not_includes response.body, private_doc.title

    get document_url(private_doc)
    assert_redirected_to documents_path

    get document_url(private_doc, format: :json)
    assert_response :forbidden

    get download_document_url(private_doc)
    assert_redirected_to documents_path

    get edit_document_url(private_doc)
    assert_redirected_to documents_path

    patch document_url(private_doc), params: { document: { title: "Hackeado" } }
    assert_redirected_to documents_path
    assert_equal "Secreto Editado", private_doc.reload.title

    assert_no_difference("Document.count") do
      delete document_url(private_doc)
    end
    assert_redirected_to documents_path

    # Superuser can view, download, and destroy
    sign_in_as @superuser
    get document_url(private_doc)
    assert_response :success

    get download_document_url(private_doc)
    assert_response :success

    assert_difference("Document.count", -1) do
      delete document_url(private_doc)
    end
  end

  test "public_read document is readable by others but only editable by owner or superuser" do
    public_ro = create_document(title: "Manual Público", visibility: :public_read, user: @owner)

    sign_in_as @collaborator
    get documents_url
    assert_includes response.body, public_ro.title

    get document_url(public_ro)
    assert_response :success

    get download_document_url(public_ro, disposition: "inline")
    assert_response :success

    get edit_document_url(public_ro)
    assert_redirected_to document_url(public_ro)

    patch document_url(public_ro), params: { document: { title: "Cambio no permitido" } }
    assert_redirected_to document_url(public_ro)
    assert_equal "Manual Público", public_ro.reload.title

    assert_no_difference("Document.count") do
      delete document_url(public_ro)
    end
    assert_redirected_to document_url(public_ro)

    sign_in_as @owner
    patch document_url(public_ro), params: { document: { title: "Manual Actualizado" } }
    assert_redirected_to document_url(public_ro)
    assert_equal "Manual Actualizado", public_ro.reload.title
  end

  test "public_read_write document is editable by collaborators without changing visibility" do
    public_rw = create_document(title: "Borrador Compartido", visibility: :public_read_write, user: @owner)

    # Read-only user can view/download but not edit/delete
    sign_in_as @reader
    get document_url(public_rw)
    assert_response :success

    get download_document_url(public_rw)
    assert_response :success

    get edit_document_url(public_rw)
    assert_redirected_to dashboard_root_path

    # Collaborator with write permission can edit & update, but visibility change is ignored
    sign_in_as @collaborator
    get edit_document_url(public_rw)
    assert_response :success

    patch document_url(public_rw), params: {
      document: { title: "Borrador Colaborativo", visibility: "private_access" }
    }
    assert_redirected_to document_url(public_rw)
    public_rw.reload
    assert_equal "Borrador Colaborativo", public_rw.title
    assert public_rw.public_read_write?, "el colaborador no debe poder cambiar la visibilidad"

    assert_difference("Document.count", -1) do
      delete document_url(public_rw)
    end
    assert_redirected_to documents_url
  end

  test "index filters by visibility and scope mine" do
    own_private = create_document(title: "Mi Privado", visibility: :private_access, user: @owner)
    other_public = create_document(title: "Público Ajeno", visibility: :public_read, user: @collaborator)

    sign_in_as @owner
    get documents_url(scope: "mine")
    assert_response :success
    assert_includes response.body, own_private.title
    assert_not_includes response.body, other_public.title

    get documents_url(visibility: "public_read")
    assert_response :success
    assert_includes response.body, other_public.title
    assert_not_includes response.body, own_private.title
  end

  test "dashboard total_documents only counts documents visible to current_user" do
    own_private = create_document(title: "Privado Owner", visibility: :private_access, user: @owner)
    other_private = create_document(title: "Privado Collab", visibility: :private_access, user: @collaborator)

    assert_not_equal own_private.id, other_private.id

    sign_in_as @owner
    get dashboard_root_path
    assert_response :success

    expected_count = Document.visible_to(@owner).count
    assert_select ".dashboard-card--orange .dashboard-card__value", text: expected_count.to_s
  end

  private

  def create_user_with_documents_permission(username, can_write:)
    user = User.create!(username: username, password: "secret123", role: :staff)
    Permission.create!(user: user, module_key: "documents", can_read: true, can_write: can_write)
    user
  end

  def create_document(title:, visibility:, user:)
    doc = Document.new(
      title: title,
      category: :contract,
      status: :active,
      visibility: visibility,
      user: user
    )
    doc.file.attach(
      io: File.open(Rails.root.join("test/fixtures/files/documento_contrato.txt")),
      filename: "documento_contrato.txt",
      content_type: "text/plain"
    )
    doc.save!
    doc
  end
end
