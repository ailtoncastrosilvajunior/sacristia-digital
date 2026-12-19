# frozen_string_literal: true

require "grover"
require "nokogiri"

module Liturgia
  # Gera o PNG do cartaz MESC com Chrome headless (Grover), em 2 passadas:
  # 1) monta a página, mede a altura e roda as verificações do template;
  # 2) tira o screenshot na altura exata. Se alguma verificação falhar, não há PNG.
  class CartazMescRenderer
    LARGURA = 1080
    TEMPLATE = Rails.root.join("lib/liturgia/cartaz_mesc_template.html")
    LAUNCH_ARGS = ["--no-sandbox", "--disable-setuid-sandbox", "--font-render-hinting=none", "--force-color-profile=srgb"].freeze

    Resultado = Struct.new(:png, :problemas, :relatorio, :nome_arquivo, keyword_init: true) do
      def ok?
        problemas.empty? && png.present?
      end
    end

    def self.call(liturgia_dia)
      new(liturgia_dia).call
    end

    def self.attach!(liturgia_dia)
      resultado = call(liturgia_dia)
      return resultado unless resultado.ok?

      registro = CartazRegistroInstituicao.for!(liturgia_dia)
      registro.cartaz_whatsapp.purge if registro.cartaz_whatsapp.attached?
      registro.cartaz_whatsapp.attach(io: StringIO.new(resultado.png), filename: resultado.nome_arquivo, content_type: "image/png")
      liturgia_dia.touch
      resultado
    end

    def initialize(liturgia_dia)
      @ld = liturgia_dia
      @cartaz = CartazBuilder.build(liturgia_dia)
    end

    def call
      html = montar_html
      relatorio = medir(html)
      return Resultado.new(problemas: relatorio["errors"], relatorio: relatorio) if relatorio["errors"].present?

      png = screenshot(html, relatorio["height"])
      largura, altura = png.byteslice(16, 8).unpack("NN")
      if largura != LARGURA || altura != relatorio["height"]
        return Resultado.new(problemas: ["PNG com tamanho inesperado: #{largura}x#{altura}"], relatorio: relatorio)
      end

      Resultado.new(png: png, problemas: [], relatorio: relatorio, nome_arquivo: nome_arquivo)
    rescue Grover::JavaScript::Error, Grover::Error => e
      Rails.logger.error("[CartazMesc] #{@ld.data}: #{e.class}: #{e.message}")
      Resultado.new(problemas: ["Não foi possível gerar o PNG (Chrome/Grover): #{e.message.to_s.truncate(200)}"], relatorio: {})
    end

    private

    def montar_html
      json = CartazMescDados.call(@ld, cartaz: @cartaz).to_json.gsub("</", "<\\/")
      html = TEMPLATE.read.sub("/*__DADOS__*/") { "window.CARTAZ = #{json};" }
      lema = Current.instituicao&.slogan_rodape.to_s.upcase
      html.sub("FACE DE CRISTO RESPLANDECEI EM NÓS") { ERB::Util.html_escape(lema) }
    end

    def opcoes(altura)
      {
        viewport: { width: LARGURA, height: altura, deviceScaleFactor: 1 },
        launch_args: LAUNCH_ARGS,
        wait_until: "networkidle0",
        wait_for_function: "document.title === 'READY'",
        timeout: 120_000
      }
    end

    def medir(html)
      pagina = Grover.new(html, **opcoes(2400)).to_html
      json = Nokogiri::HTML(pagina).at_css("#report")&.text.to_s
      raise Grover::Error, "o modelo não terminou de montar" if json.blank?

      JSON.parse(json)
    end

    def screenshot(html, altura)
      Grover.new(html, format: "png", full_page: false, **opcoes(altura)).to_png
    end

    def nome_arquivo
      "escala-MESC-#{@ld.data.strftime('%d-%m-%Y')}-igmr-#{@cartaz.igmr_numero}.png"
    end
  end
end
