# frozen_string_literal: true

require "rails_helper"

# /admin/ministros segue o padrão de CRUD (lista, formulário, retorno à lista).
RSpec.describe "Ministros: padrão de CRUD", type: :request do
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:ministro) { Ministro.create!(nome: "Jose Padrao", nome_completo: "José Padrão da Silva", nascimento_dia: 5, nascimento_mes: 3) }
  let(:lista) { "/admin/ministros?status=ativo&q=Padr" }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def doc = Nokogiri::HTML(response.body)
  def hrefs = doc.css("main a").map { |a| a["href"] }

  it "lista: um h1, busca sem acento, links da linha levam o retorno" do
    get admin_ministros_path, params: { q: "JOSÉ padrão" }
    expect(doc.css("h1").size).to eq(1)
    esperado = CGI.escape(request.fullpath)
    expect(hrefs).to include(a_string_including("/admin/ministros/#{ministro.id}?return_to=#{esperado}"))
    expect(doc.css("ul.divide-y li").size).to eq(1)
  end

  it "lista vazia diferencia busca sem resultado de cadastro vazio" do
    get admin_ministros_path, params: { q: "zzzinexistente" }
    expect(response.body).to include("Nenhum ministro encontrado.")
  end

  it "detalhe volta para a lista filtrada e repassa o retorno em Editar" do
    get admin_ministro_path(ministro, return_to: lista)
    expect(hrefs).to include(lista)
    expect(hrefs).to include(a_string_including("/admin/ministros/#{ministro.id}/edit?return_to="))
    expect(doc.css("main h1").size).to eq(1)
  end

  it "formulário novo: erros ao lado do campo, resumo e campos obrigatórios marcados" do
    post admin_ministros_path, params: { return_to: lista, ministro: { nome: "", nascimento_dia: "", nascimento_mes: "" } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(doc.at_css("[data-resumo-erros]")).to be_present
    expect(doc.at_css("#ministro_nome[aria-invalid=true]")).to be_present
    expect(doc.at_css("input[name=return_to]")["value"]).to eq(lista)
    expect(doc.at_css("main form")["data-controller"]).to include("form-guard")
    expect(doc.css("main h1").size).to eq(1)
  end

  it "editar ministro antigo sem data não exige dia e mês no HTML" do
    antigo = Ministro.create!(nome: "Antigo Sem Data", nascimento_dia: 1, nascimento_mes: 1)
    antigo.update_columns(nascimento_dia: nil, nascimento_mes: nil)
    get edit_admin_ministro_path(antigo)
    expect(doc.at_css("#ministro_nascimento_dia")["required"]).to be_nil
    get new_admin_ministro_path
    expect(doc.at_css("#ministro_nascimento_dia")["required"]).to be_present
  end

  it "salvar e excluir mantêm o retorno" do
    patch admin_ministro_path(ministro), params: { return_to: lista, ministro: { nome: "Jose Novo" } }
    expect(response).to redirect_to("/admin/ministros/#{ministro.id}?return_to=#{CGI.escape(lista)}")
    delete admin_ministro_path(ministro), params: { return_to: lista }
    expect(response).to redirect_to(lista)
  end

  it "ignora retorno que não seja a lista de ministros" do
    delete admin_ministro_path(ministro), params: { return_to: "/admin/users" }
    expect(response).to redirect_to("/admin/ministros")
  end

  it "ministro com usuário avisa no e-mail que altera o login" do
    ministro.update!(email: "min#{SecureRandom.hex(3)}@example.com")
    User.create!(email: ministro.email, password: "senha1234", perfis: %w[ministro], nome: "M", ministro: ministro)
    get edit_admin_ministro_path(ministro)
    expect(response.body).to include("também altera o e-mail de login")
  end
end
