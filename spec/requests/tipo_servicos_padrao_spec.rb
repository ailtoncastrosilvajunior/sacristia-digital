# frozen_string_literal: true

require "rails_helper"

# /admin/tipo-servicos segue o padrão de CRUD (lista, formulário, retorno à lista, detalhe).
RSpec.describe "Tipos de serviço: padrão de CRUD", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:tipo) { TipoServico.create!(nome: "Missa Dominical Padrão", tipo_escala: "ordinaria", instituicao: inst) }
  let(:lista) { "/admin/tipo-servicos?status=ativo&q=Domin" }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def doc = Nokogiri::HTML(response.body)
  def hrefs = doc.css("main a").map { |a| a["href"] }

  def usar_na_escala(tipo_servico)
    competencia = CompetenciaMensal.create!(ano: 2098, mes: 1, instituicao: inst)
    competencia.evento_escalas.create!(tipo_servico: tipo_servico, data: Date.new(2098, 1, 5), horario: "09:00")
  end

  it "lista: um h1, busca sem acento e links da linha levam o retorno" do
    get admin_tipo_servicos_path, params: { q: "padrao" }
    expect(doc.css("h1").size).to eq(1)
    esperado = CGI.escape(request.fullpath)
    expect(hrefs).to include(a_string_including("/admin/tipo-servicos/#{tipo.id}?return_to=#{esperado}"))
    expect(doc.css("ul.divide-y li").size).to eq(1)
  end

  it "lista vazia diferencia busca sem resultado de nenhum cadastro" do
    get admin_tipo_servicos_path, params: { q: "zzzinexistente" }
    expect(response.body).to include("Nenhum tipo de serviço encontrado.")
  end

  it "detalhe: um h1, volta para a lista filtrada e oferece Excluir quando não há uso" do
    get admin_tipo_servico_path(tipo, return_to: lista)
    expect(doc.css("main h1").size).to eq(1)
    expect(hrefs).to include(lista)
    expect(doc.css("main form input[name=_method][value=delete]")).not_to be_empty
  end

  it "detalhe de tipo já usado não oferece Excluir e explica" do
    usar_na_escala(tipo)
    get admin_tipo_servico_path(tipo)
    expect(doc.css("main form input[name=_method][value=delete]")).to be_empty
    expect(response.body).to include("não pode ser excluído")
  end

  it "excluir tipo já usado não diz que removeu: avisa e mantém" do
    usar_na_escala(tipo)
    expect { delete admin_tipo_servico_path(tipo, params: { return_to: lista }) }.not_to change(TipoServico, :count)
    expect(response).to redirect_to("/admin/tipo-servicos/#{tipo.id}?return_to=#{CGI.escape(lista)}")
    follow_redirect!
    expect(response.body).to include("não pode ser excluído")
  end

  it "formulário com erro: erro no campo, resumo, retorno guardado, cor como campo do padrão" do
    post admin_tipo_servicos_path, params: { return_to: lista, tipo_servico: { nome: "", tipo_escala: "extra", cor_etiqueta: "#112233" } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(doc.at_css("[data-resumo-erros]")).to be_present
    expect(doc.at_css("#tipo_servico_nome[aria-invalid=true]")).to be_present
    expect(doc.at_css("input[name=return_to]")["value"]).to eq(lista)
    expect(doc.at_css("#tipo_servico_cor_etiqueta")["class"]).to include("h-11")
    expect(doc.at_css("main form")["data-controller"]).to include("form-guard")
  end

  it "salvar e excluir mantêm o retorno; retorno de outra área é ignorado" do
    patch admin_tipo_servico_path(tipo), params: { return_to: lista, tipo_servico: { nome: "Missa Nova" } }
    expect(response).to redirect_to("/admin/tipo-servicos/#{tipo.id}?return_to=#{CGI.escape(lista)}")
    delete admin_tipo_servico_path(tipo), params: { return_to: lista }
    expect(response).to redirect_to(lista)
    outro = TipoServico.create!(nome: "Outro Tipo", tipo_escala: "extra", instituicao: inst)
    delete admin_tipo_servico_path(outro), params: { return_to: "/admin/users" }
    expect(response).to redirect_to("/admin/tipo-servicos")
  end
end
