class AuthorsController < ApplicationController
  def index
    @authors = Author.includes(:works).order(:name).page(params[:page]).per(20)
  end

  def show
    @author = Author.includes(:works).find(params[:id])
  end
end
