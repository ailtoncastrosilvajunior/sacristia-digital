# frozen_string_literal: true

# Cadastro único de gente da instituição. Login (User) e perfil MESC (Ministro) apontam para cá.
# Quando há Ministro, ele é a fonte dos dados pessoais e a Pessoa é atualizada a partir dele.
class Pessoa < ApplicationRecord
  include InstituicaoScoped
  include NascimentoParcial

  has_one :ministro
  has_many :users
  has_many :participacoes, dependent: :destroy
  has_many :grupos, through: :participacoes

  before_validation :normalizar

  validates :nome, presence: true
  # Só nas telas: dados antigos de ministros não podem travar a sincronização.
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true, on: :cadastro

  scope :ativas, -> { where(ativo: true) }
  scope :ordenadas_por_nome, -> { order(:nome) }

  def self.normalizar_telefone(valor)
    valor.to_s.gsub(/\D/, "").sub(/\A55(\d{10,11})\z/, '\1').presence
  end

  # Cadastros parecidos com o que está sendo criado: mesmo telefone ou mesmo nome (sem acento/maiúsculas).
  def self.possiveis_duplicadas(pessoa, base: all)
    condicoes = ["#{BuscaTexto.sql('pessoas.nome')} = :nome"]
    valores = { nome: BuscaTexto.normalizar(pessoa.nome) }
    if pessoa.telefone_normalizado.present?
      condicoes << "pessoas.telefone_normalizado = :telefone"
      valores[:telefone] = pessoa.telefone_normalizado
    end
    base.where(condicoes.join(" OR "), valores).where.not(id: pessoa.id).ordenadas_por_nome.limit(5)
  end

  # Pode excluir quem não tem login nem cadastro de ministro.
  def removivel?
    ministro.nil? && users.none?
  end

  private

  def normalizar
    self.nome = nome.to_s.squish
    self.email = email.to_s.strip.downcase.presence
    self.telefone = telefone.to_s.strip.presence
    self.telefone_normalizado = self.class.normalizar_telefone(telefone)
  end
end
