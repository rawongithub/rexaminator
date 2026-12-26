class CreateExams < ActiveRecord::Migration[4.2]
  def self.up
    create_table :exams do |t|
      t.string :sessionid, :null => false

      t.timestamps
    end
  end

  def self.down
    drop_table :exams
  end
end
