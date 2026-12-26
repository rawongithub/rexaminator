class FeedbacksController < ApplicationController
  before_action :authorize, except: :create
  before_action :load_feedback, except: %i[index create]

  def index
    @feedbacks = Feedback.includes(:question).order(created_at: :desc)
  end

  def create
    @item = reviewed_question(params[:exam_question_id])
    @feedback = @item.question.feedbacks.build(params.require(:feedback).permit(:category, :body, :author))
    if @feedback.save
      redirect_to review_exam_question_path(@item), notice: "Thank you for your feedback."
    else
      render "exam_questions/review", status: :unprocessable_content
    end
  end

  def show
  end

  def edit
  end

  def update
    @feedback.update!(params.require(:feedback).permit(:active))
    redirect_to feedbacks_path
  end

  def destroy
    @feedback.destroy!
    redirect_to feedbacks_path, status: :see_other
  end

  private

  def load_feedback
    @feedback = Feedback.find(params[:id])
  end
end
