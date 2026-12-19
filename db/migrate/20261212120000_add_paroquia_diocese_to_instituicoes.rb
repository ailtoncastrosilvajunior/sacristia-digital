# frozen_string_literal: true

class AddParoquiaDioceseToInstituicoes < ActiveRecord::Migration[8.1]
  def up
    add_column :instituicoes, :paroquia, :string
    add_column :instituicoes, :diocese, :string

    execute <<~SQL.squish
      UPDATE instituicoes SET paroquia = 'Paróquia São Vicente de Paulo', diocese = 'Diocese de Fortaleza'
      WHERE slug = 'facedecristo'
    SQL
  end

  def down
    remove_column :instituicoes, :paroquia
    remove_column :instituicoes, :diocese
  end
end
