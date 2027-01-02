# frozen_string_literal: true

module Admin
  class PessoasController < Admin::BaseController
    include Admin::RetornoParaLista

    before_action :set_pessoa, only: %i[show edit update destroy]
    before_action :editar_pelo_ministro, only: %i[edit update]

    def index
      base = scoped(Pessoa)
      sem_telefone = base.where(telefone_normalizado: nil)
      coordenadores = base.where(id: Participacao.ativas.where(papel: "coordenador").select(:pessoa_id))
      @resumo = resumo_de(base, coordenadores)

      scope = busca_em(base, %w[nome nome_completo email telefone], telefone: "pessoas.telefone_normalizado")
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
      if @pessoa.valid?(:cadastro) && params[:confirmar_duplicado] != "1" && (@duplicadas = duplicadas_de(@pessoa)).any?
        render :new, status: :unprocessable_entity # avisa e pede confirmação; nada foi salvo
      elsif @pessoa.save(context: :cadastro)
        redirect_to registro_com_retorno_path(@pessoa), notice: "Pessoa cadastrada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      @pessoa.assign_attributes(pessoa_params)
      if @pessoa.save(context: :cadastro)
        redirect_to registro_com_retorno_path(@pessoa), notice: "Pessoa atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      return redirect_to registro_com_retorno_path(@pessoa), alert: "Esta pessoa tem login ou cadastro de ministro e não pode ser excluída." unless @pessoa.removivel?

      @pessoa.destroy!
      redirect_to lista_path, notice: "Pessoa removida com sucesso."
    end

    private

    def lista_base_path = admin_pessoas_path

    # Os 4 números dos cartões de resumo numa única consulta (antes eram 4 COUNTs separados).
    # COUNT(CASE …) em vez de COUNT(*) FILTER: o PostgreSQL do servidor é o 9.3, que não tem FILTER (9.4+).
    def resumo_de(base, coordenadores)
      total, ativas, coordenadores_n, sem_telefone = base.pick(
        Arel.sql("COUNT(*)"),
        Arel.sql("COUNT(CASE WHEN pessoas.ativo THEN 1 END)"),
        Arel.sql("COUNT(CASE WHEN pessoas.id IN (#{coordenadores.select(:id).to_sql}) THEN 1 END)"),
        Arel.sql("COUNT(CASE WHEN pessoas.telefone_normalizado IS NULL THEN 1 END)")
      )
      { total: total, ativas: ativas, coordenadores: coordenadores_n, sem_telefone: sem_telefone }
    end

    def duplicadas_de(pessoa)
      Pessoa.possiveis_duplicadas(pessoa, base: scoped(Pessoa))
    end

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
