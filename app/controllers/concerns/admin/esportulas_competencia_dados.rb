# frozen_string_literal: true

module Admin
  # Dados da tela de espórtulas da competência (lista, resumo e acumulados), compartilhados entre
  # a própria tela e as ações que a atualizam via Turbo Stream.
  module EsportulasCompetenciaDados
    extend ActiveSupport::Concern

    private

    def load_esportulas_competencia_dados(competencia)
      @eventos = eventos_esportula_da_competencia(competencia)
      @resumo_eventos_map = helpers.esportula_resumo_eventos_map(@eventos)
      @resumo_por_sacerdote, @resumo_totais = EsportulasCompetenciaResumo.call(competencia)
      @resumo_acumulado = EsportulasDestinatarioAcumuladoResumo.call(competencia)
    end

    def eventos_esportula_da_competencia(competencia)
      lista = competencia.evento_escalas
        .ordinarios
        .nao_cancelados
        .includes(
          :tipo_servico, :sacerdote, :destinatario_esportula, :calendario_base, :esportula_destinatario_sacerdote,
          registro_esportulas: [:lancamento_caixa, { lote_pagamento_esportula: :lancamento_caixa }]
        )
        .order(:data, :horario)
        .to_a
      lista.select { |e| e.valor_esportula.to_d.positive? }
    end
  end
end
