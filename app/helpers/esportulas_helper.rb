# frozen_string_literal: true

module EsportulasHelper
  # Usado na view do PDF de recibos (renderizada via ApplicationController.render).
  def valor_por_extenso(valor)
    Esportulas::ValorPorExtenso.call(valor)
  end

  # [["Missa", 7], ["Confissão", 1]] => "7 missas e 1 confissão"
  def quantidades_por_tipo_texto(quantidades)
    partes = quantidades.map do |tipo, n|
      nome = tipo.to_s.downcase
      "#{n} #{n == 1 ? nome : pluralizar_tipo(nome)}"
    end
    partes.to_sentence(two_words_connector: " e ", last_word_connector: " e ")
  end

  private

  def pluralizar_tipo(nome)
    return nome if nome.end_with?("s")
    return nome.sub(/ão\z/, "ões") if nome.end_with?("ão")

    "#{nome}s"
  end
end
