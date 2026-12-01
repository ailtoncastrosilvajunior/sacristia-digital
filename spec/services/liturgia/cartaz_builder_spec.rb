# frozen_string_literal: true

require "rails_helper"

RSpec.describe Liturgia::CartazBuilder do
  describe "LinhaEscala#ministros_celula" do
    it "agrupa ministros com separador |" do
      linha = described_class::LinhaEscala.new(
        horario: "07:00",
        presidente: "Pe. Marcos",
        ministros: %w[Clediana Alda]
      )
      expect(linha.ministros_celula).to eq("Clediana | Alda")
    end
  end

  describe "plantão da escala extra" do
    let(:ld) { instance_double(LiturgiaDia, data: Date.new(2026, 12, 3)) }
    let(:builder) { described_class.new(ld) }

    before do
      allow(Liturgia::IgmrRotacao).to receive(:new).and_return(double)
    end

    it "lista os primeiros nomes dos ministros do bloco que cobre o dia" do
      ministros = [double(nome: "Wladia Souza"), double(nome: "Ana Lima")]
      periodo = double(rotulo: "Dias 01 a 07", ministros: ministros)
      comp = double(plantao_para_dia: periodo)
      allow(CompetenciaMensal).to receive(:find_by).and_return(comp)

      plantao = builder.send(:plantao_do_dia)
      expect(plantao.rotulo).to eq("Dias 01 a 07")
      expect(plantao.ministros).to eq(%w[Ana Wladia])
    end

    it "é nulo quando nenhum bloco cobre o dia" do
      allow(CompetenciaMensal).to receive(:find_by).and_return(double(plantao_para_dia: nil))
      expect(builder.send(:plantao_do_dia)).to be_nil
    end
  end
end
