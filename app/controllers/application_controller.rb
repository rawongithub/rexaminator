class ApplicationController < ActionController::Base
  helper_method :admin?

  private

  def admin?
    session[:admin] == true
  end

  def authorize
    return if admin?
    session[:destination] = request.fullpath if request.get?
    redirect_to login_path
  end

  def current_exam
    Exam.find(session[:exam])
  end

  def reviewed_question(id)
    scope = admin? ? ExamQuestion.all : current_exam.exam_questions
    item = scope.find(id)
    raise ActiveRecord::RecordNotFound unless item.exam.completed?
    item
  end
end
