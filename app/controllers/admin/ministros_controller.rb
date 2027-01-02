# frozen_string_literal: true

module Admin
  class MinistrosController < Admin::BaseController
    include Admin::RetornoParaLista

    before_action :set_ministro, only: [:show, :edit, :update, :destroy]

    def index
      scope = busca_em(scoped(Ministro), %w[nome nome_completo email telefone])
      scope = scope.where(ativo: params[:status] == "ativo") if %w[ativo inativo].include?(params[:status])
      scope = scope.where(sexo: params[:sexo]) if Ministro::SEXOS.include?(params[:sexo])
      @ministros = scope.ordenados_por_nome
    end

    COMPETENCIAS_VISIVEIS = 3

    def show
      # Uma única query (+ preloads) para todos os serviços do ministro; agrupa por competência em memória.
      eventos = @ministro.evento_escalas
                         .includes(:competencia_mensal, :tipo_servico, :sacerdote, escala_ministros: :ministro)
                         .por_data.to_a
      por_competencia = eventos.group_by(&:competencia_mensal)
      @competencias_servicos = por_competencia.keys.sort_by { |c| [-c.ano, -c.mes] }
      @servicos_por_competencia = por_competencia
      hoje = Date.current
      @competencia_ativa = @competencias_servicos.first(COMPETENCIAS_VISIVEIS)
                                                 .find { |c| c.ano == hoje.year && c.mes == hoje.month } ||
                           @competencias_servicos.first
      @competencias_visiveis = COMPETENCIAS_VISIVEIS
    end

    def new
      @ministro = Ministro.new
    end

    def create
      @ministro = Ministro.new(ministro_params)
      if @ministro.save
        redirect_to registro_com_retorno_path(@ministro), notice: "Ministro cadastrado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @ministro.update(ministro_params)
        redirect_to registro_com_retorno_path(@ministro), notice: "Ministro atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @ministro.destroy
      redirect_to lista_path, notice: "Ministro removido com sucesso."
    end

    private

    def lista_base_path = admin_ministros_path

    def set_ministro
      @ministro = scoped(Ministro).includes(:user).find(params[:id])
    end

    def ministro_params
      params.require(:ministro).permit(:nome, :nome_completo, :email, :telefone, :sexo, :ativo, :observacoes,
                                       :nascimento_dia, :nascimento_mes, :nascimento_ano, :exibir_ano_nascimento)
    end
  end
end
