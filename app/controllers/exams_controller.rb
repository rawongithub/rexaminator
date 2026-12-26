class ExamsController < ApplicationController
  rescue_from ActionController::InvalidAuthenticityToken do |error|
    raise error unless action_name == "create" && request.format.html?

    @limit = question_limit
    flash.now[:alert] = "This form is no longer valid. Please generate your exam again."
    render :new, status: :unprocessable_content
  end

  before_action :authorize, only: %i[index destroy]
  before_action :load_exam, except: %i[index new create]

  def index
    @counts = Exam.group(:state).count
    @exams = Exam.order(id: :desc).paginate(page: params[:page], per_page: 25)
  end

  def new
    @limit = question_limit
  end

  def create
    @limit = question_limit
    count = Integer(params[:num_of_questions].to_s, exception: false)
    unless count&.between?(1, @limit)
      flash.now[:alert] = "Choose between 1 and #{@limit} questions."
      return render :new, status: :unprocessable_content
    end
    exam = Exam.create!(sessionid: SecureRandom.uuid,
                        questions: Question.active.order(Arel.sql("RANDOM()")).limit(count).to_a)
    session[:exam] = exam.id
    redirect_to start_exam_path(exam)
  end

  def start
    redirect_to @exam if @exam.completed?
  end

  def go
    return redirect_to @exam if @exam.completed?
    @number = (params[:question] || 1).to_i
    @exam.with_lock do
      @exam.started! if @exam.generated?
      raise ActiveRecord::RecordNotFound unless @exam.started?
      @items = @exam.exam_questions.to_a
      raise ActiveRecord::RecordNotFound unless @number.between?(1, @items.size)
      @item = @items[@number - 1]
      @item.update!(state: "viewed") if @item.state == "loaded"
    end
  end

  def show
    unless @exam.completed?
      return render :preview if admin? && @exam.id != session[:exam]
      return redirect_to start_exam_path(@exam)
    end
    @items = @exam.exam_questions.includes(:question)
  end

  def destroy
    @exam.destroy!
    redirect_to exams_path, status: :see_other
  end

  private

  def question_limit
    [Question.active.count, Exam::MAX_NUM_OF_QUESTIONS].min
  end

  def load_exam
    if admin? && action_name.in?(%w[show destroy])
      @exam = Exam.find(params[:id])
    else
      @exam = Exam.where(id: session[:exam]).find(params[:id])
    end
  end
end
