# frozen_string_literal: true

module ReciboEsportulaHelper
  UNIDADES = %w[zero um dois três quatro cinco seis sete oito nove dez onze doze treze quatorze quinze dezesseis
                dezessete dezoito dezenove].freeze
  DEZENAS = %w[_ _ vinte trinta quarenta cinquenta sessenta setenta oitenta noventa].freeze
  CENTENAS = %w[_ cento duzentos trezentos quatrocentos quinhentos seiscentos setecentos oitocentos novecentos].freeze

  # 1234.5 → "mil, duzentos e trinta e quatro reais e cinquenta centavos"
  def valor_por_extenso(valor)
    centavos_total = (valor.to_d * 100).round.to_i
    reais = centavos_total / 100
    centavos = centavos_total % 100

    partes = []
    partes << "#{extenso_inteiro(reais)} #{reais == 1 ? 'real' : 'reais'}" if reais.positive?
    partes << "#{extenso_inteiro(centavos)} #{centavos == 1 ? 'centavo' : 'centavos'}" if centavos.positive?
    partes.empty? ? "zero real" : partes.join(" e ")
  end

  # "7 missas e 4 confissões" a partir de [["Missa", 7], ["Confissão", 4]]
  def quantidades_por_tipo_texto(pares)
    pares.map { |nome, n| "#{n} #{n == 1 ? nome.downcase : plural_pt(nome.downcase)}" }.to_sentence(words_connector: ", ", two_words_connector: " e ", last_word_connector: " e ")
  end

  private

  def plural_pt(palavra)
    case palavra
    when /ão\z/ then palavra.sub(/ão\z/, "ões")
    when /[aeiouáéíóú]\z/ then "#{palavra}s"
    when /[rsz]\z/ then "#{palavra}es"
    when /l\z/ then palavra.sub(/l\z/, "is")
    when /m\z/ then palavra.sub(/m\z/, "ns")
    else "#{palavra}s"
    end
  end

  def extenso_inteiro(n)
    return UNIDADES[0] if n.zero?

    milhoes, resto = n.divmod(1_000_000)
    milhares, centenas = resto.divmod(1000)
    grupos = []
    grupos << "#{extenso_ate_999(milhoes)} #{milhoes == 1 ? 'milhão' : 'milhões'}" if milhoes.positive?
    grupos << (milhares == 1 ? "mil" : "#{extenso_ate_999(milhares)} mil") if milhares.positive?
    grupos << extenso_ate_999(centenas) if centenas.positive?

    return grupos.first if grupos.size == 1

    # "e" antes do último grupo quando ele é < 100 ou centena exata (ex.: mil e cem, mil e vinte)
    ultimo_conector = centenas.positive? && (centenas < 100 || (centenas % 100).zero?) ? " e " : " "
    grupos[0..-2].join(" ") + ultimo_conector + grupos.last
  end

  def extenso_ate_999(n)
    return "cem" if n == 100

    c, resto = n.divmod(100)
    partes = []
    partes << CENTENAS[c] if c.positive?
    if resto.positive?
      if resto < 20
        partes << UNIDADES[resto]
      else
        d, u = resto.divmod(10)
        partes << (u.zero? ? DEZENAS[d] : "#{DEZENAS[d]} e #{UNIDADES[u]}")
      end
    end
    partes.join(" e ")
  end
end
