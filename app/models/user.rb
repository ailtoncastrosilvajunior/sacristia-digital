# frozen_string_literal: true

class User < ApplicationRecord
  include InstituicaoScoped
  include PessoaDoUsuario

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :trackable

  belongs_to :ministro, optional: true
  belongs_to :sacerdote, optional: true

  PERFIS_VALIDOS = %w[admin coordenador ministro sacerdote escala_extra].freeze

  before_validation :normalizar_perfis
  before_validation :sincronizar_vinculos_perfis

  validate :perfis_devem_ser_validos
  validate :pelo_menos_um_perfil
  validates :nome, presence: true, if: -> { admin? || coordenador? || escala_extra? }
  validates :ministro, presence: true, if: -> { ministro? }
  validates :sacerdote, presence: true, if: -> { sacerdote? }
  validates :email, presence: true, if: :email_required?
  validates :email, format: { with: Devise.email_regexp, allow_blank: true, if: :devise_will_save_change_to_email? }
  validates :email, uniqueness: { scope: :instituicao_id, case_sensitive: false, allow_blank: true,
                                  if: :devise_will_save_change_to_email? }
  validates :password, presence: true, if: :password_required?
  validates :password, confirmation: true, if: :password_required?
  validates :password, length: { within: Devise.password_length }, allow_blank: true

  scope :com_perfil, ->(p) { where("perfis @> ARRAY[?]::varchar[]", [p]) }

  def self.find_for_database_authentication(warden_conditions)
    inst = Current.instituicao
    return nil unless inst

    email = warden_conditions[:email].to_s.downcase.strip
    da_instituicao_atual.where("LOWER(email) = ?", email).first
  end
  scope :admins, -> { com_perfil("admin") }
  scope :coordenadores, -> { com_perfil("coordenador") }
  scope :ministros, -> { com_perfil("ministro") }
  scope :escala_extra, -> { com_perfil("escala_extra") }

  def admin?
    perfis.include?("admin")
  end

  def coordenador?
    perfis.include?("coordenador")
  end

  def ministro?
    perfis.include?("ministro")
  end

  def sacerdote?
    perfis.include?("sacerdote")
  end

  def escala_extra?
    perfis.include?("escala_extra")
  end

  def perfis_labels
    perfis.map { |p| I18n.t("activerecord.attributes.user.perfis_labels.#{p}", default: p.humanize) }
  end

  def pode_gerenciar_tudo?
    admin?
  end

  def pode_gerenciar_escalas?
    admin? || coordenador?
  end

  def pode_gerenciar_eventos_extra?
    admin? || escala_extra?
  end

  def pode_ver_propria_agenda?
    true
  end

  def pode_acessar_dashboard_ministro?
    return true if ministro?
    return true if ministro.present? && (admin? || coordenador?)

    false
  end

  def perfil_principal_redirect
    return :admin if admin?
    return :coordenador if coordenador?
    return :ministro if pode_acessar_dashboard_ministro?
    return :sacerdote if sacerdote?
    return :escala_extra if escala_extra?

    :admin
  end

  def email_required?
    true
  end

  def password_required?
    !persisted? || !password.nil? || !password_confirmation.nil?
  end

  def devise_will_save_change_to_email?
    will_save_change_to_email?
  end

  private

  def normalizar_perfis
    self.perfis = Array(perfis).map(&:to_s).map(&:strip).reject(&:blank?).uniq.sort
  end

  def sincronizar_vinculos_perfis
    self.ministro_id = nil unless ministro? || admin? || coordenador?
    self.sacerdote_id = nil unless sacerdote?
  end

  def perfis_devem_ser_validos
    invalidos = perfis - PERFIS_VALIDOS
    errors.add(:base, "Perfis inválidos: #{invalidos.join(', ')}") if invalidos.any?
  end

  def pelo_menos_um_perfil
    errors.add(:perfis, :blank) if perfis.blank?
  end
end
