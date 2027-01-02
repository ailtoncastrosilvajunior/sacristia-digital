# frozen_string_literal: true

# Helpers de busca/filtro de listagens compartilhados entre as áreas administrativas.
module Buscavel
  extend ActiveSupport::Concern

  included do
    helper_method :lista_filtrada?
  end

  private

  # Indica se a listagem está com busca rápida ou filtros aplicados.
  def lista_filtrada?(*filtros)
    params[:q].present? || filtros.any? { |f| params[f].present? }
  end

  # Busca textual simples em colunas da tabela, sem diferenciar maiúsculas nem acentos
  # ("jose" acha "José"). Com `telefone:` (coluna só com dígitos), um termo que parece telefone
  # também é procurado por dígitos: "(85) 99999-1234", "85999991234" e "99999" acham o mesmo número.
  def busca_em(scope, colunas, telefone: nil)
    termo = params[:q].to_s.strip
    return scope if termo.blank?

    condicoes = colunas.map { |c| "#{BuscaTexto.sql(c)} LIKE :q" }
    valores = { q: "%#{ActiveRecord::Base.sanitize_sql_like(BuscaTexto.normalizar(termo))}%" }

    digitos = telefone && termo.match?(/\A[\d\s().+-]+\z/) ? Pessoa.normalizar_telefone(termo) : nil
    if digitos
      condicoes << "#{telefone} LIKE :digitos"
      valores[:digitos] = "%#{digitos}%"
    end

    scope.where(condicoes.join(" OR "), valores)
  end
end
