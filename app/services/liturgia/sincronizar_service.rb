# frozen_string_literal: true

require "stringio"

module Liturgia
  # Busca a liturgia do dia na fonte principal (Canção Nova), confere com uma segunda
  # fonte e grava. Se leituras concordam, santo informado e não há divergências, valida
  # automaticamente; caso contrário fica em rascunho para conferência manual.
  class SincronizarService
    # Parte do texto da fonte menor que precisa existir na maior (as fontes diferem em
    # cabeçalhos e respostas litúrgicas, mas o corpo da leitura deve coincidir).
    LIMITE_SEMELHANCA = 0.97

    Resposta = Struct.new(:liturgia_dia, :status, :mensagem, keyword_init: true) do
      def ok?
        status.in?(%i[criada atualizada ignorada validada_automaticamente])
      end
    end

    def self.call(data, forcar: false)
      new(data, forcar: forcar).call
    end

    def initialize(data, forcar: false)
      @data = data.to_date
      @forcar = forcar
    end

    # Busca de novo só o santo (nome, resumo e foto) e sobrescreve o que houver, a pedido do usuário.
    def self.buscar_santo(liturgia_dia)
      santo = SantoCancaoNovaClient.buscar(liturgia_dia.data)
      liturgia_dia.santo_nome = santo.nome
      liturgia_dia.santo_descricao = santo.descricao
      liturgia_dia.imagem_santo.purge if santo.imagem_url.present? && liturgia_dia.imagem_santo.attached?
      new(liturgia_dia.data).send(:anexar_imagem_santo, liturgia_dia, santo.imagem_url) if santo.imagem_url.present?
      liturgia_dia.divergencias = Array(liturgia_dia.divergencias).reject { |d| d.start_with?("Santo do dia não encontrado") }
      liturgia_dia.reabrir_status_se_alterado!
      liturgia_dia.save!
      Resposta.new(liturgia_dia: liturgia_dia, status: :atualizada)
    rescue Erro, ActiveRecord::RecordInvalid => e
      Resposta.new(liturgia_dia: liturgia_dia, status: :erro, mensagem: e.message)
    end

    def call
      registro = LiturgiaDia.find_or_initialize_by(data: @data)
      if registro.persisted? && registro.validada? && !@forcar
        return Resposta.new(liturgia_dia: registro, status: :ignorada, mensagem: "Já validada; não sobrescrita.")
      end

      principal = CancaoNovaClient.buscar(@data)
      conferencia = buscar_conferencia

      novo = registro.new_record?
      registro.assign_attributes(
        titulo: principal.titulo,
        cor: normalizar_cor(principal.cor),
        leituras: principal.leituras,
        fonte: CancaoNovaClient::NOME,
        fonte_url: principal.url,
        leituras_conferencia: conferencia&.leituras || [],
        fonte_conferencia: conferencia ? UpApiClient::NOME : nil,
        divergencias: comparar(principal, conferencia),
        buscado_em: Time.current,
        status: "rascunho",
        validado_por: nil,
        validado_em: nil
      )
      aplicar_santo(registro)
      auto_validada = aplicar_auto_validacao(registro)
      registro.save!
      status = auto_validada ? :validada_automaticamente : (novo ? :criada : :atualizada)
      Resposta.new(liturgia_dia: registro, status: status)
    rescue Erro, ActiveRecord::RecordInvalid => e
      Resposta.new(liturgia_dia: registro, status: :erro, mensagem: e.message)
    rescue StandardError => e
      # Erro não previsto também vira mensagem na tela, em vez de erro 500.
      Rails.logger.error("[Liturgia] #{@data}: #{e.class}: #{e.message}\n#{e.backtrace&.first(10)&.join("\n")}")
      Resposta.new(liturgia_dia: registro, status: :erro, mensagem: "Erro inesperado (#{e.class}).")
    end

    private

    def buscar_conferencia
      UpApiClient.buscar(@data)
    rescue Erro
      nil
    end

    # Preenche só o que está vazio, para não desfazer edição manual do santo.
    # Sem link no calendário da Canção Nova, o dia fica sem santo e com aviso para revisão.
    def aplicar_santo(registro)
      return if registro.santo_nome.present? && registro.imagem_santo.attached? && registro.santo_descricao.present?

      santo = SantoCancaoNovaClient.buscar(@data)
      registro.santo_nome = santo.nome if registro.santo_nome.blank?
      registro.santo_descricao = santo.descricao if registro.santo_descricao.blank? && santo.descricao.present?
      anexar_imagem_santo(registro, santo.imagem_url) if santo.imagem_url.present? && !registro.imagem_santo.attached?
    rescue Erro => e
      Rails.logger.warn("[Liturgia] Santo do dia #{@data}: #{e.message}")
      return if registro.santo_nome.present?

      registro.divergencias = Array(registro.divergencias) + ["Santo do dia não encontrado na Canção Nova: preencha à mão."]
    end

    def aplicar_auto_validacao(registro)
      return false unless registro.pode_validar?
      return false if registro.divergente?

      registro.status = "validada"
      registro.validado_por = nil
      registro.validado_em = Time.current
      true
    end

    def anexar_imagem_santo(registro, url)
      corpo, tipo = Http.get_binary(url)
      ext = File.extname(URI.parse(Http.normalizar_url(url)).path).delete_prefix(".").downcase
      ext = "jpg" if ext.blank?
      tipo = tipo.presence || (ext == "jpg" ? "image/jpeg" : "image/#{ext}")

      registro.imagem_santo.attach(
        io: StringIO.new(corpo),
        filename: "santo-#{@data.iso8601}.#{ext}",
        content_type: tipo
      )
    rescue Erro, URI::Error => e
      # A imagem é opcional: nunca deve impedir a gravação do dia.
      Rails.logger.warn("[Liturgia] Imagem do santo #{@data}: #{e.message}")
    end

    def normalizar_cor(cor)
      return cor if cor.blank?

      LiturgiaDia::CORES.find { |c| sem_acento(c).first(4) == sem_acento(cor).first(4) } || cor
    end

    def comparar(principal, conferencia)
      return ["Segunda fonte indisponível: leituras sem conferência automática."] if conferencia.nil?

      avisos = []
      if principal.cor.present? && conferencia.cor.present? &&
         sem_acento(principal.cor).first(4) != sem_acento(conferencia.cor).first(4)
        avisos << "Cor litúrgica difere: #{principal.cor} × #{conferencia.cor}."
      end

      a = agrupar(principal.leituras)
      b = agrupar(conferencia.leituras)
      (a.keys | b.keys).each do |chave|
        la = a[chave]
        lb = b[chave]
        rotulo = LiturgiaDia::TIPOS_LEITURA[chave.first] || chave.first.to_s.humanize
        if la.nil? || lb.nil?
          avisos << "#{rotulo}: presente apenas em #{la ? 'Canção Nova' : 'segunda fonte'}."
          next
        end
        if normalizar_ref(la["referencia"], chave.first) != normalizar_ref(lb["referencia"], chave.first)
          avisos << "#{rotulo}: referência difere (#{la['referencia']} × #{lb['referencia']})."
        end
        s = semelhanca(la["texto"], lb["texto"])
        avisos << "#{rotulo}: texto com #{(s * 100).round}% de coincidência entre as fontes." if s < LIMITE_SEMELHANCA
      end
      avisos
    end

    def agrupar(leituras)
      contagem = Hash.new(0)
      leituras.each_with_object({}) do |l, mapa|
        mapa[[l["tipo"], contagem[l["tipo"]] += 1]] = l
      end
    end

    # Remove espaços, títulos entre parênteses ("(Bodas de Caná)") e o refrão "(R. ...)".
    # Para salmos compara só o número do salmo (a 2ª fonte costuma omitir os versículos).
    def normalizar_ref(ref, tipo)
      r = sem_acento(ref.to_s).gsub(/\((?!\d)[^)]*\)/, "").gsub(/\s+/, "")
      r = r[/\A[a-z]*\d+/].to_s if tipo == "salmo"
      r
    end

    def semelhanca(x, y)
      pa = palavras(x)
      pb = palavras(y)
      return 0.0 if pa.empty? || pb.empty?

      (pa & pb).size.to_f / [pa.size, pb.size].min
    end

    def palavras(txt)
      sem_acento(txt.to_s).gsub(/[^a-z\s]/, " ").split.uniq
    end

    def sem_acento(txt)
      I18n.transliterate(txt.to_s).downcase
    end
  end
end
