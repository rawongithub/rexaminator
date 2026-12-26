class ExamQuestion < ActiveRecord::Base
  FIELDS = %i[answer1 answer2 answer3 answer4].freeze
  belongs_to :question
  belongs_to :exam
  attribute :state, :string, default: "loaded"

  def choices
    FIELDS.map { |field| self[field] }
  end

  def check!
    update!(accurate: question.accurate?(choices), state: "#{state}_checked")
  end
end
