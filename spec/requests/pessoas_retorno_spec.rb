# frozen_string_literal: true

require "rails_helper"

# Voltar, Cancelar e Salvar devem manter a busca, os filtros e a página da lista de pessoas.
RSpec.describe "Pessoas: retorno à lista", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:pessoa) { Pessoa.create!(nome: "Zuleide Retorno", instituicao: inst) }
  let(:lista) { "/admin/pessoas?status=ativo&q=Zuleide&page=1" }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def hrefs(html = response.body)
    Nokogiri::HTML(html).css("a").map { |a| a["href"] }
  end

  it "a lista repassa a própria URL nos links da linha e em Nova pessoa" do
    get "/admin/pessoas", params: { status: "ativo", q: "Zuleide" }
    esperado = CGI.escape(request.fullpath)
    expect(hrefs).to include(a_string_including("/admin/pessoas/#{pessoa.id}?return_to=#{esperado}"))
    expect(hrefs).to include(a_string_including("/admin/pessoas/new?return_to=#{esperado}"))
  end

  it "o detalhe volta para a lista filtrada e repassa o retorno em Editar" do
    get admin_pessoa_path(pessoa, return_to: lista)
    expect(hrefs).to include(lista)
    expect(hrefs).to include(a_string_including("/admin/pessoas/#{pessoa.id}/edit?return_to="))
  end

  it "o formulário guarda o retorno e o Cancelar volta ao detalhe com ele" do
    get edit_admin_pessoa_path(pessoa, return_to: lista)
    doc = Nokogiri::HTML(response.body)
    expect(doc.at_css("input[name=return_to]")["value"]).to eq(lista)
    expect(hrefs).to include("/admin/pessoas/#{pessoa.id}?return_to=#{CGI.escape(lista)}")
    expect(doc.css("main h1").size).to eq(1)
  end

  it "salvar mantém o retorno" do
    patch admin_pessoa_path(pessoa), params: { return_to: lista, pessoa: { nome: "Zuleide Nova" } }
    expect(response).to redirect_to("/admin/pessoas/#{pessoa.id}?return_to=#{CGI.escape(lista)}")
  end

  it "erro ao salvar mantém o retorno no formulário" do
    patch admin_pessoa_path(pessoa), params: { return_to: lista, pessoa: { nome: "" } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(Nokogiri::HTML(response.body).at_css("input[name=return_to]")["value"]).to eq(lista)
  end

  it "excluir volta para a lista filtrada" do
    delete admin_pessoa_path(pessoa), params: { return_to: lista }
    expect(response).to redirect_to(lista)
  end

  it "ignora retorno que não seja a lista de pessoas" do
    get admin_pessoa_path(pessoa, return_to: "//evil.com")
    expect(hrefs).to include("/admin/pessoas")
    get admin_pessoa_path(pessoa, return_to: "/admin/users")
    expect(Nokogiri::HTML(response.body).css("main a").map { |a| a["href"] }).not_to include("/admin/users")
    delete admin_pessoa_path(pessoa), params: { return_to: "https://evil.com" }
    expect(response).to redirect_to("/admin/pessoas")
  end

  it "sem retorno, as URLs ficam limpas" do
    get admin_pessoa_path(pessoa)
    expect(hrefs).to include("/admin/pessoas/#{pessoa.id}/edit")
  end

  it "Editar de quem é ministro diz que edita o ministro" do
    ministro = Ministro.create!(nome: "Min Retorno", nascimento_dia: 1, nascimento_mes: 1)
    get admin_pessoa_path(ministro.pessoa)
    expect(response.body).to include("Editar ministro")
  end
end
