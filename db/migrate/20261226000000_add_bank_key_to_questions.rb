class AddBankKeyToQuestions < ActiveRecord::Migration[8.1]
  def change
    add_column :questions, :bank_key, :string
    add_index :questions, :bank_key, unique: true
  end
end
