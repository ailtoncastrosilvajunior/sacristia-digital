# frozen_string_literal: true

require "rails_helper"

RSpec.describe Liturgia::CartazMescDados do
  describe ".texto_igmr_limpo" do
    it "corta o título da próxima seção colado no fim" do
      texto = "O sacerdote reza em silêncio. Os fiéis oram. C) Liturgia eucarística"
      expect(described_class.texto_igmr_limpo(texto)).to eq("O sacerdote reza em silêncio. Os fiéis oram.")
    end

    it "mantém texto que termina em frase normal" do
      texto = "Os fiéis oram em silêncio."
      expect(described_class.texto_igmr_limpo(texto)).to eq(texto)
    end
  end

  describe "#call" do
    let(:ld) do
      instance_double(
        LiturgiaDia,
        data: Date.new(2026, 12, 3),
        titulo: "São Francisco Xavier, presbítero - Memória | Quinta-feira",
        cor: "Branca",
        santo_nome: "São Francisco Xavier",
        leituras_ordenadas: [
          { "tipo" => "primeira_leitura", "referencia" => "Is 26,1-6" },
          { "tipo" => "salmo", "referencia" => "Sl 117(118),1.8-9 (R. 26a)" },
          { "tipo" => "evangelho", "referencia" => "Mt 7,21.24-27" }
        ],
        imagem_santo: instance_double(ActiveStorage::Attached::One, attached?: false)
      )
    end
    let(:cartaz) do
      instance_double(
        Liturgia::CartazBuilder,
        igmr_numero: 84,
        igmr_paragrafo: double(texto_para_cartaz: "Texto da IGMR. C) Liturgia eucarística"),
        linhas_escala: [
          Liturgia::CartazBuilder::LinhaEscala.new(horario: "07:00", presidente: "", ministros: ["Nara", "Wladia (Adoração)"])
        ],
        plantao: Liturgia::CartazBuilder::Plantao.new(rotulo: "Dias 01 a 07", ministros: %w[Ana Beto])
      )
    end

    subject(:dados) { described_class.call(ld, cartaz: cartaz) }

    it "segue o contrato do template" do
      expect(dados).to include(
        data: "03/12/2026",
        diaSemana: "QUINTA",
        celebracao: "São Francisco Xavier, presbítero - Memória | Quinta-feira",
        cor: "branco"
      )
      expect(dados[:leituras].map { |l| l[:tipo] }).to eq(["1ª Leitura", "Salmo Responsorial", "Evangelho"])
      expect(dados[:leituras][1][:ref]).to include("(R. 26a)")
      expect(dados[:igmr]).to eq(numero: 84, texto: "Texto da IGMR.")
    end

    it "mostra presidente vazio como travessão e mantém (Adoração) junto do nome" do
      expect(dados[:escala]).to eq([{ hora: "07:00", presidente: "—", ministros: ["Nara", "Wladia (Adoração)"] }])
    end

    it "inclui o plantão separado da escala" do
      expect(dados[:plantao]).to eq(rotulo: "Dias 01 a 07", ministros: %w[Ana Beto])
    end
  end
end
