# frozen_string_literal: true

require "rails_helper"

# /admin/sacerdotes segue o padrão de CRUD (lista, formulário, retorno à lista, detalhe).
RSpec.describe "Sacerdotes: padrão de CRUD", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:padre) { Sacerdote.create!(nome: "Pe. João Padrão", instituicao: inst) }
  let(:lista) { "/admin/sacerdotes?status=ativo&q=Padr" }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def doc = Nokogiri::HTML(response.body)
  def hrefs = doc.css("main a").map { |a| a["href"] }

  it "lista: um h1, busca sem acento e links da linha levam o retorno" do
    get admin_sacerdotes_path, params: { q: "joao padrao" }
    expect(doc.css("h1").size).to eq(1)
    esperado = CGI.escape(request.fullpath)
    expect(hrefs).to include(a_string_including("/admin/sacerdotes/#{padre.id}?return_to=#{esperado}"))
    expect(doc.css("ul.divide-y li").size).to eq(1)
  end

  it "lista vazia diferencia busca sem resultado de nenhum cadastro" do
    get admin_sacerdotes_path, params: { q: "zzzinexistente" }
    expect(response.body).to include("Nenhum sacerdote encontrado.")
  end

  it "detalhe: um h1, indicadores corretos, volta para a lista filtrada" do
    get admin_sacerdote_path(padre, return_to: lista)
    expect(doc.css("main h1").size).to eq(1)
    expect(hrefs).to include(lista)
    expect(hrefs).to include(a_string_including("/admin/sacerdotes/#{padre.id}/edit?return_to="))
    expect(doc.at_css("main").text).to include("Nenhuma espórtula registrada.")
  end

  it "formulário novo com erro: erro no campo, resumo, guarda o retorno e explica a forma de espórtula" do
    post admin_sacerdotes_path, params: { return_to: lista, sacerdote: { nome: "", valor_esportula_padrao: "-1", forma_esportula: "por_missa" } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(doc.at_css("[data-resumo-erros]")).to be_present
    expect(doc.at_css("#sacerdote_nome[aria-invalid=true]")).to be_present
    expect(doc.at_css("input[name=return_to]")["value"]).to eq(lista)
    expect(doc.at_css("main form")["data-controller"]).to include("form-guard")
    expect(response.body).to include("Por missa: a espórtula é paga na hora")
  end

  it "salvar e excluir mantêm o retorno; retorno de outra área é ignorado" do
    patch admin_sacerdote_path(padre), params: { return_to: lista, sacerdote: { nome: "Pe. João Novo" } }
    expect(response).to redirect_to("/admin/sacerdotes/#{padre.id}?return_to=#{CGI.escape(lista)}")
    delete admin_sacerdote_path(padre), params: { return_to: lista }
    expect(response).to redirect_to(lista)
    outro = Sacerdote.create!(nome: "Pe. Outro", instituicao: inst)
    delete admin_sacerdote_path(outro), params: { return_to: "/admin/users" }
    expect(response).to redirect_to("/admin/sacerdotes")
  end
end
