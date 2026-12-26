require "test_helper"

class BrochuresControllerTest < ActionDispatch::IntegrationTest
  setup do
    @superuser = users(:superuser)
    @settings_reader = create_user_with_settings_permission("brochure_reader", can_write: false)
    @settings_writer = create_user_with_settings_permission("brochure_writer", can_write: true)
    @no_access = users(:restricted)
  end

  test "unauthenticated visitor cannot mutate brochure" do
    assert_no_difference("Brochure.count") do
      post brochure_path, params: { brochure: { title: "Bloqueado", file: pdf_upload } }
    end
    assert_redirected_to login_path

    patch brochure_path, params: { brochure: { title: "Bloqueado" } }
    assert_redirected_to login_path

    delete brochure_path
    assert_redirected_to login_path
  end

  test "user without settings permission cannot mutate brochure" do
    sign_in_as @no_access

    assert_no_difference("Brochure.count") do
      post brochure_path, params: { brochure: { title: "Bloqueado", file: pdf_upload } }
    end
    assert_redirected_to dashboard_root_path

    delete brochure_path
    assert_redirected_to dashboard_root_path
  end

  test "user with settings read-only sees brochure tab without mutation controls" do
    brochure = create_brochure
    sign_in_as @settings_reader

    get settings_path(tab: "tab-brochure")
    assert_response :success
    assert_select "#tab-brochure", 1
    assert_select "#tab-brochure a[href=?]", brochure_path
    assert_select "#tab-brochure a[href=?]", download_brochure_path
    assert_select "#tab-brochure form[action=?]", brochure_path, count: 0
    assert_includes response.body, brochure.title

    patch brochure_path, params: { brochure: { title: "Intento inválido" } }
    assert_redirected_to dashboard_root_path
    assert_equal brochure.title, brochure.reload.title

    assert_no_difference("Brochure.count") do
      delete brochure_path
    end
    assert_redirected_to dashboard_root_path
  end

  test "settings writer can upload, edit metadata without losing PDF, replace PDF, and delete" do
    sign_in_as @settings_writer

    assert_difference("Brochure.count", 1) do
      post brochure_path, params: {
        brochure: {
          title: "Brochure 2026",
          description: "Resumen de servicios",
          file: pdf_upload
        }
      }
    end
    assert_redirected_to settings_path(tab: "tab-brochure")

    brochure = Brochure.current
    assert_equal "Brochure 2026", brochure.title
    assert_equal "Resumen de servicios", brochure.description
    assert_equal @settings_writer.id, brochure.uploaded_by_id
    assert brochure.file.attached?

    original_blob_id = brochure.file.blob.id

    patch brochure_path, params: {
      brochure: {
        title: "Brochure Corporativo Actualizado",
        description: "Nueva descripción",
        file: ""
      }
    }
    assert_redirected_to settings_path(tab: "tab-brochure")
    brochure.reload
    assert_equal "Brochure Corporativo Actualizado", brochure.title
    assert_equal original_blob_id, brochure.file.blob.id

    assert_no_difference("Brochure.count") do
      patch brochure_path, params: {
        brochure: {
          title: "Brochure Reemplazado",
          file: pdf_upload(filename: "brochure_v2.pdf")
        }
      }
    end
    assert_redirected_to settings_path(tab: "tab-brochure")
    brochure.reload
    assert_equal "Brochure Reemplazado", brochure.title
    assert_equal "brochure_v2.pdf", brochure.filename

    sign_in_as @superuser
    assert_difference("Brochure.count", -1) do
      delete brochure_path
    end
    assert_redirected_to settings_path(tab: "tab-brochure")
  end

  test "uploading a non-PDF returns 422 and renders error alert on brochure tab" do
    sign_in_as @superuser

    assert_no_difference("Brochure.count") do
      post brochure_path, params: {
        brochure: {
          title: "Inválido",
          file: fixture_file_upload("documento_contrato.txt", "text/plain")
        }
      }
    end

    assert_response :unprocessable_content
    assert_select "[data-initial-tab='tab-brochure']", 1
    assert_select "#tab-brochure .form-alert--danger li", minimum: 1
  end

  test "public show streams PDF inline and download streams PDF as attachment" do
    create_brochure

    get brochure_path
    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert_match(/\Ainline/i, response.headers["Content-Disposition"])

    get download_brochure_path
    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert_match(/\Aattachment/i, response.headers["Content-Disposition"])
  end

  test "missing brochure redirects HTML to root and returns 404 for JSON" do
    get brochure_path
    assert_redirected_to root_path

    get download_brochure_path
    assert_redirected_to root_path

    get brochure_path(format: :json)
    assert_response :not_found

    get download_brochure_path(format: :json)
    assert_response :not_found
  end

  test "public pages show brochure CTA only when a brochure is published" do
    get root_path
    assert_response :success
    assert_select ".pr-brochure-cta", count: 0

    create_brochure(title: "Brochure Comercial")

    [ root_path, soluciones_path ].each do |path|
      get path
      assert_response :success
      assert_select ".pr-brochure-cta", minimum: 1
      assert_select ".pr-brochure-cta a[href=?]", brochure_path, text: /Ver brochure/
      assert_select ".pr-brochure-cta a[href=?]", download_brochure_path, text: /Descargar PDF/
    end
  end

  private

  def create_user_with_settings_permission(username, can_write:)
    user = User.create!(username: username, password: "secret123", role: :staff)
    Permission.create!(user: user, module_key: "settings", can_read: true, can_write: can_write)
    user
  end

  def pdf_upload(filename: "brochure_prueba.pdf")
    uploaded = fixture_file_upload("brochure_prueba.pdf", "application/pdf")
    if filename != "brochure_prueba.pdf"
      Rack::Test::UploadedFile.new(
        Rails.root.join("test/fixtures/files/brochure_prueba.pdf"),
        "application/pdf",
        original_filename: filename
      )
    else
      uploaded
    end
  end

  def create_brochure(attributes = {})
    brochure = Brochure.new({ title: "Brochure Corporativo", uploaded_by: @superuser }.merge(attributes))
    brochure.file.attach(
      io: File.open(Rails.root.join("test/fixtures/files/brochure_prueba.pdf")),
      filename: "brochure_prueba.pdf",
      content_type: "application/pdf"
    )
    brochure.save!
    brochure
  end
end
