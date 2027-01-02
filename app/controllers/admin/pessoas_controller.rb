# frozen_string_literal: true

module Admin
  class PessoasController < Admin::BaseController
    include Admin::ReturnToRedirect

    helper_method :lista_pessoas_path, :retorno_atual, :pessoa_com_retorno_path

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
        redirect_to pessoa_com_retorno_path(@pessoa), notice: "Pessoa cadastrada com sucesso."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      @pessoa.assign_attributes(pessoa_params)
      if @pessoa.save(context: :cadastro)
        redirect_to pessoa_com_retorno_path(@pessoa), notice: "Pessoa atualizada com sucesso."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      return redirect_to pessoa_com_retorno_path(@pessoa), alert: "Esta pessoa tem login ou cadastro de ministro e não pode ser excluída." unless @pessoa.removivel?

      @pessoa.destroy!
      redirect_to lista_pessoas_path, notice: "Pessoa removida com sucesso."
    end

    private

    # Volta para a lista exatamente como estava (busca, filtros e página). Só aceita endereços da própria
    # lista de pessoas; qualquer outro valor é ignorado e cai na lista padrão.
    def lista_pessoas_path
      raw = safe_return_to_path
      base = admin_pessoas_path
      return raw if raw && (raw == base || raw.start_with?("#{base}?"))

      base
    end

    # O que repassar adiante nos links e formulários: o retorno recebido ou, na própria lista, o endereço atual.
    def retorno_atual
      return request.fullpath if action_name == "index"

      lista = lista_pessoas_path
      lista == admin_pessoas_path && safe_return_to_path.nil? ? nil : lista
    end

    def pessoa_com_retorno_path(pessoa)
      admin_pessoa_path(pessoa, return_to: retorno_atual)
    end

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
