# frozen_string_literal: true

class CreatePessoasGruposParticipacoes < ActiveRecord::Migration[8.1]
  def change
    create_table :pessoas do |t|
      t.references :instituicao, null: false, foreign_key: { to_table: :instituicoes }
      t.string :nome, null: false
      t.string :nome_completo
      t.string :email
      t.string :telefone
      t.string :telefone_normalizado
      t.string :sexo
      t.integer :nascimento_dia
      t.integer :nascimento_mes
      t.integer :nascimento_ano
      t.boolean :exibir_ano_nascimento, null: false, default: false
      t.boolean :ativo, null: false, default: true
      t.text :observacoes
      t.timestamps
    end
    # Sem unicidade: é comum uma família dividir o mesmo telefone.
    add_index :pessoas, %i[instituicao_id telefone_normalizado]
    add_index :pessoas, %i[instituicao_id email]

    create_table :grupos do |t|
      t.references :instituicao, null: false, foreign_key: { to_table: :instituicoes }
      t.string :nome, null: false
      t.text :descricao
      t.string :chave # identifica grupos do sistema (ex.: "mesc")
      t.boolean :ativo, null: false, default: true
      t.timestamps
    end
    add_index :grupos, "instituicao_id, lower(nome)", unique: true, name: "index_grupos_on_instituicao_nome"
    add_index :grupos, %i[instituicao_id chave], unique: true, where: "chave IS NOT NULL"

    create_table :participacoes do |t|
      t.references :instituicao, null: false, foreign_key: { to_table: :instituicoes }
      t.references :grupo, null: false, foreign_key: true
      t.references :pessoa, null: false, foreign_key: true
      t.string :papel, null: false, default: "membro"
      t.date :inicio, null: false
      t.date :fim
      t.timestamps
    end
    add_index :participacoes, %i[grupo_id pessoa_id], unique: true, where: "fim IS NULL",
                                                      name: "index_participacoes_uma_ativa"

    add_reference :ministros, :pessoa, foreign_key: true, index: { unique: true }
    add_reference :users, :pessoa, foreign_key: true
  end
end
