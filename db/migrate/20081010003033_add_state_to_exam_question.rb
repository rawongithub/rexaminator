class AddStateToExamQuestion < ActiveRecord::Migration[4.2]
  def self.up
    add_column :exam_questions, :state, :string
  end

  def self.down
    remove_column :exam_questions, :state
  end
end
