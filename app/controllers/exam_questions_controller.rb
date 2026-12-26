class ExamQuestionsController < ApplicationController
  def update
    exam = current_exam
    exam.with_lock do
      raise ActiveRecord::RecordNotFound unless exam.started?
      item = exam.exam_questions.find(params[:id])
      item.assign_attributes(params.require(:exam_question).permit(*ExamQuestion::FIELDS))
      item.update!(state: item.choices.any? ? "completed" : "viewed")
      exam.finish! if params[:finish]
    end
    redirect_to exam.completed? ? exam_path(exam) : go_exam_path(exam, question: params[:question]),
                status: :see_other
  end

  def review
    @item = reviewed_question(params[:id])
    @feedback = Feedback.new
  end
end
