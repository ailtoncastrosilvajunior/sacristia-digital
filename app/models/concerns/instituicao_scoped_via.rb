# frozen_string_literal: true

# Para tabelas sem instituicao_id: o isolamento vem do registro pai (obrigatório).
module InstituicaoScopedVia
  extend ActiveSupport::Concern

  class_methods do
    def instituicao_via(chave_estrangeira, classe_pai)
      default_scope do
        Current.instituicao ? where(chave_estrangeira => classe_pai.constantize.select(:id)) : all
      end
    end
  end
end
