# frozen_string_literal: true

module Liturgia
  # Andamento da busca do mês, para a tela acompanhar enquanto o job roda.
  # Fica no Rails.cache: o job (adaptador :async) roda no mesmo processo do app, então não
  # precisa de tabela. Um reinício do servidor apaga o andamento junto com a própria busca.
  class ProgressoBusca
    VALIDADE = 2.hours
    # Sem notícias por esse tempo, considera a busca interrompida e libera uma nova.
    LIMITE_SEM_SINAL = 3.minutes

    Dia = Struct.new(:data, :situacao, :mensagem, keyword_init: true)

    class << self
      def iniciar(mes, datas)
        agora = Time.current
        gravar(mes, dias: datas.to_h { |d| [d.iso8601, { situacao: :na_fila }] },
                    iniciado_em: agora, atualizado_em: agora, finalizado_em: nil)
      end

      def carregar(mes)
        dados = Rails.cache.read(chave(mes))
        dados && new(dados)
      end

      def marcar(mes, data, situacao, mensagem = nil)
        alterar(mes) { |dados| dados[:dias][data.iso8601] = { situacao: situacao, mensagem: mensagem } }
      end

      def finalizar(mes)
        alterar(mes) { |dados| dados[:finalizado_em] = Time.current }
      end

      private

      def alterar(mes)
        dados = Rails.cache.read(chave(mes))
        return unless dados

        yield dados
        dados[:atualizado_em] = Time.current
        gravar(mes, dados)
      end

      def gravar(mes, dados)
        Rails.cache.write(chave(mes), dados, expires_in: VALIDADE)
      end

      def chave(mes)
        "liturgia/busca/#{mes.strftime('%Y-%m')}"
      end
    end

    def initialize(dados)
      @dados = dados
    end

    def dia(data)
      info = @dados[:dias][data.iso8601]
      info && Dia.new(data: data, **info)
    end

    def dias
      @dados[:dias].keys.map { |iso| dia(Date.iso8601(iso)) }
    end

    def total
      @dados[:dias].size
    end

    def processados
      dias.count { |d| d.situacao.in?(%i[concluido falhou]) }
    end

    def falhas
      dias.select { |d| d.situacao == :falhou }
    end

    def percentual
      total.zero? ? 100 : (processados * 100 / total)
    end

    def finalizada?
      @dados[:finalizado_em].present?
    end

    def interrompida?
      !finalizada? && @dados[:atualizado_em] < LIMITE_SEM_SINAL.ago
    end

    def em_andamento?
      !finalizada? && !interrompida?
    end
  end
end
