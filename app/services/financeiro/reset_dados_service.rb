# frozen_string_literal: true

module Financeiro
  class ResetDadosService

    def self.call(plano_contas: false)
      new(plano_contas: plano_contas).call
    end

    def initialize(plano_contas: false)
      @reset_plano = plano_contas
    end

    def call
      counts_before = snapshot_counts

      # Sem instituição definida o DELETE atingiria o financeiro de todas.
      raise "Defina a instituição (INSTITUICAO_SLUG) antes do reset." unless Current.instituicao

      ActiveRecord::Base.transaction do
        apagar_dados!

        reset_configuracao!
        reseed_plano_e_conta! if @reset_plano
      end

      snapshot_counts.merge(antes: counts_before)
    end

    private

    def apagar_dados!
      lancamentos = LancamentoCaixa.all
      AuditoriaFinanceira.where(registro_type: "LancamentoCaixa", registro_id: lancamentos.select(:id)).delete_all
      ItemLancamento.where(lancamento_caixa_id: lancamentos.select(:id)).delete_all
      lancamentos.delete_all
      ImportacaoFinanceira.delete_all
      return unless @reset_plano

      PlanoConta.update_all(conta_pai_id: nil)
      PlanoConta.delete_all
    end

    def reset_configuracao!
      FinanceiroConfiguracao.instancia.update!(migrado_em: nil)
    end

    def reseed_plano_e_conta!
      PlanoContaSeedService.call
      ContaCorrente.padrao
    end

    def snapshot_counts
      {
        lancamentos: LancamentoCaixa.count,
        itens: ItemLancamento.where(lancamento_caixa_id: LancamentoCaixa.select(:id)).count,
        importacoes: ImportacaoFinanceira.count,
        auditorias: AuditoriaFinanceira.count,
        plano_contas: PlanoConta.count
      }
    end
  end
end
