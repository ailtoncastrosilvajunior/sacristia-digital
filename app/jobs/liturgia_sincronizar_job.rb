# frozen_string_literal: true

class LiturgiaSincronizarJob < ApplicationJob
  queue_as :default

  # datas: dias de um mesmo mês, em ISO 8601. Dias já gravados não são buscados de novo,
  # para não sobrescrever ajustes manuais.
  def perform(datas)
    datas = datas.map { |d| Date.iso8601(d.to_s) }
    return if datas.empty?

    mes = datas.first.beginning_of_month
    Rails.logger.info("[Liturgia] Busca iniciada: #{datas.size} dia(s) de #{mes.strftime('%m/%Y')}")
    datas.each { |data| buscar_dia(mes, data) }
    Liturgia::ProgressoBusca.finalizar(mes)
    Rails.logger.info("[Liturgia] Busca finalizada")
  end

  private

  def buscar_dia(mes, data)
    # Pode ter sido buscado individualmente enquanto esperava na fila.
    return Liturgia::ProgressoBusca.marcar(mes, data, :concluido) if LiturgiaDia.exists?(data: data)

    Liturgia::ProgressoBusca.marcar(mes, data, :buscando)
    resposta = Liturgia::SincronizarService.call(data)
    if resposta.ok?
      Liturgia::ProgressoBusca.marcar(mes, data, :concluido)
      Rails.logger.info("[Liturgia] #{data}: #{resposta.status}")
    else
      Liturgia::ProgressoBusca.marcar(mes, data, :falhou, resposta.mensagem)
      Rails.logger.warn("[Liturgia] #{data}: FALHOU - #{resposta.mensagem}")
    end
    sleep 0.3
  rescue StandardError => e
    Liturgia::ProgressoBusca.marcar(mes, data, :falhou, "Erro inesperado (#{e.class}).")
    Rails.logger.error("[Liturgia] #{data}: erro inesperado - #{e.class}: #{e.message}")
  end
end
