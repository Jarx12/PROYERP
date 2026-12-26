class BrochuresController < ApplicationController
  include ActiveStorage::Streaming

  skip_before_action :require_login, only: %i[ show download ]
  skip_before_action :require_module_permission, only: %i[ show download ]

  def show
    stream_current_brochure(disposition: "inline")
  end

  def download
    stream_current_brochure(disposition: "attachment")
  end

  def create
    upsert_brochure
  end

  def update
    upsert_brochure
  end

  def destroy
    brochure = Brochure.current
    brochure&.destroy!
    redirect_to settings_path(tab: "tab-brochure"),
                notice: "Brochure corporativo eliminado.",
                status: :see_other
  end

  private

  def stream_current_brochure(disposition:)
    brochure = Brochure.current
    if brochure&.file&.attached?
      send_blob_stream(brochure.file, disposition: disposition)
    else
      respond_to do |format|
        format.html { redirect_to root_path, alert: "El brochure corporativo no está disponible en este momento." }
        format.any { head :not_found }
      end
    end
  end

  def upsert_brochure
    @brochure = Brochure.current || Brochure.new
    was_persisted = @brochure.persisted?

    attrs = brochure_params.to_h
    attrs.delete("file") if attrs["file"].blank?

    @brochure.assign_attributes(attrs)
    @brochure.uploaded_by = current_user

    if @brochure.save
      notice = was_persisted ? "Brochure corporativo actualizado correctamente." : "Brochure corporativo publicado correctamente."
      redirect_to settings_path(tab: "tab-brochure"), notice: notice, status: :see_other
    else
      @projects = Project.order(created_at: :desc)
      @current_brochure = Brochure.current
      @active_tab = "tab-brochure"
      render "settings/index", status: :unprocessable_content
    end
  end

  def brochure_params
    params.require(:brochure).permit(:title, :description, :file)
  end
end
