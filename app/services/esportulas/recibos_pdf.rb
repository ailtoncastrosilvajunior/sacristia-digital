# frozen_string_literal: true

require "grover"

module Esportulas
  # PDF A4 dividido em 3 faixas fixas de 99mm: todo recibo individual, depois de recortado, tem 210×99mm.
  # Lotes ocupam 2 faixas (ou a folha inteira, se a relação de missas for longa); a faixa que sobrar
  # numa folha com lote é preenchida com recibo individual.
  class RecibosPdf
    class Erro < StandardError; end

    FAIXAS_POR_FOLHA = 3
    VISOES = %w[analitica sintetica].freeze
    # Visão analítica: relação em 2 colunas; até 18 linhas (36 celebrações) cabem em 2 faixas.
    LOTE_LINHAS_EM_2_FAIXAS = 18

    Bloco = Struct.new(:recibo, :faixa_inicial, :faixas, keyword_init: true)

    def self.call(recibos, visao: "analitica")
      visao = VISOES.include?(visao.to_s) ? visao.to_s : "analitica"
      html = ApplicationController.render(
        template: "admin/registros_esportula/recibos_pdf",
        layout: false,
        assigns: {
          folhas: paginar(recibos, visao: visao), visao: visao,
          pagador: RecibosService.pagador, faixas_por_folha: FAIXAS_POR_FOLHA
        }
      )
      pdf = Grover.new(
        html,
        format: "A4",
        print_background: true,
        wait_until: "networkidle0",
        prefer_css_page_size: true,
        margin: { top: "0", right: "0", bottom: "0", left: "0" }
      ).to_pdf
      raise Erro, "PDF vazio" if pdf.blank?

      pdf
    rescue Erro
      raise
    rescue Grover::Error => e
      raise Erro, "Não foi possível gerar o PDF (Chrome/Grover): #{e.message}"
    rescue StandardError => e
      Rails.logger.error("[RecibosPdf] #{e.class}: #{e.message}\n#{e.backtrace.first(15).join("\n")}")
      raise Erro, "Não foi possível gerar o PDF dos recibos (#{e.class}: #{e.message.truncate(120)})."
    end

    def self.faixas_do(recibo, visao:)
      return 1 if !recibo.lote? || visao == "sintetica"

      linhas = (recibo.itens.size / 2.0).ceil
      linhas <= LOTE_LINHAS_EM_2_FAIXAS ? 2 : FAIXAS_POR_FOLHA
    end

    # Lotes primeiro (cada um abre folha nova ou ocupa o espaço livre); individuais preenchem as faixas
    # que sobrarem nas folhas dos lotes e depois seguem 3 por folha.
    def self.paginar(recibos, visao: "analitica")
      folhas = [] # cada folha: array de Bloco
      livres = [] # faixas livres por folha

      lotes, individuais = recibos.partition(&:lote?)
      lotes.each do |r|
        n = faixas_do(r, visao: visao)
        i = livres.index { |l| l >= n }
        unless i
          folhas << []
          livres << FAIXAS_POR_FOLHA
          i = folhas.size - 1
        end
        folhas[i] << Bloco.new(recibo: r, faixa_inicial: FAIXAS_POR_FOLHA - livres[i], faixas: n)
        livres[i] -= n
      end

      individuais.each do |r|
        i = livres.index(&:positive?)
        unless i
          folhas << []
          livres << FAIXAS_POR_FOLHA
          i = folhas.size - 1
        end
        folhas[i] << Bloco.new(recibo: r, faixa_inicial: FAIXAS_POR_FOLHA - livres[i], faixas: 1)
        livres[i] -= 1
      end

      folhas
    end
  end
end
