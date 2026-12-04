class DocumentsController < ApplicationController
  include ActiveStorage::Streaming

  before_action :set_document, only: %i[ show edit update destroy download ]
  before_action :authorize_view!, only: %i[ show download ]
  before_action :authorize_edit!, only: %i[ edit update destroy ]

  # GET /documents or /documents.json
  def index
    @documents = Document.visible_to(current_user)
                         .includes(:employee, :user, file_attachment: :blob)
                         .order(created_at: :desc)

    @documents = @documents.owned_by(current_user) if params[:scope] == "mine"

    if params[:visibility].present? && Document.visibilities.key?(params[:visibility])
      @documents = @documents.where(visibility: params[:visibility])
    end

    if params[:category].present? && Document.categories.key?(params[:category])
      @documents = @documents.where(category: params[:category])
    end
  end

  # GET /documents/1 or /documents/1.json
  def show
  end

  # GET /documents/1/download
  def download
    if @document.file.attached?
      disposition = params[:disposition] == "inline" ? "inline" : "attachment"
      send_blob_stream(@document.file, disposition: disposition)
    else
      respond_to do |format|
        format.html { redirect_to @document, alert: "Este documento no tiene un archivo adjunto." }
        format.any { head :not_found }
      end
    end
  end

  # GET /documents/new
  def new
    @document = Document.new
  end

  # GET /documents/1/edit
  def edit
  end

  # POST /documents or /documents.json
  def create
    @document = Document.new(document_params)
    @document.user = current_user

    respond_to do |format|
      if @document.save
        format.html { redirect_to @document, notice: "Document was successfully created." }
        format.json { render :show, status: :created, location: @document }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @document.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /documents/1 or /documents/1.json
  def update
    respond_to do |format|
      if @document.update(document_params)
        format.html { redirect_to @document, notice: "Document was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @document }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @document.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /documents/1 or /documents/1.json
  def destroy
    @document.destroy!

    respond_to do |format|
      format.html { redirect_to documents_path, notice: "Document was successfully destroyed.", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    def required_permission_level
      action_name == "download" ? :read : super
    end

    def authorize_view!
      return if @document.viewable_by?(current_user)

      deny_document_access(documents_path, "No tienes permiso para acceder a este documento.")
    end

    def authorize_edit!
      unless @document.viewable_by?(current_user)
        return deny_document_access(documents_path, "No tienes permiso para acceder a este documento.")
      end

      return if @document.editable_by?(current_user)

      deny_document_access(document_path(@document), "No tienes permiso para modificar este documento.")
    end

    def deny_document_access(redirect_target, message)
      respond_to do |format|
        format.html { redirect_to redirect_target, alert: message }
        format.json { render json: { error: message }, status: :forbidden }
        format.any  { head :forbidden }
      end
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_document
      @document = Document.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def document_params
      permitted = %i[ title category status employee_id file ]
      permitted << :visibility if @document.nil? || @document.can_change_visibility?(current_user)
      params.require(:document).permit(permitted)
    end
end
