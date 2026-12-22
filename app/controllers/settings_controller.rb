class SettingsController < ApplicationController
  before_action :authenticate_user!
  skip_after_action :verify_authorized, only: :edit # Shows current_user's own settings; the view asks UserPolicy whether to offer Save

  def edit
    @user = current_user
    build_blank_links
  end

  def update
    @user = current_user
    authorize @user
    if @user.update(settings_params)
      redirect_to "/settings", notice: "Profile updated!"
    else
      build_blank_links
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Tops the form up to the limit. Blank rows are ignored on save (reject_if).
  def build_blank_links
    (User::MAX_LINKS - @user.links.size).times { @user.links.build }
  end

  def settings_params
    params.require(:user).permit(:avatar_url, :display_name, :bio, links_attributes: [ :id, :label, :url, "_destroy" ])
  end
end
