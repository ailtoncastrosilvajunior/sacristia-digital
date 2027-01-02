# frozen_string_literal: true

module Admin
  # Voltar, Cancelar e Salvar mantêm busca, filtros e página da lista de origem.
  # O controlador que inclui define `lista_base_path` (ex.: admin_pessoas_path).
  # Só é aceito `return_to` que seja a própria lista; qualquer outro valor é ignorado.
  module RetornoParaLista
    extend ActiveSupport::Concern
    include Admin::ReturnToRedirect

    included do
      helper_method :lista_path, :retorno_atual, :registro_com_retorno_path
    end

    private

    # A lista como estava (busca, filtros, página) ou a lista padrão.
    def lista_path
      base = lista_base_path
      raw = safe_return_to_path
      return raw if raw && (raw == base || raw.start_with?("#{base}?"))

      base
    end

    # O que repassar adiante nos links e formulários: o retorno recebido ou, na própria lista, o endereço atual.
    def retorno_atual
      return request.fullpath if action_name == "index"

      lista = lista_path
      lista == lista_base_path && safe_return_to_path.nil? ? nil : lista
    end

    def registro_com_retorno_path(registro)
      polymorphic_path([:admin, registro], return_to: retorno_atual)
    end
  end
end
