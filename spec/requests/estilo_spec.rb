# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Guia de estilo", type: :request do
  def criar_usuario(perfis, **attrs)
    User.create!({ email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: perfis }.merge(attrs))
  end

  before { host! "facedecristo.localhost" }

  it "mostra os componentes ao admin" do
    sign_in criar_usuario(%w[admin], nome: "Admin")
    get admin_estilo_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Guia de estilo", "Botões", "cartões de resumo que filtram", "Lista de entidades")
  end

  it "nega acesso a quem não é admin" do
    sign_in criar_usuario(%w[ministro], ministro: Ministro.create!(nome: "Ana", nascimento_dia: 1, nascimento_mes: 1))
    get admin_estilo_path

    expect(response).to redirect_to(root_path)
  end
end
