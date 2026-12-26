class AddCompletedAtToExam < ActiveRecord::Migration[4.2]
  def self.up
    add_column :exams, :completed_at, :datetime
  end

  def self.down
    remove_column :exams, :completed_at
  end
end
