# frozen_string_literal: true

class Participacao < ApplicationRecord
  include InstituicaoScoped

  self.table_name = "participacoes"

  PAPEIS = %w[membro coordenador].freeze

  belongs_to :grupo
  belongs_to :pessoa

  before_validation { self.inicio ||= Date.current }

  validates :papel, inclusion: { in: PAPEIS }
  validates :pessoa_id, uniqueness: { scope: :grupo_id, conditions: -> { where(fim: nil) },
                                      message: "já participa deste grupo" }, if: -> { fim.nil? }
  validate :mesma_instituicao

  after_save :refletir_coordenacao_no_acesso, if: -> { grupo.mesc? }

  scope :ativas, -> { where(fim: nil) }

  def coordenador?
    papel == "coordenador"
  end

  def encerrar!
    update!(fim: Date.current)
  end

  private

  def mesma_instituicao
    return if [grupo, pessoa].compact.all? { |r| r.instituicao_id == instituicao_id }

    errors.add(:base, "Grupo e pessoa precisam ser da mesma instituição")
  end

  # O acesso de coordenador (perfil do usuário) acompanha o papel no grupo MESC.
  def refletir_coordenacao_no_acesso
    coordena = fim.nil? && coordenador?

    pessoa.users.reload.each do |user|
      perfis = coordena ? (user.perfis | %w[coordenador]) : (user.perfis - %w[coordenador])
      perfis |= %w[ministro] if perfis.empty? && user.ministro_id
      next if perfis.empty? || perfis.sort == user.perfis

      user.update_columns(perfis: perfis.sort, updated_at: Time.current)
    end
  end
end
