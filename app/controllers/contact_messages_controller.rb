class ContactMessagesController < ApplicationController
  skip_before_action :require_login, only: [ :create ]
  skip_before_action :require_module_permission, only: [ :create ]

  before_action :set_contact_message, only: %i[ show update destroy ]

  def index
    @unread_count = ContactMessage.unread.count
    @contact_messages = ContactMessage.recent

    if params[:status].present? && ContactMessage.statuses.key?(params[:status])
      @contact_messages = @contact_messages.where(status: params[:status])
    end
  end

  def show
    if @contact_message.unread? && current_user.can?("contact_messages", :write)
      @contact_message.update!(status: :read)
    end
  end

  def create
    @contact_message = ContactMessage.new(contact_message_params)

    if @contact_message.save
      redirect_to contactanos_path,
                  notice: "¡Gracias! Tu mensaje ha sido enviado. Un especialista se pondrá en contacto contigo pronto."
    else
      render "pages/contactanos", status: :unprocessable_content
    end
  end

  def update
    new_status = params.dig(:contact_message, :status).to_s
    if ContactMessage.statuses.key?(new_status)
      @contact_message.update!(status: new_status)
      redirect_target = params[:return_to] == "index" ? contact_messages_path : @contact_message
      redirect_to redirect_target, notice: "Estado del mensaje actualizado.", status: :see_other
    else
      redirect_to @contact_message, alert: "Estado no válido.", status: :see_other
    end
  end

  def destroy
    @contact_message.destroy!
    redirect_to contact_messages_path, notice: "Mensaje eliminado correctamente.", status: :see_other
  end

  private

  def set_contact_message
    @contact_message = ContactMessage.find(params.expect(:id))
  end

  def contact_message_params
    params.require(:contact_message).permit(:name, :email, :phone, :subject, :message)
  end
end
