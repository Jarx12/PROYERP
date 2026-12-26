class SettingsController < ApplicationController
  def index
    @projects = Project.order(created_at: :desc)
    @current_brochure = Brochure.current
    @brochure = @current_brochure || Brochure.new(title: "Brochure Corporativo")
    @active_tab = params[:tab].presence
  end
end
