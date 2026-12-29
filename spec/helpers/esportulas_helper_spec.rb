require "rails_helper"

RSpec.describe EsportulasHelper, type: :helper do
  it "descreve quantidades por tipo" do
    expect(helper.quantidades_por_tipo_texto([["Missa", 7], ["Confissão", 4], ["Batizado", 1]]))
      .to eq("7 missas, 4 confissões e 1 batizado")
    expect(helper.quantidades_por_tipo_texto([["Missa", 2]])).to eq("2 missas")
  end
end
