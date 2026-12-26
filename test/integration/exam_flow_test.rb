require "test_helper"

class ExamFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    2.times { Question.create!(question_attributes) }
    Question.create!(question_attributes.merge(active: false))
  end

  def start_exam
    post exams_path, params: { num_of_questions: 2 }
    @exam = Exam.last
    assert_redirected_to start_exam_path(@exam)
    follow_redirect!
    assert_response :success
    get go_exam_path(@exam)
    assert_response :success
    @first, @second = @exam.exam_questions
  end

  test "an expired form cannot create an exam and offers a working replacement" do
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    get root_path
    token = css_select("form input[name=authenticity_token]").first["value"]
    reset!
    assert_no_difference "Exam.count" do
      post exams_path, params: { num_of_questions: 2, authenticity_token: token }
    end
    assert_response :unprocessable_content
    assert_select "[role=status]", /generate your exam again/
    replacement = css_select("form input[name=authenticity_token]").first["value"]
    assert_difference "Exam.count", 1 do
      post exams_path, params: { num_of_questions: 2, authenticity_token: replacement }
    end
    assert_redirected_to start_exam_path(Exam.last)
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "only available active questions can be drawn" do
    get root_path
    assert_select "input[max='2']"
    [0, -1, 3, 31, "x"].each do |n|
      post exams_path, params: { num_of_questions: n }
      assert_response :unprocessable_content
    end
    start_exam
    assert_equal Question.active.ids.sort, @exam.question_ids
  end

  test "navigate, score exact sets, review and submit feedback" do
    start_exam
    patch exam_question_path(@first), params: { exam_question: { answer1: 1 }, question: 2 }
    follow_redirect!
    assert_select "h2", "Question 2 of 2"
    patch exam_question_path(@second), params: { exam_question: { answer1: 1, answer3: 1 }, finish: 1 }
    follow_redirect!
    assert_select "h1", "50.0%"
    assert @exam.reload.completed?
    assert @exam.completed_at
    assert_not @first.reload.accurate
    assert @second.reload.accurate
    get review_exam_question_path(@second)
    assert_response :success
    post feedbacks_path, params: { exam_question_id: @second.id, feedback: { body: "" } }
    assert_response :unprocessable_content
    perform_enqueued_jobs do
      post feedbacks_path, params: { exam_question_id: @second.id,
        feedback: { author: "A", body: "Issue", category: "bug", question_id: @first.question_id } }
    end
    assert_equal @second.question_id, Feedback.last.question_id
    assert_equal 1, ActionMailer::Base.deliveries.size
  end

  test "cannot preview answers or change a submitted exam" do
    start_exam
    get review_exam_question_path(@first)
    assert_response :not_found
    patch exam_question_path(@first), params: { exam_question: { answer1: 0 }, finish: 1 }
    assert_equal 0, @exam.reload.score
    patch exam_question_path(@first), params: { exam_question: { answer1: 1 } }
    assert_response :not_found
    assert_not @first.reload.answer1
  end

  test "another browser cannot read or submit answers" do
    start_exam
    reset!
    get exam_path(@exam)
    assert_response :not_found
    patch exam_question_path(@first), params: { exam_question: { answer1: 1 } }
    assert_response :not_found
    patch exam_question_path(@first), params: { exam_question: { answer1: 0 }, finish: 1 }
    assert_response :not_found
  end
  test "clearing all selections returns a question to viewed" do
    start_exam
    [1, 0].each do |value|
      patch exam_question_path(@first), params: { exam_question: { answer1: value }, question: 1 }
      assert_response :see_other
    end
    assert_equal "viewed", @first.reload.state
    assert_not @first.choices.any?
  end

  test "an empty bank renders without a generation form" do
    Question.update_all(active: false)
    get root_path
    assert_response :success
    assert_select "#num_of_questions", count: 0
  end
end
