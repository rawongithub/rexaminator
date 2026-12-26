class SessionsController < ApplicationController
  def new
  end

  def create
    password = ENV["ADMIN_PASSWORD"]
    if password.present? && params[:login] == ENV.fetch("ADMIN_LOGIN", "admin") &&
        ActiveSupport::SecurityUtils.secure_compare(password, params[:password].to_s)
      destination = url_from(session[:destination])
      reset_session
      session[:admin] = true
      redirect_to destination || admin_path
    else
      flash.now[:alert] = "Invalid login or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to root_path
  end
end
