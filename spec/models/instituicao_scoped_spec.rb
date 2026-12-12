# frozen_string_literal: true

require "rails_helper"

RSpec.describe InstituicaoScoped do
  let(:inst_a) { Instituicao.find_by!(slug: "facedecristo") }
  let(:inst_b) { Instituicao.create!(slug: "outra-spec", nome: "Outra", tipo: "comunidade") }

  def na(inst)
    anterior = Current.instituicao
    Current.instituicao = inst
    yield
  ensure
    Current.instituicao = anterior
  end

  let!(:de_b) do
    na(inst_b) do
      ministro = Ministro.create!(nome: "Ministro B", nascimento_dia: 1, nascimento_mes: 1)
      competencia = CompetenciaMensal.create!(ano: 2097, mes: 1)
      tipo = TipoServico.create!(nome: "Missa", tipo_escala: "ordinaria")
      evento = competencia.evento_escalas.create!(tipo_servico: tipo, data: Date.new(2097, 1, 6), horario: "09:00")
      escala = evento.escala_ministros.create!(ministro: ministro)
      { Ministro => ministro, CompetenciaMensal => competencia, EventoEscala => evento, EscalaMinistro => escala }
    end
  end

  it "não enxerga registros de outra instituição, mesmo sem filtro explícito" do
    de_b.each do |model, registro|
      expect(model.find_by(id: registro.id)).to be_nil, "#{model} vazou"
    end
  end

  it "o reset financeiro preserva o financeiro das outras instituições" do
    lancamento = na(inst_b) do
      LancamentoCaixa.create!(conta_corrente: ContaCorrente.padrao, natureza: "entrada", data: Date.current, valor_total: 10)
    end

    Financeiro::ResetDadosService.call(plano_contas: false)

    expect(na(inst_b) { LancamentoCaixa.exists?(lancamento.id) }).to be(true)
  end

  it "recusa o reset financeiro sem instituição definida" do
    na(nil) do
      expect { Financeiro::ResetDadosService.call }.to raise_error(/instituição/)
    end
  end
end
