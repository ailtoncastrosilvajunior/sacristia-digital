# frozen_string_literal: true

module Admin
  class PessoasController < Admin::BaseController
    before_action :set_pessoa, only: %i[show edit update destroy]
    before_action :editar_pelo_ministro, only: %i[edit update]

    def index
      base = scoped(Pessoa)
      sem_telefone = base.where(telefone_normalizado: nil)
      coordenadores = base.where(id: Participacao.ativas.where(papel: "coordenador").select(:pessoa_id))
      @resumo = { total: base.count, ativas: base.ativas.count,
                  coordenadores: coordenadores.count, sem_telefone: sem_telefone.count }

      scope = busca_em(base, %w[nome nome_completo email telefone])
      scope = scope.where(ativo: params[:status] == "ativo") if %w[ativo inativo].include?(params[:status])
      scope = scope.merge(sem_telefone) if params[:telefone] == "sem"
      scope = scope.merge(coordenadores) if params[:papel] == "coordenador"
      if params[:grupo_id].present?
        scope = scope.where(id: Participacao.ativas.where(grupo_id: params[:grupo_id]).select(:pessoa_id))
      end
      @grupos = scoped(Grupo).ordenados_por_nome
      @pessoas = scope.ordenadas_por_nome.preload(:ministro, participacoes: :grupo).page(params[:page])
    end

    def show
      @participacoes = @pessoa.participacoes.includes(:grupo).order(Arel.sql("fim IS NOT NULL"), inicio: :desc)
    end

    def new
      @pessoa = Pessoa.new
    end

    def create
      @pessoa = Pessoa.new(pessoa_params)
      if @pessoa.save(context: :cadastro)
        redirect_to admin_pessoa_path(@pessoa), notice: "Pessoa cadastrada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      @pessoa.assign_attributes(pessoa_params)
      if @pessoa.save(context: :cadastro)
        redirect_to admin_pessoa_path(@pessoa), notice: "Pessoa atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      return redirect_to admin_pessoa_path(@pessoa), alert: "Esta pessoa tem login ou cadastro de ministro e não pode ser excluída." unless @pessoa.removivel?

      @pessoa.destroy!
      redirect_to admin_pessoas_path, notice: "Pessoa removida com sucesso."
    end

    private

    def set_pessoa
      @pessoa = find_scoped!(Pessoa, params[:id])
    end

    def editar_pelo_ministro
      return unless @pessoa.ministro

      redirect_to edit_admin_ministro_path(@pessoa.ministro), notice: "Os dados de ministros são editados aqui."
    end

    def pessoa_params
      params.require(:pessoa).permit(:nome, :nome_completo, :email, :telefone, :sexo, :nascimento_dia,
                                     :nascimento_mes, :nascimento_ano, :observacoes, :ativo)
    end
  end
end
