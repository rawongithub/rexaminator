class QuestionsController < ApplicationController
  before_action :authorize
  before_action :load_question, except: %i[index new create]

  def index
    @questions = Question.order(id: :desc).paginate(page: params[:page], per_page: 20)
  end

  def show
  end

  def new
    @question = Question.new
    4.times { @question.answers.build }
  end

  def edit
  end

  def create
    @question = Question.new(question_params)
    if @question.save
      redirect_to @question
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @question.update(question_params)
      redirect_to @question
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @question.destroy!
    redirect_to questions_path, status: :see_other
  end

  private

  def load_question
    @question = Question.find(params[:id])
  end

  def question_params
    params.require(:question).permit(:body, :comment, :active, category_ids: [], answers_attributes: [:id, :body, :correct])
  end
end
