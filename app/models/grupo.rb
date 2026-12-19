# frozen_string_literal: true

class Grupo < ApplicationRecord
  include InstituicaoScoped

  CHAVE_MESC = "mesc"

  has_many :participacoes, dependent: :destroy
  has_many :pessoas, through: :participacoes

  before_validation { self.nome = nome.to_s.squish }

  validates :nome, presence: true, uniqueness: { scope: :instituicao_id, case_sensitive: false }

  scope :ordenados_por_nome, -> { order(:nome) }

  def self.mesc(instituicao_id)
    where(instituicao_id: instituicao_id).find_or_create_by!(chave: CHAVE_MESC) do |grupo|
      grupo.instituicao_id = instituicao_id
      grupo.nome = "MESC"
    end
  end

  # Grupo mantido pelo sistema: não se exclui, e quem entra ou sai é definido no cadastro de ministros.
  def sistema?
    chave.present?
  end

  def mesc?
    chave == CHAVE_MESC
  end
end
