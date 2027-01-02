# frozen_string_literal: true

require "rails_helper"

# Barra de busca + drawer de filtros compartilhados pelas listagens do admin.
RSpec.describe "Barra de busca e filtros das listagens", type: :request do
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  it "dá rótulo à busca e marca o drawer como diálogo acessível" do
    get admin_pessoas_path

    expect(response).to have_http_status(:ok)
    html = Nokogiri::HTML(response.body)

    busca = html.at_css("input[name=q]")
    expect(busca["aria-label"]).to eq("Buscar pessoas")
    expect(busca["class"]).to include("text-base") # 16px no celular: sem zoom automático no iPhone

    painel = html.at_css("#filtros-painel")
    expect(painel["role"]).to eq("dialog")
    expect(painel["aria-modal"]).to eq("true")
    expect(html.at_css("##{painel['aria-labelledby']}").text).to eq("Filtros")

    botao = html.at_css("button[aria-controls=filtros-painel]")
    expect(botao["aria-expanded"]).to eq("false")
    expect(botao["data-drawer-target"]).to eq("trigger")

    expect(html.css("form[data-turbo-frame=lista] svg").map { |s| s["aria-hidden"] }.uniq).to eq(["true"])
  end

  it "renderiza a barra com rótulo próprio em todas as listagens que a usam" do
    {
      admin_grupos_path => "Buscar grupos",
      admin_ministros_path => "Buscar ministros",
      admin_sacerdotes_path => "Buscar sacerdotes",
      admin_tipo_servicos_path => "Buscar tipos de serviço",
      admin_users_path => "Buscar usuários",
      admin_solicitacao_cadastros_path => "Buscar solicitações de cadastro",
      admin_calendario_base_index_path => "Buscar no calendário base",
      admin_registros_esportula_index_path => "Buscar espórtulas"
    }.each do |caminho, rotulo|
      get caminho
      expect(response).to have_http_status(:ok), "#{caminho}: #{response.status}"
      expect(Nokogiri::HTML(response.body).at_css("input[name=q]")["aria-label"]).to eq(rotulo)
    end
  end

  it "mantém a busca funcionando dentro do frame da lista" do
    Pessoa.create!(nome: "Conceição Teste", instituicao_id: Instituicao.find_by!(slug: "facedecristo").id)

    get admin_pessoas_path(q: "conceição"), headers: { "Turbo-Frame" => "lista" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Conceição Teste")
  end
end
