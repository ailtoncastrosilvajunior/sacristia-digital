# frozen_string_literal: true

module Admin
  class TipoServicosController < Admin::BaseController
    include Admin::RetornoParaLista

    before_action :set_tipo_servico, only: [:show, :edit, :update, :destroy]

    def index
      scope = busca_em(scoped(TipoServico), %w[nome])
      scope = scope.where(ativo: params[:status] == "ativo") if %w[ativo inativo].include?(params[:status])
      scope = scope.where(tipo_escala: params[:tipo_escala]) if TipoServico::TIPOS_ESCALA.include?(params[:tipo_escala])
      @tipo_servicos = scope.order(:tipo_escala, :nome).page(params[:page])
    end

    def show
      @eventos_ct = @tipo_servico.evento_escalas.count
    end

    def new
      @tipo_servico = TipoServico.new
    end

    def create
      @tipo_servico = TipoServico.new(tipo_servico_params)
      if @tipo_servico.save
        redirect_to registro_com_retorno_path(@tipo_servico), notice: "Tipo de serviço cadastrado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @tipo_servico.update(tipo_servico_params)
        redirect_to registro_com_retorno_path(@tipo_servico), notice: "Tipo de serviço atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @tipo_servico.destroy
        redirect_to lista_path, notice: "Tipo de serviço removido com sucesso."
      else
        redirect_to registro_com_retorno_path(@tipo_servico),
                    alert: "Este tipo de serviço já foi usado na escala e não pode ser excluído. Marque como inativo."
      end
    end

    private

    def lista_base_path = admin_tipo_servicos_path

    def set_tipo_servico
      @tipo_servico = find_scoped!(TipoServico, params[:id])
    end

    def tipo_servico_params
      params.require(:tipo_servico).permit(:nome, :tipo_escala, :cor_etiqueta, :ativo)
    end
  end
end
