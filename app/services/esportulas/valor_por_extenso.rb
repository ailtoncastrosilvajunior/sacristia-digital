# frozen_string_literal: true

module Esportulas
  # Valor em reais por extenso (pt-BR), para recibos: 1250.50 => "mil duzentos e cinquenta reais e cinquenta centavos".
  class ValorPorExtenso
    UNIDADES = %w[zero um dois três quatro cinco seis sete oito nove dez onze doze treze quatorze quinze
                  dezesseis dezessete dezoito dezenove].freeze
    DEZENAS = [nil, nil, "vinte", "trinta", "quarenta", "cinquenta", "sessenta", "setenta", "oitenta", "noventa"].freeze
    CENTENAS = [nil, "cento", "duzentos", "trezentos", "quatrocentos", "quinhentos", "seiscentos", "setecentos",
                "oitocentos", "novecentos"].freeze
    ESCALAS = [["", ""], ["mil", "mil"], ["milhão", "milhões"], ["bilhão", "bilhões"]].freeze
    LIMITE = 999_999_999_999

    def self.call(valor)
      new(valor).call
    end

    def initialize(valor)
      @centavos_total = (valor.to_d * 100).round.to_i
    end

    def call
      return "" if @centavos_total.negative? || @centavos_total / 100 > LIMITE

      reais, centavos = @centavos_total.divmod(100)
      partes = []
      partes << "#{numero(reais)} #{reais_rotulo(reais)}" if reais.positive?
      partes << "#{numero(centavos)} #{centavos == 1 ? 'centavo' : 'centavos'}" if centavos.positive?
      return "zero reais" if partes.empty?

      partes.join(" e ")
    end

    private

    def reais_rotulo(reais)
      sufixo = reais == 1 ? "real" : "reais"
      # "um milhão de reais", "dois bilhões de reais": milhões/bilhões redondos pedem "de".
      (reais >= 1_000_000 && (reais % 1_000_000).zero?) ? "de #{sufixo}" : sufixo
    end

    # Inteiro positivo (até 999 bilhões) por extenso.
    def numero(n)
      return UNIDADES[0] if n.zero?

      grupos = []
      resto = n
      4.times do
        resto, g = resto.divmod(1000)
        grupos << g
        break if resto.zero?
      end

      termos = []
      grupos.each_with_index.reverse_each do |g, i|
        next if g.zero?

        termos << termo_do_grupo(g, i)
      end
      juntar(termos, grupos)
    end

    def termo_do_grupo(g, escala)
      return "mil" if escala == 1 && g == 1

      texto = centenas(g)
      return texto if escala.zero?

      nome = ESCALAS[escala][g == 1 ? 0 : 1]
      "#{texto} #{nome}"
    end

    # "e" antes do último termo quando ele é menor que 100 ou múltiplo de 100 ("mil e quinhentos",
    # "dois mil e três"); nos demais casos, só espaço ("mil duzentos e trinta e quatro").
    def juntar(termos, grupos)
      return termos.first if termos.size == 1

      ultimo_valor = grupos.first
      usa_e = ultimo_valor.positive? && (ultimo_valor < 100 || (ultimo_valor % 100).zero?)
      return "#{termos[0..-2].join(' ')} e #{termos.last}" if usa_e

      termos.join(" ")
    end

    def centenas(n)
      return "cem" if n == 100
      return UNIDADES[n] if n < 20

      c, resto = n.divmod(100)
      partes = []
      partes << CENTENAS[c] if c.positive?
      if resto.positive?
        partes << (resto < 20 ? UNIDADES[resto] : dezena(resto))
      end
      partes.join(" e ")
    end

    def dezena(n)
      d, u = n.divmod(10)
      u.zero? ? DEZENAS[d] : "#{DEZENAS[d]} e #{UNIDADES[u]}"
    end
  end
end
