# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pessoas: busca tolerante e aviso de duplicado", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def nomes_da_lista(q)
    get admin_pessoas_path, params: { q: q }
    Nokogiri::HTML(response.body).css("ul.divide-y li a span.font-medium").map { |e| e.text.strip }
  end

  describe "busca" do
    let!(:jose) { Pessoa.create!(nome: "José Açaí Xyz", telefone: "(85) 99999-1234", instituicao: inst) }
    let!(:outra) { Pessoa.create!(nome: "Maria Xyz", telefone: "+55 85 98888-0000", instituicao: inst) }

    it "ignora acentos e maiúsculas, nos dois sentidos" do
      expect(nomes_da_lista("jose acai")).to eq(["José Açaí Xyz"])
      expect(nomes_da_lista("JOSÉ AÇAÍ")).to eq(["José Açaí Xyz"])
    end

    it "acha telefone por dígitos, com ou sem máscara e com 55" do
      expect(nomes_da_lista("85999991234")).to eq(["José Açaí Xyz"])
      expect(nomes_da_lista("(85) 99999-1234")).to eq(["José Açaí Xyz"])
      expect(nomes_da_lista("99999")).to eq(["José Açaí Xyz"])
      expect(nomes_da_lista("5585988880000")).to eq(["Maria Xyz"])
    end

    it "continua achando por nome com termos que não são telefone" do
      expect(nomes_da_lista("xyz")).to contain_exactly("José Açaí Xyz", "Maria Xyz")
    end
  end

  describe "BuscaTexto" do
    it "normaliza igual no Ruby e no SQL" do
      texto = "ÁÀÂÃÄ éèêë ÍÌÎÏ óòôõö úùûü Çç Ññ"
      sql = ActiveRecord::Base.connection.select_value("SELECT #{BuscaTexto.sql('$$' + texto + '$$')}")
      expect(sql).to eq(BuscaTexto.normalizar(texto).gsub(/\s+/, " "))
    end
  end

  describe "cadastro duplicado" do
    let!(:existente) { Pessoa.create!(nome: "Luzia Repetida", telefone: "(85) 97777-0001", instituicao: inst) }
    let(:params_novos) { { pessoa: { nome: "Outra Pessoa", telefone: "85 97777-0001" } } }

    it "avisa e não grava quando o telefone já existe" do
      expect { post admin_pessoas_path, params: params_novos }.not_to change(Pessoa, :count)
      expect(response).to have_http_status(:unprocessable_entity)
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("[data-aviso-duplicada]").text).to include("Luzia Repetida")
      expect(doc.at_css("input[name=confirmar_duplicado]")["value"]).to eq("1")
      expect(doc.at_css("form input[type=submit]")["value"]).to eq("Cadastrar mesmo assim")
    end

    it "avisa quando só o nome é igual, sem acento e maiúsculas" do
      post admin_pessoas_path, params: { pessoa: { nome: "LÚZIA repetida" } }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("data-aviso-duplicada")
    end

    it "grava quando a pessoa confirma" do
      expect { post admin_pessoas_path, params: params_novos.merge(confirmar_duplicado: "1") }.to change(Pessoa, :count).by(1)
      expect(response).to have_http_status(:found)
    end

    it "não avisa quando não há parecida" do
      expect { post admin_pessoas_path, params: { pessoa: { nome: "Totalmente Nova" } } }.to change(Pessoa, :count).by(1)
    end

    it "com erro de validação mostra o erro, não o aviso" do
      post admin_pessoas_path, params: { pessoa: { nome: "", telefone: "85 97777-0001" } }
      expect(response.body).not_to include("data-aviso-duplicada")
      expect(response.body).to include("data-resumo-erros")
    end
  end
end
