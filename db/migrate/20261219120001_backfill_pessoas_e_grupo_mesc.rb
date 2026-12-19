# frozen_string_literal: true

# Só SQL, de propósito: migrations que usam models quebram quando o código muda.
class BackfillPessoasEGrupoMesc < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      INSERT INTO grupos (instituicao_id, nome, chave, ativo, created_at, updated_at)
      SELECT id, 'MESC', 'mesc', TRUE, NOW(), NOW() FROM instituicoes
    SQL

    add_column :pessoas, :origem_ministro_id, :bigint

    execute <<~SQL
      INSERT INTO pessoas (instituicao_id, origem_ministro_id, nome, nome_completo, email, telefone,
                           telefone_normalizado, sexo, nascimento_dia, nascimento_mes, nascimento_ano,
                           exibir_ano_nascimento, ativo, created_at, updated_at)
      SELECT instituicao_id, id, nome, nome_completo, email, telefone,
             NULLIF(regexp_replace(regexp_replace(COALESCE(telefone, ''), '\\D', '', 'g'), '^55(\\d{10,11})$', '\\1'), ''),
             sexo, nascimento_dia, nascimento_mes, nascimento_ano, exibir_ano_nascimento, ativo, NOW(), NOW()
      FROM ministros
    SQL
    execute "UPDATE ministros m SET pessoa_id = p.id FROM pessoas p WHERE p.origem_ministro_id = m.id"
    remove_column :pessoas, :origem_ministro_id

    execute "UPDATE users u SET pessoa_id = m.pessoa_id FROM ministros m WHERE u.ministro_id = m.id"

    # Usuários sem ministro: reaproveita a pessoa de mesmo e-mail ou cria uma.
    execute <<~SQL
      INSERT INTO pessoas (instituicao_id, nome, email, created_at, updated_at)
      SELECT u.instituicao_id,
             COALESCE(NULLIF(u.nome, ''), s.nome, split_part(u.email, '@', 1)),
             NULLIF(lower(u.email), ''), NOW(), NOW()
      FROM users u
      LEFT JOIN sacerdotes s ON s.id = u.sacerdote_id
      WHERE u.pessoa_id IS NULL
        AND NOT EXISTS (SELECT 1 FROM pessoas p
                        WHERE p.instituicao_id = u.instituicao_id AND lower(p.email) = lower(u.email))
    SQL
    execute <<~SQL
      UPDATE users u SET pessoa_id = (
        SELECT MIN(p.id) FROM pessoas p
        WHERE p.instituicao_id = u.instituicao_id AND lower(p.email) = lower(u.email)
      )
      WHERE u.pessoa_id IS NULL
    SQL

    # Participantes do MESC: ministros ativos e quem tem o perfil de coordenador.
    execute <<~SQL
      INSERT INTO participacoes (instituicao_id, grupo_id, pessoa_id, papel, inicio, created_at, updated_at)
      SELECT p.instituicao_id, g.id, p.id,
             CASE WHEN c.pessoa_id IS NULL THEN 'membro' ELSE 'coordenador' END,
             p.created_at::date, NOW(), NOW()
      FROM pessoas p
      JOIN grupos g ON g.instituicao_id = p.instituicao_id AND g.chave = 'mesc'
      LEFT JOIN ministros m ON m.pessoa_id = p.id AND m.ativo
      LEFT JOIN (SELECT DISTINCT pessoa_id FROM users WHERE 'coordenador' = ANY(perfis)) c ON c.pessoa_id = p.id
      WHERE m.id IS NOT NULL OR c.pessoa_id IS NOT NULL
    SQL
  end

  def down
    execute "UPDATE users SET pessoa_id = NULL"
    execute "UPDATE ministros SET pessoa_id = NULL"
    execute "DELETE FROM participacoes"
    execute "DELETE FROM grupos"
    execute "DELETE FROM pessoas"
  end
end
