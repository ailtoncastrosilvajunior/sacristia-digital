# frozen_string_literal: true

module EsportulasHelper
  # Usado na view do PDF de recibos (renderizada via ApplicationController.render).
  def valor_por_extenso(valor)
    Esportulas::ValorPorExtenso.call(valor)
  end
end
