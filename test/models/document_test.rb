require "test_helper"

class DocumentTest < ActiveSupport::TestCase
  setup do
    @superuser = users(:superuser)
    @owner = User.create!(username: "doc_owner", password: "secret123", role: :staff)
    Permission.create!(user: @owner, module_key: "documents", can_read: true, can_write: true)

    @owner_readonly = User.create!(username: "doc_owner_ro", password: "secret123", role: :staff)
    Permission.create!(user: @owner_readonly, module_key: "documents", can_read: true, can_write: false)

    @collaborator = User.create!(username: "doc_collab", password: "secret123", role: :staff)
    Permission.create!(user: @collaborator, module_key: "documents", can_read: true, can_write: true)

    @reader = users(:restricted) # documents: read=true, write=false

    @private_doc = build_document(title: "Privado", visibility: :private_access, user: @owner)
    @public_read_doc = build_document(title: "Público RO", visibility: :public_read, user: @owner)
    @public_rw_doc = build_document(title: "Público RW", visibility: :public_read_write, user: @owner)
  end

  test "visible_to filters documents according to user role and ownership" do
    assert_empty Document.visible_to(nil)

    super_visible = Document.visible_to(@superuser)
    assert_includes super_visible, @private_doc
    assert_includes super_visible, @public_read_doc
    assert_includes super_visible, @public_rw_doc

    owner_visible = Document.visible_to(@owner)
    assert_includes owner_visible, @private_doc
    assert_includes owner_visible, @public_read_doc
    assert_includes owner_visible, @public_rw_doc

    collab_visible = Document.visible_to(@collaborator)
    assert_not_includes collab_visible, @private_doc
    assert_includes collab_visible, @public_read_doc
    assert_includes collab_visible, @public_rw_doc
  end

  test "viewable_by? enforces private_access vs public visibility" do
    assert_not @private_doc.viewable_by?(nil)
    assert @private_doc.viewable_by?(@superuser)
    assert @private_doc.viewable_by?(@owner)
    assert_not @private_doc.viewable_by?(@collaborator)
    assert_not @private_doc.viewable_by?(@reader)

    assert @public_read_doc.viewable_by?(@collaborator)
    assert @public_read_doc.viewable_by?(@reader)

    assert @public_rw_doc.viewable_by?(@collaborator)
    assert @public_rw_doc.viewable_by?(@reader)
  end

  test "editable_by? and deletable_by? enforce write permission, ownership, and visibility" do
    # Superuser can always edit/delete
    assert @private_doc.editable_by?(@superuser)
    assert @public_read_doc.editable_by?(@superuser)
    assert @public_rw_doc.editable_by?(@superuser)

    # Owner with write permission can edit/delete all their own docs
    assert @private_doc.editable_by?(@owner)
    assert @public_read_doc.editable_by?(@owner)
    assert @public_rw_doc.editable_by?(@owner)
    assert @private_doc.deletable_by?(@owner)

    # Owner without write permission cannot edit/delete
    owner_ro_doc = build_document(title: "RO Owner Doc", visibility: :private_access, user: @owner_readonly)
    assert owner_ro_doc.viewable_by?(@owner_readonly)
    assert_not owner_ro_doc.editable_by?(@owner_readonly)
    assert_not owner_ro_doc.deletable_by?(@owner_readonly)

    # Collaborator with write permission can edit/delete only public_read_write
    assert_not @private_doc.editable_by?(@collaborator)
    assert_not @public_read_doc.editable_by?(@collaborator)
    assert @public_rw_doc.editable_by?(@collaborator)
    assert @public_rw_doc.deletable_by?(@collaborator)

    # Read-only user cannot edit/delete even public_read_write
    assert_not @public_rw_doc.editable_by?(@reader)
    assert_not @public_rw_doc.deletable_by?(@reader)
  end

  test "can_change_visibility? allows new records, owners, and superusers only" do
    new_doc = Document.new
    assert new_doc.can_change_visibility?(@collaborator)

    assert @public_rw_doc.can_change_visibility?(@superuser)
    assert @public_rw_doc.can_change_visibility?(@owner)
    assert_not @public_rw_doc.can_change_visibility?(@collaborator)
    assert_not @public_rw_doc.can_change_visibility?(nil)
  end

  private

  def build_document(title:, visibility:, user:)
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
