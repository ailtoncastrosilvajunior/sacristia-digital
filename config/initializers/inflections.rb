# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Add new inflection rules using the following format. Inflections
# are locale specific, and you may define rules for as many different
# locales as you wish. All of these examples are active by default:
# ActiveSupport::Inflector.inflections(:en) do |inflect|
#   inflect.plural /^(ox)$/i, "\\1en"
#   inflect.singular /^(ox)en/i, "\\1"
#   inflect.irregular "person", "people"
#   inflect.uncountable %w( fish sheep )
# end

%i[en pt-BR].each do |locale|
  ActiveSupport::Inflector.inflections(locale) do |inflect|
    inflect.irregular "ministro", "ministros"
    inflect.irregular "pessoa", "pessoas"
    inflect.irregular "grupo", "grupos"
    inflect.irregular "participacao", "participacoes"
    inflect.irregular "sacerdote", "sacerdotes"
    inflect.irregular "esportula", "esportulas"
    inflect.irregular "tipo_servico", "tipo_servicos"
    inflect.irregular "calendario_base", "calendario_base"
    inflect.irregular "competencia_mensal", "competencia_mensal"
    inflect.irregular "evento_escala", "evento_escalas"
    inflect.irregular "instituicao", "instituicoes"
    inflect.irregular "instituicao_plano", "instituicao_planos"
    inflect.irregular "plano", "planos"
    inflect.irregular "liturgia_cartaz", "liturgia_cartazes"
    inflect.irregular "liturgia_dia", "liturgia_dias"
  end
end
