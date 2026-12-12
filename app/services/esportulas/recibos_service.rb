# frozen_string_literal: true

module Esportulas
  # Monta os recibos de espórtulas pagas: um por pagamento individual (RegistroEsportula fora de lote)
  # e um por lote (LotePagamentoEsportula pago, com as missas detalhadas).
  class RecibosService
    Item = Struct.new(:data, :horario, :tipo_servico, :servico, :celebrante, :valor, keyword_init: true)
    Recibo = Struct.new(:chave, :tipo, :recebedor, :valor, :data_pagamento, :forma_pagamento, :itens, :competencia,
                        keyword_init: true) do
      def lote?
        tipo == :lote
      end

      # [["Missa", 7], ["Confissão", 4]] — quantidade por tipo de serviço, do mais frequente
      def quantidades_por_tipo
        itens.group_by(&:tipo_servico).map { |t, its| [t, its.size] }.sort_by { |t, n| [-n, t] }
      end
    end

    PAGADOR_PADRAO = "Associação Face de Cristo"

    def self.pagador
      Current.instituicao&.nome_exibicao_recibos.presence ||
        ENV["RECIBO_ESPORTULA_PAGADOR"].presence || PAGADOR_PADRAO
    end

    # Registros pagos individualmente (não pertencem a lote) da competência.
    def self.registros_individuais(competencia)
      RegistroEsportula.pagos
        .por_competencia(competencia.ano, competencia.mes)
        .where(lote_pagamento_esportula_id: nil)
        .includes(:sacerdote, :lancamento_caixa, evento_escala: :tipo_servico)
        .order(:data, "sacerdotes.nome")
        .references(:sacerdote)
    end

    def self.lotes_pagos(competencia)
      competencia.lote_pagamento_esportulas.pagos
        .includes(:destinatario_esportula, :destinatario_sacerdote, evento_escalas: [:tipo_servico, :sacerdote])
        .order(:data_pagamento, :id)
    end

    # Opções para a tela de seleção (mesma estrutura do PDF).
    def self.disponiveis(competencia)
      registros_individuais(competencia).map { |r| de_registro(r, competencia) } +
        lotes_pagos(competencia).map { |l| de_lote(l, competencia) }
    end

    # Recibos selecionados, na ordem: individuais por data, depois lotes.
    def self.selecionados(competencia, registro_ids:, lote_ids:)
      regs = registros_individuais(competencia).where(id: Array(registro_ids))
      lotes = lotes_pagos(competencia).where(id: Array(lote_ids))
      regs.map { |r| de_registro(r, competencia) } + lotes.map { |l| de_lote(l, competencia) }
    end

    def self.de_registro(reg, competencia)
      ev = reg.evento_escala
      Recibo.new(
        chave: "R#{reg.id}",
        tipo: :individual,
        recebedor: reg.sacerdote.nome,
        valor: reg.valor.to_d,
        data_pagamento: reg.lancamento_caixa&.data || reg.data,
        forma_pagamento: reg.forma_pagamento,
        competencia: competencia,
        itens: [
          Item.new(
            data: ev&.data || reg.data,
            horario: ev&.horario,
            tipo_servico: ev ? ev.tipo_servico.nome : "Espórtula",
            servico: ev ? [ev.tipo_servico.nome, ev.descricao.presence].compact.join(" — ") : "Espórtula",
            celebrante: reg.sacerdote.nome,
            valor: reg.valor.to_d
          )
        ]
      )
    end

    def self.de_lote(lote, competencia)
      itens = lote.evento_escalas.sort_by { |e| [e.data, e.horario] }.map do |ev|
        Item.new(
          data: ev.data,
          horario: ev.horario,
          tipo_servico: ev.tipo_servico.nome,
          servico: [ev.tipo_servico.nome, ev.descricao.presence].compact.join(" — "),
          celebrante: ev.sacerdote&.nome,
          valor: ev.valor_esportula.to_d
        )
      end
      Recibo.new(
        chave: "L#{lote.id}",
        tipo: :lote,
        recebedor: lote.nome_destinatario,
        valor: lote.valor.to_d,
        data_pagamento: lote.data_pagamento,
        forma_pagamento: lote.forma_pagamento,
        competencia: competencia,
        itens: itens
      )
    end
  end
end
