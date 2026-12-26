require "test_helper"

class QuestionTest < ActiveSupport::TestCase
  test "requires a category, four nonempty answers and at least one correct answer" do
    question = Question.new(question_attributes)
    assert question.valid?
    question.categories.clear
    assert_not question.valid?
    question = Question.new(question_attributes)
    question.answers.each { |answer| answer.correct = false }
    assert_not question.valid?
    question = Question.new(question_attributes)
    question.answers.last.body = ""
    assert_not question.valid?
    assert_not Question.new(question_attributes.merge(answers_attributes: question_attributes[:answers_attributes].take(3))).valid?
  end
end
