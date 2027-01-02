# frozen_string_literal: true

module Admin
  class ParticipacoesController < Admin::BaseController
    before_action :set_grupo
    before_action :set_participacao, only: %i[update destroy]
    before_action :bloquear_grupo_de_sistema, only: %i[create destroy]

    def create
      pessoa = find_scoped!(Pessoa, params.require(:participacao)[:pessoa_id])
      participacao = @grupo.participacoes.new(pessoa: pessoa, papel: params[:participacao][:papel])
      if participacao.save
        voltar notice: "#{pessoa.nome} agora participa do grupo."
      else
        voltar alert: participacao.errors.full_messages.to_sentence
      end
    end

    def update
      if @participacao.update(papel: params.require(:participacao)[:papel])
        voltar notice: "Papel atualizado."
      else
        voltar alert: @participacao.errors.full_messages.to_sentence
      end
    end

    def destroy
      @participacao.encerrar!
      voltar notice: "Participação encerrada."
    end

    private

    def set_grupo
      @grupo = find_scoped!(Grupo, params[:grupo_id])
    end

    def set_participacao
      @participacao = @grupo.participacoes.ativas.find(params[:id])
    end

    def bloquear_grupo_de_sistema
      voltar alert: "Neste grupo, a entrada e a saída são feitas no cadastro de ministros." if @grupo.sistema?
    end

    # Volta ao grupo mantendo o retorno à lista de grupos (busca, filtros, página), se veio dela.
    def voltar(**flash)
      redirect_to admin_grupo_path(@grupo, return_to: retorno_da_lista), **flash
    end

    def retorno_da_lista
      raw = params[:return_to].to_s
      base = admin_grupos_path
      raw if raw == base || raw.start_with?("#{base}?")
    end
  end
end
