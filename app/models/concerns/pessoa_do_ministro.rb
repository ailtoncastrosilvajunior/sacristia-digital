# frozen_string_literal: true

# Mantém Pessoa e a participação no MESC em dia com o cadastro do ministro.
module PessoaDoMinistro
  extend ActiveSupport::Concern

  CAMPOS = %w[nome nome_completo email telefone sexo nascimento_dia nascimento_mes nascimento_ano
              exibir_ano_nascimento ativo observacoes].freeze

  included do
    belongs_to :pessoa, optional: true

    before_save :garantir_pessoa
    after_save :atualizar_pessoa
    after_save :sincronizar_participacao_mesc
    after_destroy :encerrar_participacao_mesc
  end

  private

  def garantir_pessoa
    return if pessoa_id

    self.pessoa = pessoa_livre_com_mesmo_email ||
                  Pessoa.create!(attributes.slice(*CAMPOS).merge("instituicao_id" => instituicao_id))
  end

  # Ex.: um administrador que depois vira ministro.
  def pessoa_livre_com_mesmo_email
    return if email.blank?

    Pessoa.where(instituicao_id: instituicao_id, email: email)
          .where.not(id: Ministro.where.not(pessoa_id: nil).select(:pessoa_id))
          .first
  end

  def atualizar_pessoa
    pessoa.update!(attributes.slice(*CAMPOS))
  end

  def sincronizar_participacao_mesc
    return unless previously_new_record? || saved_change_to_ativo? || saved_change_to_pessoa_id?

    grupo = Grupo.mesc(instituicao_id)
    atual = grupo.participacoes.ativas.find_by(pessoa_id: pessoa_id)

    if ativo?
      return if atual

      coordena = pessoa.users.reload.any?(&:coordenador?)
      grupo.participacoes.create!(instituicao_id: instituicao_id, pessoa: pessoa,
                                  papel: coordena ? "coordenador" : "membro")
    else
      atual&.encerrar!
    end
  end

  def encerrar_participacao_mesc
    return unless pessoa_id

    Grupo.mesc(instituicao_id).participacoes.ativas.find_by(pessoa_id: pessoa_id)&.encerrar!
  end
end
