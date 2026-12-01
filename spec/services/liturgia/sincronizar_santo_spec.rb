# frozen_string_literal: true

require "rails_helper"

RSpec.describe Liturgia::SincronizarService do
  let(:data) { Date.new(2026, 12, 3) }
  let(:santo) do
    Liturgia::SantoCancaoNovaClient::Resultado.new(nome: "Santo da Fonte", descricao: "Resumo da fonte " * 5, imagem_url: nil, url: "x")
  end
  let(:dia) { LiturgiaDia.create!(data: data, status: "rascunho", santo_nome: "Santo editado à mão") }

  describe "#aplicar_santo (via call)" do
    before do
      principal = Struct.new(:titulo, :cor, :leituras, :url).new("Tempo", "Roxa", [{ "tipo" => "evangelho", "texto" => "x" }], "u")
      allow(Liturgia::CancaoNovaClient).to receive(:buscar).and_return(principal)
      allow(Liturgia::UpApiClient).to receive(:buscar).and_raise(Liturgia::Erro)
    end

    it "não sobrescreve santo preenchido à mão" do
      dia
      allow(Liturgia::SantoCancaoNovaClient).to receive(:buscar).and_return(santo)
      described_class.call(data, forcar: true)
      expect(dia.reload.santo_nome).to eq("Santo editado à mão")
      expect(dia.santo_descricao).to include("Resumo da fonte")
    end

    it "preenche quando está vazio" do
      allow(Liturgia::SantoCancaoNovaClient).to receive(:buscar).and_return(santo)
      described_class.call(data)
      expect(LiturgiaDia.find_by(data: data).santo_nome).to eq("Santo da Fonte")
    end

    it "deixa o dia sem santo, em rascunho e com aviso, quando não há link" do
      allow(Liturgia::SantoCancaoNovaClient).to receive(:buscar).and_raise(Liturgia::Erro, "sem link")
      resposta = described_class.call(data)
      ld = resposta.liturgia_dia.reload
      expect(ld.santo_nome).to be_blank
      expect(ld).to be_rascunho
      expect(ld.divergencias.join).to include("Santo do dia não encontrado")
    end
  end

  describe ".buscar_santo" do
    it "sobrescreve o santo a pedido" do
      allow(Liturgia::SantoCancaoNovaClient).to receive(:buscar).and_return(santo)
      resposta = described_class.buscar_santo(dia)
      expect(resposta).to be_ok
      expect(dia.reload.santo_nome).to eq("Santo da Fonte")
    end

    it "devolve erro sem alterar o santo quando a busca falha" do
      allow(Liturgia::SantoCancaoNovaClient).to receive(:buscar).and_raise(Liturgia::Erro, "sem link")
      resposta = described_class.buscar_santo(dia)
      expect(resposta).not_to be_ok
      expect(dia.reload.santo_nome).to eq("Santo editado à mão")
    end
  end
end
