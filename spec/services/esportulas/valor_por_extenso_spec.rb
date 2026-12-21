# frozen_string_literal: true

require "rails_helper"

RSpec.describe Esportulas::ValorPorExtenso do
  {
    0 => "zero reais",
    1 => "um real",
    2 => "dois reais",
    15 => "quinze reais",
    21 => "vinte e um reais",
    100 => "cem reais",
    101 => "cento e um reais",
    150 => "cento e cinquenta reais",
    200 => "duzentos reais",
    999 => "novecentos e noventa e nove reais",
    1000 => "mil reais",
    1001 => "mil e um reais",
    1500 => "mil e quinhentos reais",
    1234 => "mil duzentos e trinta e quatro reais",
    2000 => "dois mil reais",
    2003 => "dois mil e três reais",
    2150 => "dois mil cento e cinquenta reais",
    27_800 => "vinte e sete mil e oitocentos reais",
    100_000 => "cem mil reais",
    1_000_000 => "um milhão de reais",
    2_000_000 => "dois milhões de reais",
    1_000_001 => "um milhão e um reais"
  }.each do |valor, esperado|
    it "#{valor} => #{esperado}" do
      expect(described_class.call(valor)).to eq(esperado)
    end
  end

  it "inclui centavos" do
    expect(described_class.call(BigDecimal("150.50"))).to eq("cento e cinquenta reais e cinquenta centavos")
    expect(described_class.call(BigDecimal("0.01"))).to eq("um centavo")
    expect(described_class.call(BigDecimal("1.01"))).to eq("um real e um centavo")
  end

  it "devolve vazio para valor negativo" do
    expect(described_class.call(-1)).to eq("")
  end
end
