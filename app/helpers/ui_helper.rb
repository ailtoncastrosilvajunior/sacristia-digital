# frozen_string_literal: true

# Componentes visuais do Átrio. Fonte da verdade: docs/atrio/DESIGN.md.
# As classes ficam aqui (e não nas views) para que mudar o visual seja mexer em um só lugar.
# Este arquivo está no @source do Tailwind, então as classes abaixo são geradas no CSS.
module UiHelper
  CLASSES = {
    botao_primario: "inline-flex min-h-11 items-center justify-center rounded-xl bg-slate-900 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-slate-700 transition-colors cursor-pointer",
    botao_secundario: "inline-flex min-h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 shadow-sm hover:bg-slate-50 transition-colors cursor-pointer",
    botao_perigo: "inline-flex min-h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-rose-700 shadow-sm hover:bg-rose-50 transition-colors cursor-pointer",
    botao_acao: "rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50 transition-colors cursor-pointer",
    botao_acao_perigo: "rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-rose-700 hover:bg-rose-50 transition-colors cursor-pointer",
    voltar: "inline-flex min-h-11 items-center text-sm font-medium text-slate-500 hover:text-slate-800",
    campo: "w-full rounded-xl border border-slate-300 bg-white text-base text-slate-900 sm:text-sm focus:outline-none focus:ring-2 focus:ring-sky-600 focus:border-sky-600",
    rotulo: "block text-sm font-medium text-slate-700 mb-1",
    ajuda: "mt-1 text-xs text-slate-500",
    caixa_selecao: "h-5 w-5 rounded border-slate-300 text-slate-700",
    cartao: "rounded-2xl border border-slate-200/90 bg-white shadow-sm",
    cartao_lista: "rounded-2xl border border-slate-200/90 bg-white shadow-md shadow-slate-900/5 ring-1 ring-slate-100 overflow-hidden",
    rotulo_secao: "text-[11px] font-bold uppercase tracking-wider text-slate-500",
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

  CAMPOS_DE_TEXTO = %i[text_field telephone_field email_field number_field password_field text_area date_field time_field].freeze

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
  #   ui_campo(f, :text_field, :nome, "Nome", required: true)
  def ui_campo(form, tipo, campo, texto, ajuda: nil, **opcoes)
    raise ArgumentError, "tipo de campo desconhecido: #{tipo}" unless CAMPOS_DE_TEXTO.include?(tipo)

    classe = [ui(:campo), opcoes.delete(:class)].compact.join(" ")
    tag.div do
      conteudo = form.label(campo, texto, class: ui(:rotulo)) + form.public_send(tipo, campo, class: classe, **opcoes)
      ajuda ? conteudo + tag.p(ajuda, class: ui(:ajuda)) : conteudo
    end
  end

  # Rótulo + select. `escolhas` são as opções de Rails (include_blank etc.).
  def ui_campo_select(form, campo, texto, opcoes, escolhas = {}, html = {})
    tag.div do
      form.label(campo, texto, class: ui(:rotulo)) +
        form.select(campo, opcoes, escolhas, { class: ui(:campo) }.merge(html))
    end
  end

  def ui_campo_caixa(form, campo, texto)
    tag.div(class: "flex min-h-11 items-center gap-2") do
      form.check_box(campo, class: ui(:caixa_selecao)) + form.label(campo, texto, class: "text-sm text-slate-700")
    end
  end

  # Rodapé do formulário: Salvar + Cancelar.
  def ui_form_acoes(form, cancelar_para, salvar: "Salvar")
    tag.div(class: "flex gap-3 pt-4") do
      form.submit(salvar, class: ui(:botao_primario)) + link_to("Cancelar", cancelar_para, class: ui(:botao_secundario))
    end
  end
end
