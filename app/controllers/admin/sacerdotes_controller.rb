# frozen_string_literal: true

module Admin
  class SacerdotesController < Admin::BaseController
    include Admin::RetornoParaLista

    before_action :set_sacerdote, only: [:show, :edit, :update, :destroy]

    def index
      scope = busca_em(scoped(Sacerdote), %w[nome email telefone])
      scope = scope.where(ativo: params[:status] == "ativo") if %w[ativo inativo].include?(params[:status])
      scope = scope.where(forma_esportula: params[:forma_esportula]) if Sacerdote::FORMAS_ESPORTULA.include?(params[:forma_esportula])
      @sacerdotes = scope.ordenados_por_nome.page(params[:page])
    end

    def show
      registros = @sacerdote.registro_esportulas
      @celebracoes = @sacerdote.evento_escalas.count
      @esportulas_total, @total_recebido = registros.pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(SUM(valor), 0)"))
      @ultimas_esportulas = registros.order(data: :desc).limit(10).to_a
    end

    def new
      @sacerdote = Sacerdote.new
    end

    def create
      @sacerdote = Sacerdote.new(sacerdote_params)
      if @sacerdote.save
        redirect_to registro_com_retorno_path(@sacerdote), notice: "Sacerdote cadastrado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @sacerdote.update(sacerdote_params)
        redirect_to registro_com_retorno_path(@sacerdote), notice: "Sacerdote atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @sacerdote.destroy
      redirect_to lista_path, notice: "Sacerdote removido com sucesso."
    end

    private

    def lista_base_path = admin_sacerdotes_path

    def set_sacerdote
      @sacerdote = find_scoped!(Sacerdote, params[:id])
    end

    def sacerdote_params
      params.require(:sacerdote).permit(:nome, :email, :telefone, :forma_esportula, :valor_esportula_padrao, :ativo)
    end
  end
end
