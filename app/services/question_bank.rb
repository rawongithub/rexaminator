require "digest"

class QuestionBank
  def self.import!(path = Rails.root.join("db/questions.yml"))
    data = YAML.safe_load_file(path)
    questions = data.fetch("questions")
    keys = questions.map { |row| row.fetch("key") }
    raise ArgumentError, "Invalid or duplicate question keys" if keys.any?(&:blank?) || keys.uniq != keys

    Question.transaction do
      categories = data.fetch("categories").to_h do |name, description|
        [name, Category.find_or_create_by!(name:) { |category| category.description = description }]
      end

      legacy = Question.where(bank_key: nil).includes(:answers).index_by { |q| digest(q) }

      questions.each do |row|
        key = row.fetch("key")
        body = row.fetch("body")
        answers = row.fetch("answers")
        texts = answers.map { |answer| answer.fetch("body") }
        flags = answers.map { |answer| answer.fetch("correct") }
        unless texts.uniq.size == 4 && texts.size == 4 && texts.none?(&:blank?) &&
               flags.include?(true) && (flags - [true, false]).empty?
          raise ArgumentError, "Invalid answers for #{key}"
        end

        existing = Question.find_by(bank_key: key)
        if (previous = row["previous_digest"])
          digests = Array(previous)
          existing ||= legacy.values_at(*digests).compact.first
          if existing && digests.include?(digest(existing))
            if (removed = row["removed_category"])
              existing.categories.delete(existing.categories.where(name: removed).to_a)
            end
            if existing.comment.nil? || Digest::SHA256.hexdigest(existing.comment) == row["previous_comment_digest"]
              existing.comment = row["comment"]
            end
            existing.update!(body:, bank_key: key)
            existing.answers.zip(answers).each do |answer, attributes|
              answer.update!(attributes.slice("body", "correct"))
            end
          end
        end
        next if existing

        # Legacy prompts may be shared by several sets of answers.
        existing = Question.where(bank_key: nil, body:).detect do |question|
          question.answers.map(&:body).sort == texts.sort
        end
        if existing
          existing.update_column(:bank_key, key)
          next
        end

        question = Question.new(bank_key: key, body:, active: true, comment: row["comment"])
        question.categories = row.fetch("categories").map { |name| categories.fetch(name) }
        answers.each { |answer| question.answers.build(answer.slice("body", "correct")) }
        question.save!
      end
    end
  end

  # Include answer order because saved exam choices refer to positions.
  def self.digest(question)
    fields = question.answers.flat_map { |answer| [answer.body, answer.correct] }
    Digest::SHA256.hexdigest([question.body, *fields].join("\0"))
  end
  private_class_method :digest
end
