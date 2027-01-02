# frozen_string_literal: true

require "rails_helper"

# Formulários do padrão de CRUD: erro ao lado do campo, resumo com link e proteção contra perda de dados.
RSpec.describe "Formulários: erros e proteções", type: :request do
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def pagina
    Nokogiri::HTML(response.body)
  end

  describe "Pessoa" do
    it "no formulário novo: marca o obrigatório, agrupa a data e liga a proteção de saída" do
      get new_admin_pessoa_path

      html = pagina
      expect(html.at_css("label[for=pessoa_nome]").text).to include("*")
      expect(html.at_css("fieldset legend").text).to eq("Data de nascimento")
      expect(html.css("#pessoa_nascimento_mes option").map(&:text)).to include("Janeiro", "Dezembro")
      expect(html.at_css("form[data-controller~=form-guard]")).to be_present
      expect(html.css("[aria-invalid]")).to be_empty
      expect(html.css("a[href='/admin/pessoas']").map { |a| a.text.strip }).to include("Cancelar")
    end

    it "com erro: mensagem junto do campo, tradução correta, resumo com link e valores preservados" do
      post admin_pessoas_path, params: { pessoa: { nome: "", nascimento_dia: 31, nascimento_mes: 2 } }

      expect(response).to have_http_status(:unprocessable_entity)
      html = pagina

      resumo = html.at_css("[data-resumo-erros]")
      expect(resumo["role"]).to eq("alert")
      expect(resumo["data-controller"]).to eq("form-errors-focus")
      expect(resumo.css("a").map { |a| a["href"] }).to include("#pessoa_nome", "#pessoa_nascimento_dia")

      nome = html.at_css("#pessoa_nome")
      expect(nome["aria-invalid"]).to eq("true")
      expect(nome["aria-describedby"]).to include("pessoa_nome_erro")
      expect(nome["class"]).to include("border-rose-500")
      expect(nome["class"]).not_to include("border-slate-300")
      expect(html.at_css("#pessoa_nome_erro").text).to start_with("Nome")

      expect(html.at_css("#pessoa_nascimento_dia")["aria-invalid"]).to eq("true")
      expect(html.at_css("#pessoa_nascimento_erro").text).to include("Dia do nascimento não existe neste mês")

      expect(html.at_css("#pessoa_nascimento_dia")["value"]).to eq("31")
      expect(html.at_css("#pessoa_nascimento_mes option[selected]").text).to eq("Fevereiro")
    end

    it "na edição, Cancelar volta para o detalhe da pessoa" do
      pessoa = Pessoa.create!(nome: "Maria", instituicao: Instituicao.find_by!(slug: "facedecristo"))

      get edit_admin_pessoa_path(pessoa)

      expect(pagina.css("a[href='#{admin_pessoa_path(pessoa)}']").map { |a| a.text.strip }).to include("Cancelar")
    end
  end

  describe "Página de estilo" do
    it "mostra o resumo de erros de exemplo sem roubar o foco da página" do
      get admin_estilo_path

      resumo = pagina.at_css("[data-resumo-erros]")
      expect(resumo).to be_present
      expect(resumo["data-controller"]).to be_nil
      expect(pagina.at_css("#pessoa_nascimento_erro")).to be_present
    end
  end

  describe "Grupo" do
    it "com erro: mesma proteção e mensagem ao lado do campo" do
      post admin_grupos_path, params: { grupo: { nome: "" } }

      expect(response).to have_http_status(:unprocessable_entity)
      html = pagina
      expect(html.at_css("#grupo_nome")["aria-invalid"]).to eq("true")
      expect(html.at_css("#grupo_nome_erro")).to be_present
      expect(html.at_css("form[data-controller~=form-guard]")).to be_present
    end
  end
end
