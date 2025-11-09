class SubjectsController < ApplicationController
  def index
    @subjects = Subject.includes(:works).order(:name).page(params[:page]).per(20)
  end

  def show
    @subject = Subject.includes(works: :author).find(params[:id])
  end
end
