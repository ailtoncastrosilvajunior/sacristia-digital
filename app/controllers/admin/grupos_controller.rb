# frozen_string_literal: true

module Admin
  class GruposController < Admin::BaseController
    include Admin::RetornoParaLista

    before_action :set_grupo, only: %i[show edit update destroy]

    def index
      Grupo.mesc(Current.instituicao.id)
      ativas = Participacao.ativas
      com_coordenador = ativas.where(papel: "coordenador").select(:grupo_id)
      @resumo = resumo_de(ativas, com_coordenador)

      scope = busca_em(scoped(Grupo), %w[nome descricao])
      scope = scope.where(ativo: params[:status] == "ativo") if %w[ativo inativo].include?(params[:status])
      scope = scope.where.not(id: com_coordenador) if params[:coordenacao] == "sem"
      @grupos = scope.ordenados_por_nome.page(params[:page])
      @participacoes = ativas.where(grupo_id: @grupos.map(&:id)).joins(:pessoa).includes(:pessoa)
                             .order("pessoas.nome").group_by(&:grupo_id)
    end

    def show
      @participacoes = @grupo.participacoes.ativas.joins(:pessoa).includes(:pessoa)
                             .order(:papel, "pessoas.nome")
      @disponiveis = @grupo.sistema? ? [] : scoped(Pessoa).ativas.where.not(id: @participacoes.map(&:pessoa_id)).ordenadas_por_nome
    end

    def new
      @grupo = Grupo.new
    end

    def create
      @grupo = Grupo.new(grupo_params)
      if @grupo.save
        redirect_to registro_com_retorno_path(@grupo), notice: "Grupo criado com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @grupo.update(grupo_params)
        redirect_to registro_com_retorno_path(@grupo), notice: "Grupo atualizado com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      return redirect_to registro_com_retorno_path(@grupo), alert: "Este grupo não pode ser excluído." if @grupo.sistema?
      return redirect_to registro_com_retorno_path(@grupo), alert: "O grupo tem histórico de participantes. Marque como inativo." if @grupo.participacoes.any?

      @grupo.destroy!
      redirect_to lista_path, notice: "Grupo removido com sucesso."
    end

    private

    def lista_base_path = admin_grupos_path

    # Os números dos cartões de resumo em duas consultas (antes eram quatro COUNTs separados).
    # COUNT(CASE …) em vez de FILTER: o PostgreSQL do servidor é o 9.3.
    def resumo_de(ativas, com_coordenador)
      participantes, coordenadores = ativas.pick(
        Arel.sql("COUNT(DISTINCT participacoes.pessoa_id)"),
        Arel.sql("COUNT(DISTINCT CASE WHEN participacoes.papel = 'coordenador' THEN participacoes.pessoa_id END)")
      )
      grupos, sem_coordenador = scoped(Grupo).pick(
        Arel.sql("COUNT(*)"),
        Arel.sql("COUNT(CASE WHEN grupos.id NOT IN (#{com_coordenador.to_sql}) THEN 1 END)")
      )
      { grupos: grupos, participantes: participantes, coordenadores: coordenadores, sem_coordenador: sem_coordenador }
    end

    def set_grupo
      @grupo = find_scoped!(Grupo, params[:id])
    end

    def grupo_params
      params.require(:grupo).permit(:nome, :descricao, :ativo)
    end
  end
end
