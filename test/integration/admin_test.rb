require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  setup do
    @old_password = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = "test-only"
    @login = ENV.fetch("ADMIN_LOGIN", "admin")
  end

  teardown { ENV["ADMIN_PASSWORD"] = @old_password }

  def sign_in
    post sessions_path, params: { login: @login, password: "test-only" }
    follow_redirect!
    assert_response :success
  end

  test "protected routes, invalid password and logout" do
    [questions_path, categories_path, feedbacks_path, admin_path].each do |path|
      get path
      assert_redirected_to login_path
    end
    post sessions_path, params: { login: @login, password: "incorrect" }
    assert_response :unprocessable_content
    sign_in
    delete logout_path
    get admin_path
    assert_redirected_to login_path
  end

  test "manage categories and nested answers" do
    sign_in
    get new_category_path
    assert_response :success
    post categories_path, params: { category: { name: "Ruby" } }
    follow_redirect!
    assert_response :success
    get new_question_path
    assert_select "textarea", 6
    post questions_path, params: { question: question_attributes }
    follow_redirect!
    assert_response :success
    q = Question.last
    get edit_question_path(q)
    assert_response :success
    patch question_path(q), params: { question: { category_ids: [""] } }
    assert_response :unprocessable_content
    assert_equal 1, q.reload.categories.size
    patch question_path(q), params: { question: { body: "New text" } }
    assert_equal "New text", q.reload.body
    get questions_path
    assert_response :success
    delete question_path(q)
    assert_empty Answer.all
    delete category_path(Category.last)
    assert_empty Category.all
  end

  test "moderate feedback" do
    sign_in
    feedback = Question.create!(question_attributes).feedbacks.create!(author: "A", body: "Bug", category: "bug")
    [feedbacks_path, feedback_path(feedback), edit_feedback_path(feedback)].each do |path|
      get path
      assert_response :success
    end
    patch feedback_path(feedback), params: { feedback: { active: "0" } }
    assert_not feedback.reload.active?
    delete feedback_path(feedback)
    assert_empty Feedback.all
  end
end
