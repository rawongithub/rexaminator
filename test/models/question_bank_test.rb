require "test_helper"
require "open3"

class QuestionBankTest < ActiveSupport::TestCase
  test "imports the entire bank and preserves local edits on repeat imports" do
    QuestionBank.import!
    assert_equal 100, Question.active.count
    assert_equal 400, Answer.count
    assert_equal 100, Question.includes(:answers).map { |q| [q.body, q.answers.map(&:body).sort] }.uniq.size

    question = Question.find_by!(bank_key: "ruby-100")
    question.update!(body: "Local edit", active: false)
    QuestionBank.import!
    assert_equal 100, Question.count
    assert_equal 400, Answer.count
    assert_equal "Local edit", question.reload.body
    refute question.active?
  end

  test "recognizes legacy questions even when prompts repeat" do
    QuestionBank.import!
    ids = Question.pluck(:bank_key, :id).to_h
    Question.update_all(bank_key: nil)
    QuestionBank.import!
    assert_equal ids, Question.pluck(:bank_key, :id).to_h
  end

  test "prompts are unique after normalizing whitespace and emphasis" do
    QuestionBank.import!
    groups = Question.all.group_by do |question|
      question.body.gsub(%r{</?em>}, "").gsub(/_true_/, "true").squish
    end
    assert_empty groups.values.select { |group| group.size > 1 }.map { |group| group.map(&:bank_key) }
  end

  test "corrections preserve answer IDs and skip locally edited content" do
    QuestionBank.import!
    question = Question.find_by!(bank_key: "ruby-013")
    ids = question.answer_ids
    question.update!(body: "We have given code @limit = (10...20)@ What of the following will return _true_?")
    question.answers.last.update!(correct: false)
    local = Question.find_by!(bank_key: "ruby-033")
    local.update!(body: "Local prompt")

    QuestionBank.import!
    assert_equal ids, question.reload.answer_ids
    assert_equal [false, true, false, true], question.answers.map(&:correct)
    assert_equal "Local prompt", local.reload.body
  end

  test "Ruby expression answers match the interpreter" do
    # Only execute reviewed examples from the repository, never admin or database input.
    rows = YAML.safe_load_file(Rails.root.join("db/questions.yml")).fetch("questions")
    examples = rows.select { |row| row["body"].start_with?("What does this Ruby expression return?") }
    assert_equal 42, examples.size
    examples.each do |row|
      expression = row["body"].split("\n\n").last.delete_prefix("@").delete_suffix("@")
      output, error, status = Open3.capture3(RbConfig.ruby, "--disable-gems", "-e", "print (begin; #{expression}; end).inspect")
      assert status.success?, "#{row['key']} #{error}"
      correct = row["answers"].select { |answer| answer.fetch("correct") }
      assert_equal ["@#{output}@"], correct.pluck("body"), row["key"]
    end
  end
end
