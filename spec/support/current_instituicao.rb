# frozen_string_literal: true

RSpec.configure do |config|
  # A instituição padrão vem do backfill nas migrations; um banco criado por
  # db:schema:load não a tem, então a suíte cria o que faltar.
  config.before(:suite) do
    next if Instituicao.exists?(slug: "facedecristo")

    recursos = Plano::RECURSOS_COMPLETO
    plano = Plano.find_or_create_by!(codigo: "completo") do |p|
      p.nome = "Completo"
      p.recursos = recursos
    end
    inst = Instituicao.create!(slug: "facedecristo", nome: "Comunidade Face de Cristo", tipo: "comunidade")
    InstituicaoPlano.create!(
      instituicao: inst, plano: plano,
      vigencia_inicio: Time.current, modulos_vigencia_inicio: Time.current,
      preco_mensal_centavos: 0, recursos_snapshot: recursos, status: "vigente"
    )
  end

  config.before do
    Current.instituicao = Instituicao.find_by!(slug: "facedecristo")
  end

  config.after do
    Current.reset
  end
end
