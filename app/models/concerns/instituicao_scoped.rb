# frozen_string_literal: true

module InstituicaoScoped
  extend ActiveSupport::Concern

  included do
    belongs_to :instituicao

    validates :instituicao_id, presence: true

    before_validation :atribuir_instituicao_atual, on: :create

    # Toda consulta feita dentro de uma requisição fica restrita à instituição dela.
    # Sem Current.instituicao (rake, console, migrations) não há filtro.
    default_scope { Current.instituicao ? where(instituicao_id: Current.instituicao.id) : all }

    scope :da_instituicao_atual, lambda {
      if Current.instituicao
        where(instituicao_id: Current.instituicao.id)
      else
        none
      end
    }
  end

  private

  def atribuir_instituicao_atual
    self.instituicao_id ||= Current.instituicao&.id
  end
end
