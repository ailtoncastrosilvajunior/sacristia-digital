# frozen_string_literal: true

require "base64"

module Liturgia
  # Monta, a partir dos models, o hash (window.CARTAZ) que alimenta o template do cartaz MESC.
  class CartazMescDados
    COR_TEMPLATE = {
      "roxa" => "roxo", "roxo" => "roxo", "branca" => "branco", "branco" => "branco",
      "verde" => "verde", "vermelha" => "vermelho", "vermelho" => "vermelho", "rosa" => "rosa"
    }.freeze
    ROTULO_LEITURA = {
      "primeira_leitura" => "1ª Leitura", "salmo" => "Salmo Responsorial",
      "segunda_leitura" => "2ª Leitura", "evangelho" => "Evangelho"
    }.freeze
    # Título da próxima seção que às vezes vem colado no fim do texto (ex.: "C) Liturgia eucarística").
    TITULO_SECAO_FINAL = /\s*(?:\n|\s)(?:[A-Z]\)|[IVX]+\.|\d+\.)\s+[^.!?:;]{1,80}\z/

    def self.call(liturgia_dia, cartaz: nil)
      new(liturgia_dia, cartaz).call
    end

    def initialize(liturgia_dia, cartaz = nil)
      @ld = liturgia_dia
      @cartaz = cartaz || CartazBuilder.build(liturgia_dia)
    end

    def call
      {
        data: I18n.l(@ld.data, format: "%d/%m/%Y"),
        diaSemana: dia_semana,
        celebracao: celebracao,
        cor: COR_TEMPLATE.fetch(@ld.cor.to_s.downcase, @ld.cor.to_s.downcase),
        santo: { nome: @ld.santo_nome.to_s, imagem: imagem_santo },
        leituras: leituras,
        igmr: { numero: @cartaz.igmr_numero, texto: texto_igmr },
        escala: @cartaz.linhas_escala.map { |l| { hora: l.horario, presidente: l.presidente.presence || "—", ministros: l.ministros } },
        plantao: plantao
      }
    end

    def self.texto_igmr_limpo(texto)
      texto.to_s.squish.sub(TITULO_SECAO_FINAL, "").strip
    end

    private

    def nome_dia
      I18n.l(@ld.data, format: "%A")
    end

    def dia_semana
      nome_dia.split("-").first.upcase
    end

    def celebracao
      titulo = @ld.titulo.to_s.strip
      titulo.include?("|") ? titulo : [titulo, nome_dia.capitalize].reject(&:blank?).join(" | ")
    end

    def leituras
      @ld.leituras_ordenadas.filter_map do |l|
        rotulo = ROTULO_LEITURA[l["tipo"]]
        next if rotulo.nil?

        { tipo: rotulo, ref: l["referencia"].to_s }
      end
    end

    def texto_igmr
      self.class.texto_igmr_limpo(@cartaz.igmr_paragrafo&.texto_para_cartaz)
    end

    def plantao
      pl = @cartaz.plantao
      pl && { rotulo: pl.rotulo, ministros: pl.ministros }
    end

    def imagem_santo
      return unless @ld.imagem_santo.attached?

      "data:#{@ld.imagem_santo.content_type.presence || 'image/jpeg'};base64,#{Base64.strict_encode64(@ld.imagem_santo.download)}"
    rescue ActiveStorage::FileNotFoundError => e
      Rails.logger.warn("[CartazMesc] Imagem do santo #{@ld.data}: #{e.message}")
      nil
    end
  end
end
