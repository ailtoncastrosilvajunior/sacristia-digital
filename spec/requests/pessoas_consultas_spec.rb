# frozen_string_literal: true

require "rails_helper"

# A listagem de pessoas não pode fazer uma consulta por pessoa (N+1).
RSpec.describe "Pessoas: consultas da listagem", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def consultas_ao_listar
    get admin_pessoas_path # aquece caches (schema, sessão)
    total = 0
    contar = ->(*, payload) { total += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached] }
    ActiveSupport::Notifications.subscribed(contar, "sql.active_record") { get admin_pessoas_path }
    expect(response).to have_http_status(:ok)
    total
  end

  def criar_pessoas(qtd)
    grupo = Grupo.create!(nome: "Grupo #{SecureRandom.hex(3)}", instituicao: inst)
    qtd.times do |i|
      com_ministro = i.even?
      pessoa = if com_ministro
                 Ministro.create!(nome: "Min #{SecureRandom.hex(3)}", nascimento_dia: 1, nascimento_mes: 1).pessoa
               else
                 Pessoa.create!(nome: "Pes #{SecureRandom.hex(3)}", instituicao: inst)
               end
      grupo.participacoes.create!(pessoa: pessoa, papel: "membro", inicio: Date.current)
    end
  end

  def cartoes_de_resumo
    get admin_pessoas_path
    Nokogiri::HTML(response.body).css("div.grid-cols-2 > a").to_h do |cartao|
      rotulo, valor = cartao.css("span.block").map { |el| el.text.strip }
      [rotulo, valor.to_i]
    end
  end

  it "mostra nos cartões de resumo os mesmos números das contagens separadas" do
    antes = cartoes_de_resumo # já existe a pessoa do usuário admin

    grupo = Grupo.create!(nome: "Grupo resumo", instituicao: inst)
    coord = Pessoa.create!(nome: "Coord", telefone: "(85) 99999-1234", instituicao: inst)
    Pessoa.create!(nome: "Inativa sem fone", ativo: false, instituicao: inst)
    membro = Pessoa.create!(nome: "Membro sem fone", instituicao: inst)
    grupo.participacoes.create!(pessoa: coord, papel: "coordenador", inicio: Date.current)
    grupo.participacoes.create!(pessoa: membro, papel: "membro", inicio: Date.current)

    depois = cartoes_de_resumo

    expect(depois.keys).to eq(["Pessoas", "Ativas", "Coordenadores", "Sem telefone"])
    expect(depois["Pessoas"] - antes["Pessoas"]).to eq(3)
    expect(depois["Ativas"] - antes["Ativas"]).to eq(2)
    expect(depois["Coordenadores"] - antes["Coordenadores"]).to eq(1)
    expect(depois["Sem telefone"] - antes["Sem telefone"]).to eq(2)
  end

  it "faz o mesmo número de consultas com 2 ou 8 pessoas na página" do
    criar_pessoas(2)
    com_poucas = consultas_ao_listar
    criar_pessoas(6)
    com_mais = consultas_ao_listar

    expect(com_mais).to eq(com_poucas)
  end
end
