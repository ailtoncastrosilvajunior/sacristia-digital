# frozen_string_literal: true

# Componentes visuais do Átrio. Fonte da verdade: docs/atrio/DESIGN.md.
# As classes ficam aqui (e não nas views) para que mudar o visual seja mexer em um só lugar.
# Este arquivo está no @source do Tailwind, então as classes abaixo são geradas no CSS.
module UiHelper
  CLASSES = {
    botao_primario: "inline-flex min-h-11 items-center justify-center rounded-xl bg-slate-900 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-slate-700 transition-colors cursor-pointer",
    botao_secundario: "inline-flex min-h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 shadow-sm hover:bg-slate-50 transition-colors cursor-pointer",
    botao_perigo: "inline-flex min-h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-rose-700 shadow-sm hover:bg-rose-50 transition-colors cursor-pointer",
    botao_acao: "inline-flex min-h-11 items-center rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50 transition-colors cursor-pointer",
    botao_acao_perigo: "inline-flex min-h-11 items-center rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-50 transition-colors cursor-pointer",
    voltar: "inline-flex min-h-11 items-center text-sm font-medium text-slate-500 hover:text-slate-800",
    campo: "w-full rounded-xl border border-slate-300 bg-white text-base text-slate-900 sm:text-sm focus:outline-none focus:ring-2 focus:ring-sky-600 focus:border-sky-600",
    rotulo: "block text-sm font-medium text-slate-700 mb-1",
    ajuda: "mt-1 text-xs text-slate-500",
    campo_erro: "w-full rounded-xl border border-rose-500 bg-white text-base text-slate-900 sm:text-sm focus:outline-none focus:ring-2 focus:ring-rose-600 focus:border-rose-600",
    erro_campo: "mt-1 text-xs font-medium text-rose-700",
    obrigatorio: "text-rose-700",
    caixa_selecao: "h-5 w-5 rounded border-slate-300 text-slate-700",
    cartao: "rounded-2xl border border-slate-200/90 bg-white shadow-sm",
    cartao_lista: "rounded-2xl border border-slate-200/90 bg-white shadow-md shadow-slate-900/5 ring-1 ring-slate-100 overflow-hidden",
    rotulo_secao: "text-xs font-bold uppercase tracking-wider text-slate-500",
    aviso: "rounded-2xl bg-sky-50 ring-1 ring-sky-100 px-5 py-4 text-sm text-sky-900"
  }.freeze

  # tom => [classes da pílula, cor da bolinha]
  TONS = {
    verde: ["bg-emerald-50 text-emerald-800 ring-emerald-200", "bg-emerald-500"],
    ambar: ["bg-amber-50 text-amber-900 ring-amber-200", "bg-amber-500"],
    rosa: ["bg-rose-50 text-rose-800 ring-rose-200", "bg-rose-500"],
    azul: ["bg-sky-50 text-sky-900 ring-sky-200", "bg-sky-500"],
    cinza: ["bg-slate-50 text-slate-600 ring-slate-200", "bg-slate-400"]
  }.freeze

  # Cor do número nos cartões de resumo.
  TONS_TEXTO = {
    neutro: "text-slate-900", verde: "text-emerald-700", ambar: "text-amber-700",
    rosa: "text-rose-700", azul: "text-sky-700"
  }.freeze

  CAMPOS_DE_TEXTO = %i[text_field telephone_field email_field number_field password_field text_area date_field time_field color_field].freeze

  def ui(nome)
    CLASSES.fetch(nome)
  end

  # Link ou botão (quando há `method:`), na variante escolhida: :primario, :secundario, :perigo, :acao, :acao_perigo.
  def ui_botao(texto, destino, variante: :primario, **opcoes)
    classes = [ui(:"botao_#{variante}"), opcoes.delete(:class)].compact.join(" ")
    if opcoes.key?(:method) || opcoes.key?(:form) || opcoes.key?(:params)
      button_to(texto, destino, class: classes, **opcoes)
    else
      link_to(texto, destino, class: classes, **opcoes)
    end
  end

  def ui_voltar(texto, destino)
    link_to("← #{texto}", destino, class: ui(:voltar))
  end

  # Pílula de estado ou etiqueta. `bolinha: true` para status.
  def ui_pilula(texto, tom: :cinza, bolinha: false, **opcoes)
    classes, cor_bolinha = TONS.fetch(tom)
    conteudo = bolinha ? tag.span(class: "w-1.5 h-1.5 rounded-full #{cor_bolinha}") + texto : texto
    tag.span(conteudo, class: "inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium ring-1 #{classes} #{opcoes.delete(:class)}".strip, **opcoes)
  end

  # Estado de cadastro: bolinha + texto, sem pílula (usado em linhas de lista).
  def ui_status(ativo, ativo_texto: "Ativo", inativo_texto: "Inativo")
    tag.span(class: "inline-flex items-center gap-1.5 text-xs font-medium #{ativo ? 'text-emerald-700' : 'text-slate-500'}") do
      tag.span(class: "w-2 h-2 rounded-full #{ativo ? 'bg-emerald-500' : 'bg-slate-400'}") + (ativo ? ativo_texto : inativo_texto)
    end
  end

  # Estado vazio de uma lista. `dica` diz o próximo passo quando não há nada cadastrado.
  def ui_lista_vazia(texto, dica: nil)
    tag.div(class: "px-6 py-14 text-center") do
      parte = tag.p(texto, class: "text-sm text-slate-500")
      parte += tag.p(dica, class: "mt-1 text-xs text-slate-500") if dica
      parte
    end
  end

  def ui_rotulo_secao(texto, classe: "mb-4")
    tag.h2(texto, class: "#{ui(:rotulo_secao)} #{classe}")
  end

  # Rótulo + campo de texto/número/e-mail/telefone/área de texto.
  #   ui_campo(f, :text_field, :nome, "Nome", required: true, ajuda: "Como aparece nas listas")
  # - `required: true` marca o rótulo com "*" (o atributo já avisa o leitor de tela).
  # - Se o registro tem erro no campo: borda vermelha, aria-invalid e a mensagem logo abaixo,
  #   ligada ao campo por aria-describedby. `erro_inline: false` deixa a mensagem para um ui_fieldset.
  def ui_campo(form, tipo, campo, texto, ajuda: nil, erro_inline: true, descrito_por: nil, **opcoes)
    raise ArgumentError, "tipo de campo desconhecido: #{tipo}" unless CAMPOS_DE_TEXTO.include?(tipo)

    obrigatorio = opcoes[:required]
    a = ui_preparar_campo(form, campo, ajuda: ajuda, erro_inline: erro_inline, descrito_por: descrito_por,
                                       extra: opcoes.delete(:class), aria: opcoes.delete(:aria), data: opcoes.delete(:data))
    tag.div do
      form.label(campo, ui_rotulo_com_marca(texto, obrigatorio), class: ui(:rotulo)) +
        form.public_send(tipo, campo, class: a[:classe], aria: a[:aria], data: a[:data], **opcoes) +
        ui_mensagens_do_campo(a, ajuda, erro_inline)
    end
  end

  # Rótulo + select. `escolhas` são as opções de Rails (include_blank etc.).
  def ui_campo_select(form, campo, texto, opcoes, escolhas = {}, html = {}, ajuda: nil, erro_inline: true, descrito_por: nil)
    html = html.dup
    a = ui_preparar_campo(form, campo, ajuda: ajuda, erro_inline: erro_inline, descrito_por: descrito_por,
                                       extra: html.delete(:class), aria: html.delete(:aria), data: html.delete(:data))
    tag.div do
      form.label(campo, ui_rotulo_com_marca(texto, html[:required]), class: ui(:rotulo)) +
        form.select(campo, opcoes, escolhas, html.merge(class: a[:classe], aria: a[:aria], data: a[:data])) +
        ui_mensagens_do_campo(a, ajuda, erro_inline)
    end
  end

  def ui_campo_caixa(form, campo, texto, ajuda: nil)
    id_ajuda = "#{form.object_name}_#{campo}_ajuda"
    tag.div do
      tag.div(class: "flex min-h-11 items-center gap-2") do
        form.check_box(campo, class: ui(:caixa_selecao), aria: { describedby: (id_ajuda if ajuda) }.compact) +
          form.label(campo, texto, class: "text-sm text-slate-700")
      end + (ajuda ? tag.p(ajuda, id: id_ajuda, class: ui(:ajuda)) : "".html_safe)
    end
  end

  # Agrupa campos que formam uma coisa só (ex.: dia, mês e ano). Leitor de tela lê a legenda com cada campo.
  # As mensagens de erro dos atributos vão juntas abaixo do grupo; use `erro_inline: false` e
  # `descrito_por: ui_id_erro_grupo(form, id)` nos campos de dentro.
  def ui_fieldset(form, id, legenda, atributos:, ajuda: nil, &bloco)
    erros = atributos.flat_map { |a| ui_erros_do_campo(form, a) }.uniq
    base = "#{form.object_name}_#{id}"
    ligados = [("#{base}_ajuda" if ajuda), ("#{base}_erro" if erros.any?)].compact
    tag.fieldset(aria: { describedby: ligados.join(" ").presence }.compact) do
      tag.legend(legenda, class: "p-0 #{ui(:rotulo)}") + capture(&bloco) +
        (erros.any? ? tag.p(safe_join(erros, tag.br), id: "#{base}_erro", class: ui(:erro_campo), data: { erro_grupo: true }) : "".html_safe) +
        (ajuda ? tag.p(ajuda, id: "#{base}_ajuda", class: ui(:ajuda)) : "".html_safe)
    end
  end

  def ui_id_erro_grupo(form, id)
    "#{form.object_name}_#{id}_erro"
  end

  # "* campo obrigatório", no alto de formulários que têm campos obrigatórios.
  def ui_legenda_obrigatorio
    tag.p(safe_join([tag.span("*", class: ui(:obrigatorio), aria: { hidden: true }), " campo obrigatório"]), class: ui(:ajuda))
  end

  # Meses por extenso para select: [["Janeiro", 1], ...].
  def ui_meses
    I18n.t("date.month_names").compact.each_with_index.map { |nome, i| [nome, i + 1] }
  end

  # Rodapé do formulário: Salvar + Cancelar.
  def ui_form_acoes(form, cancelar_para, salvar: "Salvar")
    tag.div(class: "flex gap-3 pt-4") do
      form.submit(salvar, class: ui(:botao_primario)) + link_to("Cancelar", cancelar_para, class: ui(:botao_secundario))
    end
  end

  private

  def ui_erros_do_campo(form, campo)
    objeto = form.object
    objeto.respond_to?(:errors) ? objeto.errors.full_messages_for(campo) : []
  end

  def ui_rotulo_com_marca(texto, obrigatorio)
    return texto unless obrigatorio

    safe_join([texto, " ", tag.span("*", class: ui(:obrigatorio), aria: { hidden: true })])
  end

  # Classes, aria e data do campo conforme haja erro (a classe inteira é trocada: nada de cor conflitante).
  def ui_preparar_campo(form, campo, ajuda:, erro_inline:, descrito_por:, extra:, aria:, data:)
    erros = ui_erros_do_campo(form, campo)
    base = "#{form.object_name}_#{campo}"
    normal = [ui(:campo), extra].compact.join(" ")
    ligados = [("#{base}_erro" if erros.any? && erro_inline), ("#{base}_ajuda" if ajuda), (descrito_por if erros.any?)].compact
    {
      erros: erros, base: base,
      classe: erros.any? ? [ui(:campo_erro), extra].compact.join(" ") : normal,
      aria: { describedby: ligados.join(" ").presence, invalid: (erros.any? ? "true" : nil) }.merge(aria || {}).compact,
      data: (erros.any? ? { classe_normal: normal } : {}).merge(data || {})
    }
  end

  def ui_mensagens_do_campo(campo, ajuda, erro_inline)
    erro = campo[:erros].any? && erro_inline ? tag.p(campo[:erros].first, id: "#{campo[:base]}_erro", class: ui(:erro_campo), data: { erro: true }) : "".html_safe
    dica = ajuda ? tag.p(ajuda, id: "#{campo[:base]}_ajuda", class: ui(:ajuda)) : "".html_safe
    erro + dica
  end
end
