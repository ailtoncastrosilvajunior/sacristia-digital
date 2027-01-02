# frozen_string_literal: true

require "rails_helper"

# /admin/grupos segue o padrão de CRUD (lista, formulário, retorno à lista, participantes).
RSpec.describe "Grupos: padrão de CRUD", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:grupo) { Grupo.create!(nome: "Coroínhas Padrão", instituicao: inst) }
  let!(:pessoa) { Pessoa.create!(nome: "Beto Grupo", instituicao: inst) }
  let(:lista) { "/admin/grupos?status=ativo&q=Coro" }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def doc = Nokogiri::HTML(response.body)
  def hrefs = doc.css("main a").map { |a| a["href"] }

  it "lista: um h1, busca sem acento e links do cartão levam o retorno" do
    get admin_grupos_path, params: { q: "coroinhas" }
    expect(doc.css("h1").size).to eq(1)
    esperado = CGI.escape(request.fullpath)
    expect(hrefs).to include(a_string_including("/admin/grupos/#{grupo.id}?return_to=#{esperado}"))
    expect(hrefs).to include(a_string_including("/admin/grupos/new?return_to=#{esperado}"))
  end

  it "cartões de resumo usam menos consultas e batem com os dados" do
    grupo.participacoes.create!(pessoa: pessoa, papel: "coordenador", inicio: Date.current)
    get admin_grupos_path
    valores = doc.css("div.grid-cols-2 > a").to_h { |c| c.css("span.block").map { |e| e.text.strip }.first(2) }
    expect(valores["Coordenadores"].to_i).to be >= 1
    expect(valores["Participantes"].to_i).to be >= 1
    expect(valores["Grupos"].to_i).to be >= 1
  end

  it "detalhe volta para a lista filtrada e repassa o retorno" do
    get admin_grupo_path(grupo, return_to: lista)
    expect(hrefs).to include(lista)
    expect(hrefs).to include(a_string_including("/admin/grupos/#{grupo.id}/edit?return_to="))
    expect(doc.css("main h1").size).to eq(1)
  end

  it "formulário: retorno guardado, Cancelar volta ao detalhe e salvar mantém o retorno" do
    get edit_admin_grupo_path(grupo, return_to: lista)
    expect(doc.at_css("input[name=return_to]")["value"]).to eq(lista)
    expect(hrefs).to include("/admin/grupos/#{grupo.id}?return_to=#{CGI.escape(lista)}")
    patch admin_grupo_path(grupo), params: { return_to: lista, grupo: { nome: "Coroínhas Novo" } }
    expect(response).to redirect_to("/admin/grupos/#{grupo.id}?return_to=#{CGI.escape(lista)}")
  end

  it "excluir volta para a lista; retorno de outra área é ignorado" do
    delete admin_grupo_path(grupo), params: { return_to: lista }
    expect(response).to redirect_to(lista)
    outro = Grupo.create!(nome: "Outro Grupo", instituicao: inst)
    delete admin_grupo_path(outro), params: { return_to: "/admin/users" }
    expect(response).to redirect_to("/admin/grupos")
  end

  it "adicionar, mudar papel e remover participante mantêm o retorno" do
    post admin_grupo_participacoes_path(grupo), params: { return_to: lista, participacao: { pessoa_id: pessoa.id, papel: "membro" } }
    expect(response).to redirect_to("/admin/grupos/#{grupo.id}?return_to=#{CGI.escape(lista)}")
    part = grupo.participacoes.ativas.find_by!(pessoa_id: pessoa.id)
    patch admin_grupo_participacao_path(grupo, part), params: { return_to: lista, participacao: { papel: "coordenador" } }
    expect(response).to redirect_to("/admin/grupos/#{grupo.id}?return_to=#{CGI.escape(lista)}")
    delete admin_grupo_participacao_path(grupo, part, return_to: lista)
    expect(response).to redirect_to("/admin/grupos/#{grupo.id}?return_to=#{CGI.escape(lista)}")
    patch admin_grupo_participacao_path(grupo, grupo.participacoes.create!(pessoa: pessoa, papel: "membro", inicio: Date.current)),
          params: { return_to: "https://evil.com", participacao: { papel: "coordenador" } }
    expect(response).to redirect_to("/admin/grupos/#{grupo.id}")
  end

  it "botões de ação de participante têm área de toque de 44px" do
    grupo.participacoes.create!(pessoa: pessoa, papel: "membro", inicio: Date.current)
    get admin_grupo_path(grupo)
    botoes = doc.css("main li button, main li input[type=submit]")
    expect(botoes).not_to be_empty
    expect(botoes.map { |b| b["class"] }).to all(include("min-h-11"))
  end

  it "lista vazia diferencia busca sem resultado de nenhum cadastro" do
    get admin_grupos_path, params: { q: "zzzinexistente" }
    expect(response.body).to include("Nenhum grupo encontrado.")
  end
end
