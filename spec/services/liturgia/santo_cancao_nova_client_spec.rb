# frozen_string_literal: true

require "rails_helper"

RSpec.describe Liturgia::SantoCancaoNovaClient do
  let(:calendario) { file_fixture("santo/calendario.html").read }
  let(:pagina) { file_fixture("santo/pagina_santo.html").read }

  before do
    Rails.cache.clear
    allow(Liturgia::Http).to receive(:post_form).and_return(calendario)
    allow(Liturgia::Http).to receive(:get).and_return(pagina)
  end

  it "usa o título do post, a og:image e o início do artigo" do
    santo = described_class.buscar(Date.new(2026, 12, 3))

    expect(santo.nome).to eq("São Francisco Xavier, grande propagador do Evangelho")
    expect(santo.imagem_url).to include("São-Francisco-Xavier.jpg")
    expect(santo.descricao.length).to be >= 40
    expect(Liturgia::Http).to have_received(:get).with(a_string_including("sDia=3&sMes=12&sAno=2026"))
  end

  it "levanta erro quando o dia não tem link no calendário" do
    expect { described_class.buscar(Date.new(2026, 12, 4)) }.to raise_error(Liturgia::Erro, /não encontrado/)
  end
end
