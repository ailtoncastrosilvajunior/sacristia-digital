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

  it "faz o mesmo número de consultas com 2 ou 8 pessoas na página" do
    criar_pessoas(2)
    com_poucas = consultas_ao_listar
    criar_pessoas(6)
    com_mais = consultas_ao_listar

    expect(com_mais).to eq(com_poucas)
  end
end
