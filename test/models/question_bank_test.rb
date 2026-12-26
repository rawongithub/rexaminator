require "test_helper"
require "open3"

class QuestionBankTest < ActiveSupport::TestCase
  test "imports the entire bank and preserves local edits on repeat imports" do
    QuestionBank.import!
    assert_equal 107, Question.active.count
    assert_equal 428, Answer.count
    assert_equal 107, Question.includes(:answers).map { |q| [q.body, q.answers.map(&:body).sort] }.uniq.size

    question = Question.find_by!(bank_key: "ruby-100")
    question.update!(body: "Local edit", active: false)
    QuestionBank.import!
    assert_equal 107, Question.count
    assert_equal 428, Answer.count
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

  test "updates previous prompts and explanations while keeping custom metadata" do
    QuestionBank.import!
    range = Question.find_by!(bank_key: "ruby-014")
    range.update!(body: "Which expressions involving ranges return @true@?", comment: "Local note")
    range.categories << Category.create!(name: "Ruby 1.8") << Category.create!(name: "Local")
    integer = Question.find_by!(bank_key: "ruby-040")
    integer.update!(body: "We have given code\r\n@range = (0..9)@Which of the following will return _false_?",
                    comment: "There is no method 'member?' for 5:Fixnum (NoMethodError).")

    QuestionBank.import!
    assert_equal "Local note", range.reload.comment
    assert_equal ["Data Types", "Local", "Ranges"], range.categories.pluck(:name).sort
    assert_includes integer.reload.comment, "Integer"
  end

  test "Ruby expression answers match the interpreter" do
    # Only execute reviewed examples from the repository, never admin or database input.
    rows = YAML.safe_load_file(Rails.root.join("db/questions.yml")).fetch("questions")
    examples = rows.select { |row| row["body"].start_with?("What does this Ruby expression return?") }
    assert_equal 49, examples.size
    ruby = ENV.fetch("BANK_RUBY", RbConfig.ruby)
    command = [{ "RUBYOPT" => nil, "RUBYLIB" => nil }, ruby, "--disable-gems", "-e"]
    output, status = Open3.capture2(*command, "print RUBY_VERSION")
    assert status.success?
    version = Gem::Version.new(output)
    assert_operator version, :>=, Gem::Version.new("4.1") if ENV.key?("BANK_RUBY")
    examples.each do |row|
      next if row["minimum_ruby"] && version < Gem::Version.new(row["minimum_ruby"])

      expression = row["body"].split("\n\n").last.delete_prefix("@").delete_suffix("@")
      output, error, status = Open3.capture3(*command, "print (begin; #{expression}; end).inspect")
      assert status.success?, "#{row['key']} #{error}"
      correct = row["answers"].select { |answer| answer.fetch("correct") }
      assert_equal ["@#{output}@"], correct.pluck("body"), row["key"]
    end
  end
end
