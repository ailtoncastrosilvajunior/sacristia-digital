# frozen_string_literal: true

# Comparação de texto sem acento nem maiúsculas, igual no Ruby e no SQL.
# Não usa a extensão unaccent do PostgreSQL (não está instalada no servidor e exigiria permissão de
# superusuário); translate() vale em qualquer versão e cobre as letras do português.
module BuscaTexto
  COM_ACENTO = "áàâãäéèêëíìîïóòôõöúùûüçñ"
  SEM_ACENTO = "aaaaaeeeeiiiiooooouuuucn"

  # "  José  " => "jose"
  def self.normalizar(texto)
    texto.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase.squish
  end

  # Expressão SQL equivalente a `normalizar` para uma coluna (nome vindo do código, nunca do usuário).
  def self.sql(coluna)
    "translate(lower(#{coluna}), '#{COM_ACENTO}', '#{SEM_ACENTO}')"
  end
end
