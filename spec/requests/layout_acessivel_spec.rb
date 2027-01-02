# frozen_string_literal: true

require "rails_helper"

# Acabamento de acessibilidade do layout do admin (etapa 6).
RSpec.describe "Layout admin: acessibilidade", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:admin) { User.create!(email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: %w[admin], nome: "Admin") }
  let!(:pessoa) { Pessoa.create!(nome: "Ana Layout", instituicao: inst) }

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  def doc = Nokogiri::HTML(response.body)

  it "cada página de Pessoas tem um único h1 e o link de pular para o conteúdo" do
    [admin_pessoas_path, admin_pessoa_path(pessoa), new_admin_pessoa_path, edit_admin_pessoa_path(pessoa)].each do |caminho|
      get caminho
      expect(doc.css("h1").size).to eq(1), "#{caminho} tem #{doc.css('h1').size} h1"
      pular = doc.at_css("a[href='#conteudo']")
      expect(pular&.text).to eq("Pular para o conteúdo")
      expect(doc.at_css("main#conteudo")["tabindex"]).to eq("-1")
    end
  end

  it "rótulos compartilhados não usam mais 11px e os chips de grupo têm área de toque maior" do
    grupo = Grupo.create!(nome: "Grupo Layout", instituicao: inst)
    grupo.participacoes.create!(pessoa: pessoa, papel: "membro", inicio: Date.current)
    get admin_pessoas_path
    expect(response.body).not_to include("text-[11px] font-bold uppercase")
    chip = doc.css("a").find { |a| a.text.include?("Grupo Layout") }
    expect(chip["class"]).to include("py-1.5")
  end

  it "o CSS respeita prefers-reduced-motion" do
    css = File.read(Rails.root.join("app/assets/builds/tailwind.css"))
    expect(css).to include("prefers-reduced-motion")
  end
end
