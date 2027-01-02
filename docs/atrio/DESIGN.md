# Átrio — Guia de padrões visuais e de comportamento

> Criado em 25/12/2026 a partir da varredura das telas. **Referência viva: `app/views/admin/pessoas` e `app/views/admin/grupos`** (visual aprovado no PR #19). Onde o guia e uma tela antiga divergem, vale o guia.
> Itens marcados **(proposto)** não existem ainda nas telas e precisam de aprovação ao serem usados pela primeira vez.
> Regra de ouro: **tela nova segue este guia; tela antiga migra quando for mexida**. Não há projeto de migração em massa.

## 1. Fundamentos

### 1.1 Cores

Família principal: **`slate`** (neutros) + **`sky`** (ação e foco). A família `stone` é do visual antigo; só permanece no fundo da página (`bg-stone-50`).

| Uso | Classe |
|---|---|
| Fundo da página | `bg-stone-50` |
| Cartão | `bg-white` com borda `border-slate-200/90` |
| Texto principal | `text-slate-900` (títulos) · `text-slate-800` (corpo) |
| Texto secundário | `text-slate-500` (é o mínimo sobre branco: `slate-400` não atinge 4,5:1 e não serve para texto, só para ícones e bolinhas decorativas) |
| Rótulo de seção | `text-[11px] font-bold uppercase tracking-wider text-slate-500` |
| Ação primária | `bg-slate-900` (hover `bg-slate-700`) |
| Foco / seleção / link ativo | `sky-600` sólido: campos com `focus:ring-2 focus:ring-sky-600`; links, botões e cartões com contorno de 2px (regra global em `application.css`). Nunca `ring-*/20`: some na tela. Texto de link em hover `text-sky-800` |
| Hover de linha | `hover:bg-sky-50/40` |
| Menu lateral | fundo `bg-slate-900`, item ativo `bg-sky-600 text-white` |

**Cores semânticas** (sempre as mesmas, em todos os módulos):

| Significado | Texto | Fundo da pílula |
|---|---|---|
| Ativo, sucesso, confirmado | `text-emerald-700` | `bg-emerald-50 ring-emerald-200` / `bg-emerald-100 text-emerald-800` |
| Coordenação, destaque, atenção | `text-amber-700` | `bg-amber-100 text-amber-900` |
| Pendência, falta, perigo, "sem X" | `text-rose-700` | `bg-rose-50` / `bg-rose-100 text-rose-800` |
| Informação neutra, "inativo" | `text-slate-500` | `bg-slate-100 text-slate-600` |
| Informação de ajuda | `text-sky-900` | `bg-sky-50 ring-1 ring-sky-100` |

Nunca use cor sozinha para comunicar estado: acompanhe de texto ou ícone.

### 1.2 Tipografia
Fonte Inter (já no tema). Escala usada:

| Elemento | Classe |
|---|---|
| Título de página | `text-2xl font-semibold tracking-tight text-slate-900` |
| Subtítulo da página | `text-sm text-slate-500 mt-0.5` |
| Título de cartão de lista | `text-lg font-semibold text-slate-900` |
| Corpo | `text-sm` |
| Apoio / metadado | `text-xs text-slate-500` |
| Números de resumo | `text-2xl font-semibold tabular-nums` |
| Rótulo de cartão-resumo | `text-[11px] font-semibold uppercase tracking-wider text-slate-500` |

Não usar `font-bold` em títulos de página (o padrão é `semibold`).

### 1.3 Forma, espaço e sombra
- **Cartão:** `rounded-2xl border border-slate-200/90 bg-white shadow-sm`. Lista grande: `shadow-md shadow-slate-900/5 ring-1 ring-slate-100 overflow-hidden`.
- **Botões e campos:** `rounded-xl`, com **44 px de altura mínima** (`min-h-11`) para funcionar com o dedo. Ação pequena dentro de linha: `rounded-lg`.
- **Pílula/etiqueta:** `rounded-full`.
- **Espaçamento vertical entre blocos da página:** `space-y-4 sm:space-y-5`. Padding de cartão: `p-5 sm:p-6` (detalhe) ou `px-4 sm:px-5 py-3` (linha de lista).
- Largura máxima: telas de detalhe e formulário `max-w-5xl`; listas ocupam a largura toda.

### 1.4 Breakpoints
Mobile primeiro (`sm` 640, `md` 768, `lg` 1024). Abaixo de `lg` o menu lateral vira gaveta e, no painel admin e no do ministro, há **barra inferior** com 5 atalhos. Toda tela precisa funcionar a 360 px de largura.

## 2. Componentes

Cada componente lista a "receita" de classes. **As receitas vivem em código; não copie classes para as views, use o componente.** Página de referência com todos eles: `/admin/estilo`.

| Componente | Como usar |
|---|---|
| Botões (2.1) | `ui_botao "Texto", destino, variante: :primario/:secundario/:perigo/:acao/:acao_perigo` (com `method:` vira botão de formulário); `ui_voltar "Pessoas", caminho` |
| Campos (2.2) | `ui_campo f, :text_field, :nome, "Nome"`, `ui_campo_select`, `ui_campo_caixa`, `ui_form_acoes f, cancelar_para` |
| Página de formulário | `render layout: "shared/ui/form_page", locals: { titulo:, voltar_texto:, voltar_para: }` |
| Cabeçalho (2.3) | `render layout: "shared/ui/page_header", locals: { titulo:, subtitulo: }` com o botão primário no bloco |
| Cartões de resumo (2.4) | `render "shared/ui/stat_cards", cartoes: [{ rotulo:, valor:, caminho:, ativo:, tom: }]` |
| Busca e filtros (2.5) | `admin/shared/list_toolbar` + `filtro_select` |
| Pílulas e status (2.10) | `ui_pilula "Texto", tom: :verde/:ambar/:rosa/:azul/:cinza, bolinha: true`; `ui_status(ativo)` |
| Estado vazio (2.6) | `ui_lista_vazia "Nenhum X encontrado.", dica: "..."` |
| Cartões e seções | `ui(:cartao)`, `ui(:cartao_lista)`, `ui(:aviso)`, `ui_rotulo_secao "Título"` |
| Erros de gravação | `render "admin/shared/erros", record: @x` |

Código: `app/helpers/ui_helper.rb` e `app/views/shared/ui/`. Mudou o visual? Mude lá, uma vez.

### 2.1 Botões

| Tipo | Quando | Classes |
|---|---|---|
| **Primário** | uma ação principal por tela ("+ Novo", "Salvar", "Editar") | `inline-flex min-h-11 items-center justify-center rounded-xl bg-slate-900 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-slate-700 transition-colors cursor-pointer` |
| **Secundário** | ações alternativas ("Cancelar", "Ver ministro") | `inline-flex min-h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 shadow-sm hover:bg-slate-50 transition-colors cursor-pointer` |
| **Perigo** | excluir, encerrar: secundário com texto `rose-700` (variante própria, sem outra cor de texto na mesma classe) | `ui_botao ..., variante: :perigo` |
| **Ação de linha** | dentro de uma linha de lista | `rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-50 transition-colors cursor-pointer` |
| **Voltar** | link no topo do detalhe | `inline-flex min-h-11 items-center text-sm font-medium text-slate-500 hover:text-slate-800` com texto "← Lista" |

- Texto do botão primário de criação: `+ Nova pessoa`, `+ Novo grupo` (artigo concorda com o substantivo).
- **Sempre uma ação primária por tela.** Ações destrutivas nunca são primárias e sempre pedem confirmação (2.10).
- Ação que muda dados é `button_to` (POST/PATCH/DELETE), nunca link.

### 2.2 Campos de formulário
Receita única:

```
w-full rounded-xl border border-slate-300 bg-white text-base text-slate-900 sm:text-sm focus:outline-none focus:ring-2 focus:ring-sky-600 focus:border-sky-600
```

- Altura e padding vêm do CSS base (`min-height 2.75rem`), não repita na classe.
- Letra `text-base` no celular (16 px): abaixo disso o iPhone dá zoom ao tocar no campo. Caixa de seleção com 20 px e linha de 44 px.
- **Rótulo** acima: `block text-sm font-medium text-slate-700 mb-1`. Campo obrigatório leva `required` (o `ui_campo` acrescenta o "*" no rótulo; o formulário mostra `ui_legenda_obrigatorio` no alto).
- **Dica** sob o campo, com `ajuda:`: diga o formato ou o uso ("Com DDD. Ex.: (85) 99999-1234"). Nada de placeholder no lugar do rótulo ou da dica: ele some ao digitar.
- Grupos de campos: `grid gap-5 sm:grid-cols-2`; datas em 3 colunas `grid-cols-3 gap-3`.
- Caixa de seleção: `rounded border-slate-300 text-slate-700` com o rótulo ao lado (`flex items-center gap-2`).
- Texto de ajuda sob o campo: `mt-1 text-xs text-slate-500`.
- **Erro de campo:** `ui_campo`, `ui_campo_select` e `ui_campo_caixa` mostram a mensagem logo abaixo do campo (`mt-1 text-xs font-medium text-rose-700`), trocam a classe inteira para `campo_erro` (borda e anel `rose`; nunca somar `border-rose` à classe normal) e marcam `aria-invalid` e `aria-describedby`. O JS `form-guard` tira o erro assim que o valor fica válido.
- **Campos que formam uma coisa só** (dia/mês/ano): `ui_fieldset` com legenda, cada campo com `erro_inline: false` e `descrito_por: ui_id_erro_grupo(f, :nome)`; a mensagem sai uma vez, abaixo do grupo. Mês é `select` com nome por extenso (`ui_meses`), não número.
- **Caixa de seleção** com efeito que não é óbvio leva dica: `ui_campo_caixa f, :ativo, "Ativo", ajuda: "..."`.
- Ações do formulário no rodapé: `flex gap-3 pt-4`, primário "Salvar" + secundário "Cancelar". Cancelar volta ao detalhe quando é edição, e à lista quando é cadastro novo.
- **Formulário com `data-controller="form-guard"`:** pergunta antes de sair com alterações não salvas (link, Cancelar, fechar a aba) e nunca quando nada mudou.
- **Nomes dos campos nas mensagens** vêm de `activerecord.attributes.<modelo>` em `pt-BR.yml`: todo modelo novo com formulário precisa da seção, senão a mensagem sai com o nome técnico ("Nascimento dia não existe...").


### 2.3 Cabeçalho de página

```erb
<div class="flex flex-wrap items-center justify-between gap-3">
  <div>
    <h1 class="text-2xl font-semibold tracking-tight text-slate-900">Pessoas</h1>
    <p class="text-sm text-slate-500 mt-0.5">Frase curta dizendo para que serve</p>
  </div>
  <%= link_to "+ Nova pessoa", ..., class: botao_primario %>
</div>
```

O título repete o item do menu. O subtítulo é uma descrição, não uma instrução.

### 2.4 Cartões de resumo que filtram
Linha `grid grid-cols-2 lg:grid-cols-4 gap-2 sm:gap-3`. Cada cartão é um **link** que aplica o filtro (e o estado ativo reflete `request.query_parameters`):

```
rounded-2xl border bg-white px-4 py-3 shadow-sm transition-colors
ativo:   border-sky-500 ring-2 ring-sky-500/20
inativo: border-slate-200 hover:border-slate-300 hover:bg-slate-50
```

Rótulo em maiúsculas pequenas, valor `text-2xl tabular-nums` na cor semântica (1.1). Use 3 ou 4 cartões; o primeiro é sempre o total sem filtro. `aria-current="true"` no ativo.

### 2.5 Busca e filtros
- Parcial `admin/shared/list_toolbar` (passe `rotulo_busca: "Buscar pessoas"`, que vira o nome do campo para leitor de tela): campo de busca com busca ao digitar + botão **Filtros** que abre painel pela direita (largura `sm:w-96`) com **Limpar** e **Aplicar**; o selo mostra quantos filtros estão ativos.
- Cada filtro é `filtro_select :campo, "Rótulo", [[texto, valor]]`, com "Todos" automático.
- A lista fica dentro de `turbo_frame_tag "lista", target: "_top"`: filtrar e paginar não recarregam a página e o endereço acompanha (`turbo_action: "advance"`).
- Filtros que também existem como cartão-resumo devem usar o mesmo nome de parâmetro.

### 2.6 Lista de entidades (pessoas, espaços, participantes)
Contêiner: cartão de lista (1.3) com `<ul class="divide-y divide-slate-100">`.
- **Cabeçalho de colunas** só no desktop: `hidden md:grid ... border-b border-slate-100 bg-slate-50/80 px-5 py-2.5 text-[11px] font-bold uppercase tracking-wider text-slate-500`.
- **Linha:** `px-4 sm:px-5 py-3 hover:bg-sky-50/40 transition-colors`; no `md` vira grade com as mesmas colunas do cabeçalho. No celular as colunas empilham, recuadas sob o nome (`pl-13 md:pl-0`).
- **Identidade:** avatar (`avatar_pessoa`) + nome `font-medium text-slate-900 truncate` + linha de apoio `text-xs text-slate-500`. O nome inteiro é o link.
- **Status:** bolinha `w-2 h-2 rounded-full` + texto `text-xs font-medium` (verde ativo, cinza inativo).
- **Inativo** aparece com pílula ou status em texto ("Inativo"). Não use `opacity-*` para esmaecer texto: reduz o contraste abaixo do mínimo.
- **Vazio:** `px-6 py-14 text-center text-sm text-slate-500` com "Nenhum(a) X encontrado(a)." Se a lista está vazia por não haver nada cadastrado (e não por filtro), acrescentar uma frase com o próximo passo.
- **Paginação:** abaixo, centralizada (`flex justify-center mt-6`), só se houver mais de uma página. Parcial `kaminari`: página atual `bg-slate-900`, alvos de 44 px, tudo em `slate`.

### 2.7 Lista em cartões (grupos)
Quando cada item tem descrição, números ou membros: `grid gap-3 sm:gap-4 sm:grid-cols-2 xl:grid-cols-3`. Cartão inteiro clicável (`group`, `hover:border-sky-300 hover:shadow-md transition-all`), título `group-hover:text-sky-800`, rodapé com borda superior `border-t border-slate-100 pt-3 text-xs`. Pilha de avatares `flex -space-x-2` com `ring-2 ring-white`, máximo 5.

### 2.8 Tabela (dados densos)
Use **tabela** só para dados numéricos ou com muitas colunas (financeiro, relatórios, escala); para entidades, use a lista (2.6).
- Cabeçalho: mesmo estilo do cabeçalho de colunas (2.6); fixo ao rolar (`sticky top-0`), container `list_frame` com altura máxima.
- Valores monetários e números: alinhados à direita com `tabular-nums`.
- Linha: `hover:bg-slate-50`. Ações no fim, alinhadas à direita, como ícones de 16 px com `title`.

### 2.9 Tela de detalhe
1. Link "← Lista".
2. **Cartão de identidade:** avatar grande (se pessoa) + título + subtítulo + pílulas de status + ações à direita (secundárias, primário "Editar", perigo "Excluir"). `flex flex-col sm:flex-row sm:items-center gap-4`.
3. **Seções em cartões**, em duas colunas no desktop (`grid gap-4 sm:gap-5 lg:grid-cols-2 items-start`); cada uma com rótulo de seção (1.1) e `<dl>` com `dt text-xs text-slate-500` / `dd text-slate-800`. Dado ausente: `text-slate-500` "Não informado".
4. **Aviso informativo** (ex.: grupo mantido pelo sistema): `rounded-2xl bg-sky-50 ring-1 ring-sky-100 px-5 py-4 text-sm text-sky-900`.
5. **Histórico:** itens encerrados ficam ao fim da lista, com o nome em `text-slate-600`, a pílula "Encerrada" e a data final (sem `opacity-*`).

**Bloco de erros de gravação** (parcial `admin/shared/erros`): resumo `rounded-xl bg-rose-50 ring-1 ring-rose-200 p-4 text-sm text-rose-800` no topo do formulário, com título "Não foi possível salvar. Confira:" e um link por erro que leva o foco ao campo. Recebe o foco ao reexibir o formulário (`form-errors-focus`) e é anunciado como alerta. Cada campo também mostra a sua mensagem.

### 2.10 Pílulas e etiquetas
- Pílula: sempre com anel (`ring-1`) no tom semântico, `ui_pilula`; bolinha só quando for status.
- Papel: pílula âmbar para coordenação, cinza para os demais (`★ Coordenador`).
- Contador no menu: `rounded-full bg-amber-500 px-1.5 text-xs font-semibold text-white`.
- Cor definida pela instituição (tipo de evento, serviço): quadradinho `w-4 h-4 rounded` com a cor, junto do nome.

### 2.11 Avatar
Helper `avatar_pessoa(pessoa, tamanho:)`: iniciais coloridas, estável por nome. Tamanhos: lista `w-10 h-10 text-sm`, cartão `w-8 h-8 text-[11px]`, detalhe `w-16 h-16 text-xl`. Aplicável apenas a pessoas; espaços e grupos usam texto, não avatar (proposto: ícone neutro).

### 2.12 Avisos, confirmações, modais
- **Aviso rápido (toast):** `shared/flash` (verde = `notice`, âmbar = `alert`), fecha em 5 s. Mensagens no passado e curtas: "Grupo criado." / "Não foi possível salvar."
- **Confirmação de exclusão ou encerramento:** `data-turbo-confirm` com pergunta que diz o efeito: "Excluir esta pessoa e seu histórico de grupos?". Nunca "Tem certeza?".
- **Modal:** controller `modal` para o que não cabe numa linha (ver `competencia_mensal/show`). Hoje fecha pelo botão e por clique fora. **(proposto)** Fechar também com Esc e devolver o foco ao gatilho; ajustar o controller antes do primeiro modal novo.
- **Carregando:** o overlay de página e a barra de progresso do Turbo já cobrem navegação; botões que gravam não precisam de spinner próprio.

### 2.13 Navegação
- **Menu lateral** (`bg-slate-900`): seções com rótulo `text-xs uppercase tracking-wider text-slate-500`; item `rounded-xl px-4 py-2.5`; ativo `bg-sky-600 text-white`; ícone 20 px de contorno (`stroke-width 2`). Módulo ligado por plano aparece só se `instituicao_recurso?(:x)`.
- **Barra inferior (celular):** 5 itens, ícone 24 px + rótulo `text-[11px] font-semibold`, ativo `text-sky-800`. Telas novas de uso frequente podem pedir um lugar, mas o limite é 5.
- Itens novos entram **no grupo** certo do menu (Cadastros, Escalas, Financeiro, Relatórios); a fase 2 cria o grupo **Agenda** (proposto).

## 3. Comportamentos

1. **Listas filtram sem recarregar** (Turbo Frame) e mantêm o estado na URL, para voltar e compartilhar.
2. **Criar, editar e excluir** voltam à lista com toast, ou ao detalhe. Erro de validação reexibe o formulário com os valores digitados, rola até o resumo de erros e leva o foco a ele (`form_errors_focus`); o link de cada item leva o foco ao campo.
3. **Um clique, um efeito.** Ações em lote usam seleção com caixas e uma barra de ação que aparece ao selecionar (proposto, para a validação de presença).
4. **Desktop e celular:** o que é grade no desktop empilha no celular; nunca rolagem horizontal, exceto tabelas densas dentro do `list_frame`.
5. **Texto em português do Brasil**, sem jargão técnico: "Reunião", não "Evento", quando for de grupo; datas `dd/mm/aaaa`; horas `19:30`; dinheiro `R$ 1.234,56`; telefone `(11) 99999-9999`.
6. **Acessibilidade mínima:** foco visível, `aria-label` em botões só com ícone, `aria-current` em filtro e menu ativos, contraste do texto secundário não abaixo de `slate-500` sobre branco.
7. **Privacidade na tela:** nenhum nome ou telefone de terceiros em link público; dado sensível (motivo de dispensa) só para quem tem permissão, mesmo escondido por CSS não vale.
8. **Permissão:** o botão que o usuário não pode usar **não aparece** (não fica desabilitado), e o servidor valida de novo.

## 4. Checklist de revisão de tela (antes do PR)

- [ ] Título + subtítulo + uma ação primária; nenhuma tela com dois botões escuros.
- [ ] Só cores da tabela 1.1; nenhum `stone` fora do fundo da página.
- [ ] Campos com a receita 2.2; rótulos acima; `required` onde obrigatório.
- [ ] Lista com cabeçalho no desktop, empilha no celular; estado vazio com texto.
- [ ] Filtros e busca pelo `list_toolbar`; resumo clicável quando houver totais úteis.
- [ ] Destrutivo com confirmação que diz o efeito.
- [ ] Testado a 360 px e em tela larga; sem rolagem horizontal.
- [ ] Ações condicionadas a permissão; nada de dados de outra instituição.
- [ ] Textos em português, formatos de data, hora e dinheiro conforme 3.5.
- [ ] Reaproveitou parcial/helper existente em vez de copiar classes (seção 5).

## 5. Dívida e próximos passos

1. ✅ **Componentes extraídos** (`ui_helper.rb`, `shared/ui/`) e Pessoas/Grupos migrados para eles, inclusive formulários e páginas Nova/Editar. O parcial de busca/filtros e o de erros foram atualizados para o visual novo e valem para todas as telas que os usam.
2. ✅ **Página de referência** `/admin/estilo`.
3. **Decidir** (propostos acima): ícone para espaços e grupos no lugar do avatar; estado de erro de campo; barra de ação em lote; Esc e foco no modal.
4. Migrar Ministros e Sacerdotes (já na fila do ESCOPO) e depois as demais telas, uma de cada vez, ao serem mexidas. Ao migrar uma tela, troque as receitas copiadas por `ui_*` e compare o texto visível antes e depois.

## Cabeçalho de página e retorno à lista

- Todo título de página usa `shared/ui/page_header` (um `h1` por página). Com `voltar_texto:` e `voltar_para:` ele mostra o link "← …" acima do título; `shared/ui/form_page` já faz isso.
- Larguras padrão: lista = toda a largura; detalhe = `max-w-5xl`; formulário = `max-w-2xl`.
- **Voltar, Cancelar e Salvar mantêm o contexto.** A lista repassa a própria URL em `return_to` (busca, filtros e página) nos links da linha, em "+ Nova" e nos atalhos; detalhe e formulário repassam adiante (campo oculto via `admin/shared/return_to_hidden`) e o controlador volta a ele depois de salvar ou excluir. Basta o controlador incluir `Admin::RetornoParaLista` e definir `lista_base_path` (exemplos: Pessoas e Ministros); os helpers `lista_path`, `retorno_atual` e `registro_com_retorno_path(registro)` ficam disponíveis nas views. Só é aceito `return_to` que seja a própria lista; qualquer outro valor é ignorado. Sem `return_to`, as URLs ficam limpas.
- No formulário de edição o "voltar" leva ao detalhe da pessoa; no de criação, à lista.
- Se o botão leva a outra tela de edição (ex.: pessoa que é ministro), o rótulo diz para onde vai ("Editar ministro").

## CRUDs já no padrão

Pessoas, Grupos, Ministros, Sacerdotes e Tipos de serviço. Para migrar outro: copie a estrutura de um deles (lista com `page_header` + `list_toolbar` + `cartao_lista`; formulário único em `_form` com `form-guard`; detalhe com `ui_voltar`, `ui_botao` e `ui_pilula`), inclua `Admin::RetornoParaLista`, traduza os campos em `pt-BR.yml` e copie o spec `spec/requests/<crud>_padrao_spec.rb` como modelo. `ui_campo` aceita `:color_field` (use `class: "h-11 cursor-pointer p-1"`).
Ao migrar, confira também o `destroy`: o Rails devolve `false` (e não levanta erro) quando há `restrict_with_error`; avise o motivo em vez de dizer que removeu.
