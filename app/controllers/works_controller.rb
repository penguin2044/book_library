class WorksController < ApplicationController
  def index
    @works = Work.includes(:author).order(:title).page(params[:page]).per(20)
  end

  def show
    @work = Work.includes(:author, :editions, :subjects).find(params[:id])
  end

  def search
    if params[:query].present?
      @works = Work.where("title LIKE ?", "%#{params[:query]}%")
                   .includes(:author)
                   .order(:title)
    else
      @works = []
    end
  end
end
