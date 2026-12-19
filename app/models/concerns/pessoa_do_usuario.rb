# frozen_string_literal: true

# Todo usuário aponta para uma Pessoa; o perfil coordenador vira papel no grupo MESC.
module PessoaDoUsuario
  extend ActiveSupport::Concern

  included do
    belongs_to :pessoa, optional: true

    after_save :vincular_pessoa
    after_save :refletir_perfil_coordenador, if: :saved_change_to_perfis?
  end

  private

  def vincular_pessoa
    alvo = ministro&.pessoa || pessoa || pessoa_por_email || criar_pessoa
    return if alvo.id == pessoa_id

    anterior = pessoa
    update_column(:pessoa_id, alvo.id)
    self.pessoa = alvo
    descartar_pessoa_orfa(anterior)
  end

  def pessoa_por_email
    Pessoa.where(instituicao_id: instituicao_id, email: email.to_s.downcase).first if email.present?
  end

  def criar_pessoa
    Pessoa.create!(instituicao_id: instituicao_id,
                   nome: nome.presence || sacerdote&.nome || email.to_s.split("@").first,
                   email: email)
  end

  def descartar_pessoa_orfa(anterior)
    return unless anterior
    return unless anterior.reload.removivel? && anterior.participacoes.none?

    anterior.destroy!
  end

  def refletir_perfil_coordenador
    grupo = Grupo.mesc(instituicao_id)
    atual = grupo.participacoes.ativas.find_by(pessoa_id: pessoa_id)

    if coordenador?
      return grupo.participacoes.create!(instituicao_id: instituicao_id, pessoa: pessoa, papel: "coordenador") unless atual

      atual.update!(papel: "coordenador") unless atual.coordenador?
    elsif atual&.coordenador?
      ministro&.ativo? ? atual.update!(papel: "membro") : atual.encerrar!
    end
  end
end
