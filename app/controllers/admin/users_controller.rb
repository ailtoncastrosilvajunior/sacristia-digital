# frozen_string_literal: true

module Admin
  class UsersController < Admin::BaseController
    before_action :set_user, only: [:show, :edit, :update, :destroy, :resetar_senha]

    def index
      scope = busca_em(scoped(User), %w[email nome])
      scope = scope.com_perfil(params[:perfil]) if User::PERFIS_VALIDOS.include?(params[:perfil])
      @users = scope.order(:email)
    end

    def show
    end

    def new
      @user = User.new(perfis: [])
    end

    def create
      @user = User.new(user_params)
      if @user.save
        redirect_to admin_user_path(@user), notice: "Usuário cadastrado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @user.update(user_params)
        redirect_to admin_user_path(@user), notice: "Usuário atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @user == current_user
        redirect_to admin_users_path, alert: "Você não pode excluir a si mesmo."
        return
      end
      @user.destroy
      redirect_to admin_users_path, notice: "Usuário removido."
    end

    def resetar_senha
      if @user.update(password: "123456", password_confirmation: "123456")
        redirect_to admin_user_path(@user), notice: "Senha de #{@user.email} redefinida para 123456."
      else
        redirect_to admin_user_path(@user), alert: "Não foi possível redefinir a senha: #{@user.errors.full_messages.to_sentence}"
      end
    end

    private

    def set_user
      @user = find_scoped!(User, params[:id])
    end

    def user_params
      p = params.require(:user).permit(:email, :nome, :password, :password_confirmation, :ministro_id, :sacerdote_id, perfis: [])
      p[:perfis] = Array(p[:perfis]).compact_blank
      p.delete(:password) if p[:password].blank?
      p.delete(:password_confirmation) if p[:password_confirmation].blank?
      p
    end
  end
end
