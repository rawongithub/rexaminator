class Exam < ActiveRecord::Base
  MAX_NUM_OF_QUESTIONS = 30
  has_many :exam_questions, -> { order(:question_id) }, dependent: :destroy
  has_many :questions, through: :exam_questions
  enum :state, %w[generated started checked completed].index_by(&:itself), default: "generated"
  validates :sessionid, presence: true
  validates :questions, length: { in: 1..MAX_NUM_OF_QUESTIONS }

  def finish!
    with_lock do
      return if completed?
      unless checked?
        raise ActiveRecord::RecordNotFound unless started?
        exam_questions.includes(question: :answers).each(&:check!)
      end
      update!(state: :completed, completed_at: Time.current)
    end
  end

  def accurate
    exam_questions.count(&:accurate)
  end

  def score
    return 0 if exam_questions.empty?
    100.0 * accurate / exam_questions.size
  end
end
