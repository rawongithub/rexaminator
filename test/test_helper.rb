ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  def question_attributes
    {
      body: "Which values are true?", comment: "Explanation", active: true,
      category_ids: [Category.find_or_create_by!(name: "Ruby").id],
      answers_attributes: 4.times.map { |i| { body: "Option #{i}", correct: i.even? } }
    }
  end
end
