# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pessoas e grupos", type: :request do
  let(:inst) { Instituicao.find_by!(slug: "facedecristo") }
  let(:mesc) { Grupo.mesc(inst.id) }
  let(:admin) { criar_usuario(%w[admin], nome: "Admin") }

  def criar_usuario(perfis, **attrs)
    User.create!({ email: "u#{SecureRandom.hex(4)}@example.com", password: "senha1234", perfis: perfis }.merge(attrs))
  end

  def criar_ministro(**attrs)
    Ministro.create!({ nome: "Maria", nascimento_dia: 1, nascimento_mes: 1 }.merge(attrs))
  end

  def participacao_mesc(pessoa)
    mesc.participacoes.ativas.find_by(pessoa_id: pessoa.id)
  end

  before do
    host! "facedecristo.localhost"
    sign_in admin
  end

  describe "sincronização com o ministro" do
    it "cria a pessoa, normaliza o telefone e inclui no MESC" do
      ministro = criar_ministro(telefone: "+55 (85) 99999-1234")

      expect(ministro.pessoa.nome).to eq("Maria")
      expect(ministro.pessoa.telefone_normalizado).to eq("85999991234")
      expect(participacao_mesc(ministro.pessoa).papel).to eq("membro")
    end

    it "atualiza a pessoa e encerra a participação ao inativar" do
      ministro = criar_ministro
      ministro.update!(nome: "Maria José", ativo: false)

      expect(ministro.pessoa.reload).to have_attributes(nome: "Maria José", ativo: false)
      expect(participacao_mesc(ministro.pessoa)).to be_nil
    end

    it "usa a mesma pessoa no login do ministro" do
      ministro = criar_ministro(email: "maria@example.com")
      user = criar_usuario(%w[ministro], email: "maria@example.com", ministro: ministro)

      expect(user.reload.pessoa).to eq(ministro.pessoa)
      expect(Pessoa.where(email: "maria@example.com").count).to eq(1)
    end
  end

  describe "coordenação do MESC" do
    let(:ministro) { criar_ministro }
    let!(:user) { criar_usuario(%w[ministro], ministro: ministro) }

    it "dá e retira o acesso de coordenador pelo papel no grupo" do
      participacao = participacao_mesc(ministro.pessoa)

      patch admin_grupo_participacao_path(mesc, participacao), params: { participacao: { papel: "coordenador" } }
      expect(user.reload.coordenador?).to be(true)

      patch admin_grupo_participacao_path(mesc, participacao), params: { participacao: { papel: "membro" } }
      expect(user.reload.perfis).to eq(%w[ministro])
    end

    it "reflete o perfil do usuário no grupo" do
      user.update!(perfis: %w[ministro coordenador], nome: "Maria")

      expect(participacao_mesc(ministro.pessoa).papel).to eq("coordenador")
    end

    it "não remove participantes do MESC por aqui" do
      participacao = participacao_mesc(ministro.pessoa)

      delete admin_grupo_participacao_path(mesc, participacao)

      expect(participacao.reload.fim).to be_nil
    end
  end

  describe "telas" do
    it "cadastra pessoa e grupo, adiciona e encerra participação" do
      post admin_pessoas_path, params: { pessoa: { nome: "João", telefone: "85 98888-0000" } }
      pessoa = Pessoa.find_by!(nome: "João")
      post admin_grupos_path, params: { grupo: { nome: "Coral" } }
      grupo = Grupo.find_by!(nome: "Coral")

      post admin_grupo_participacoes_path(grupo), params: { participacao: { pessoa_id: pessoa.id, papel: "membro" } }
      expect(grupo.participacoes.ativas.count).to eq(1)

      [admin_pessoas_path, admin_pessoa_path(pessoa), edit_admin_pessoa_path(pessoa), new_admin_pessoa_path,
       admin_grupos_path, admin_grupo_path(grupo), admin_grupo_path(mesc), edit_admin_grupo_path(grupo),
       new_admin_grupo_path].each do |caminho|
        get caminho
        expect(response).to have_http_status(:ok), caminho
      end

      delete admin_grupo_participacao_path(grupo, grupo.participacoes.first)
      expect(grupo.participacoes.ativas).to be_empty
    end

    it "não expõe nem vincula pessoa de outra instituição" do
      outra = Instituicao.create!(slug: "outra-spec", nome: "Outra", tipo: "comunidade")
      alheia = Pessoa.create!(nome: "Alheia", instituicao: outra)
      grupo = Grupo.create!(nome: "Coral")

      get admin_pessoa_path(alheia)
      expect(response).to have_http_status(:not_found)

      sign_in admin # a sessão de teste se perde após o 404
      post admin_grupo_participacoes_path(grupo), params: { participacao: { pessoa_id: alheia.id, papel: "membro" } }
      expect(response).to have_http_status(:not_found)
      expect(grupo.participacoes).to be_empty
    end
  end
end
