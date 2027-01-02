# Pessoas (/admin/pessoas): avaliação ui-ux-pro-max

> Laboratório de experiência. Skill: ui-ux-pro-max. Data: 2027-01-02.
> Versão avaliada: `main` em `f0aad5a`, lida no código-fonte, sem abrir no navegador.
> Método: checagem das regras da skill por prioridade (acessibilidade e toque → formulários e navegação) e consultas à base dela (design system para ferramenta administrativa; regras de UX para erro de formulário e busca).
> Nota de independência: esta avaliação foi feita depois da do impeccable e pelo mesmo agente. A concordância entre as duas pode estar parcialmente influenciada por isso. Os itens marcados "só ui-ux-pro-max" foram encontrados pelas regras desta skill.

## Direção recomendada pela base da skill

Para uma ferramenta administrativa, a base recomenda:
- **Padrão:** *App Shell*, na ordem barra lateral → busca e filtros → faixa de indicadores → tabela → detalhe. O CRUD de Pessoas já segue esse padrão. A única diferença é a ordem: aqui os indicadores vêm antes da busca.
- **Estilo:** minimalista e funcional, com superfícies neutras de alto contraste, bordas finas de 1px, sombras discretas e badges semânticos de status.
- **Cores:** neutros em slate; texto secundário no mínimo `#475569` (slate-600); uma só cor de perigo; um anel de foco com cor própria.
- **Tipografia:** a base sugere Outfit + Work Sans. **Não recomendo trocar agora.** A fonte não é o problema deste CRUD, e trocá-la mexe no projeto inteiro.

O que isso significa aqui: a estrutura está certa, e o acabamento é que se afasta do recomendado. Há três combinações de sombra, raios de `rounded-lg` a `rounded-2xl`, paginação em gradiente e dois cinzas. O caminho é **enxugar**, não redesenhar.

## O que está bom
- **A estrutura segue o padrão certo para ferramenta administrativa:** indicadores clicáveis, busca com filtro e lista com detalhe.
- **Teclado certo no celular:** o telefone usa `telephone_field` e o e-mail usa `email_field`.
- **Números alinhados:** telefones e contadores usam `tabular-nums`.
- **Status com cor e texto:** "Ativo/Inativo" traz texto e ponto, então a informação não depende só da cor.
- **Safe area respeitada no layout:** `env(safe-area-inset-bottom)` e `viewport` sem bloquear o zoom.
- **Confirmação antes de excluir** (`turbo_confirm`).

## Achados

Prioridades da skill: **Crítica** (acessibilidade e toque), **Alta** (performance, estilo, layout e navegação), **Média** (tipografia e cor, formulários, animação), **Baixa** (acabamento).

### Crítica

| # | Regra | Problema | Onde | Correção | Em comum? |
|---|---|---|---|---|---|
| U1 | `form-labels`, `input-labels` | Busca só com placeholder, sem label nem `aria-label` | `_list_toolbar.html.erb:10` | `aria-label="Buscar pessoas"` | ✅ |
| U2 | `icon-context` | SVGs decorativos da lupa, do funil e do X sem `aria-hidden` | `_list_toolbar.html.erb:9,15,26` | `aria-hidden="true"` | ✅ |
| U3 | `dialog-focus`, `escape-routes` | Drawer sem `role="dialog"`, sem foco inicial, sem prender o Tab e sem Esc | `_list_toolbar.html.erb:21-36`, `drawer_controller.js` | Padrão de diálogo da WAI-ARIA, corrigido uma vez no partial | ✅ |
| U4 | `focus-states`, `focus-appearance` | O anel de foco dos inputs é `ring-slate-500/20`, praticamente invisível (bem abaixo de 3:1). Links e cartões não têm foco próprio | `_form.html.erb:6-42`, `index.html.erb:22` | Token único de `focus-visible` com contraste de 3:1 ou mais | ✅ |
| U5 | `color-contrast` | `text-slate-400` sobre branco (cerca de 2,6:1) em "+ Adicionar", "Inativo" e "Não informado". `opacity-60` nos grupos encerrados | `_telefone.html.erb:12,14`, `index.html.erb:57`, `show.html.erb:51,58,79` | slate-600 (`#475569`, recomendado pela base) | ✅ |
| U6 | `heading-hierarchy` | **Dois `h1` por página:** "Sacristia Digital" na barra lateral e o título da tela. O título do drawer é `h4` sem `h2`/`h3` antes | `layouts/admin.html.erb:30`, `_list_toolbar.html.erb:24` | O nome do app vira `p` ou `span`, e o drawer usa `h2` | parcial (o impeccable viu só o `h4`) |
| U7 | `skip-links` | **Não há link "Pular para o conteúdo".** Quem usa teclado passa por uns 20 links da barra lateral em cada tela | `layouts/admin.html.erb` | Link `sr-only focus:not-sr-only` para `#conteudo` no `<main>` | ❌ só ui-ux-pro-max |
| U8 | `touch-target-size`, `touch-spacing` | Chips de grupo com uns 20px de altura, e "+ Adicionar" em `text-xs`. **Também ficam abaixo de 44px:** busca e botão Filtros (`py-2`, cerca de 36px), Salvar e Cancelar (cerca de 36px) e o fechar do drawer (`p-1.5`, cerca de 32px) | `_grupos.html.erb:3`, `_telefone.html.erb:12`, `_list_toolbar.html.erb:11,14,25`, `_form.html.erb:49-50` | Altura mínima de 44px nos controles, ou área de toque ampliada | parcial (o impeccable viu só os chips e o "+ Adicionar") |

### Alta

| # | Regra | Problema | Onde | Correção | Em comum? |
|---|---|---|---|---|---|
| U9 | `loading-states`, `blur-purpose`, `no-blocking-animation` | Cada pausa na busca mostra o overlay de tela cheia com blur e bloqueia a interface. É um indicador que pisca em uma operação quase instantânea, e o blur é decorativo | `application.js:33-34` | Sem overlay em GET ou frame; estado local discreto | ✅ |
| U10 | `readable-font-size` | **O campo de busca usa `text-sm` (14px).** No iPhone, um campo com menos de 16px dá zoom automático ao receber foco, e a tela "pula" toda vez que alguém vai buscar | `_list_toolbar.html.erb:11` | `text-base sm:text-sm` | ❌ só ui-ux-pro-max |
| U11 | `readable-font-size`, `font-scale` | Rótulos em `text-[11px]` maiúsculos (cartões, cabeçalho da tabela, títulos de seção), abaixo do mínimo de 12px, para um público de 55+ | `index.html.erb:24,42`, `show.html.erb:39,72` | `text-xs` (12px) como piso, e avaliar a caixa normal | ❌ só ui-ux-pro-max |
| U12 | `consistency`, `elevation-consistent`, `effects-match-style` | Dois cinzas (`stone` e `slate`), dois vermelhos (`red` e `rose`), três combinações de sombra (`shadow-sm`; `shadow-md shadow-slate-900/5 ring-1`; `shadow-xl`), raios `lg`, `xl` e `2xl` e paginação em gradiente | `new`, `edit`, `_form`, `_erros`, `_list_toolbar`, `index`, `show` | Tokens `@theme` (uma neutra, uma cor de perigo, duas elevações, um raio para controles e um para cartões) | ✅ |
| U13 | `primary-action`, `state-clarity` | O botão primário muda entre as telas (`slate-900 rounded-xl` e `slate-600 rounded-lg`) | `index:16`, `show:29`, `_form:49`, `_list_toolbar:34` | Helpers `botao_*` | ✅ |
| U14 | `back-behavior`, `state-preservation`, `back-stack-integrity` | Cancelar e Salvar descartam os filtros e a página da lista. "Editar" de um ministro leva para outra tela e não volta para a pessoa | `_form.html.erb:50`, `pessoas_controller.rb:37,49,68-72`, `show.html.erb:3` | `return_to` em todos os caminhos | ✅ |
| U15 | `empty-nav-state` | "Excluir" some sem explicar o motivo | `show.html.erb:30` | Botão desabilitado com o motivo | ✅ |
| U16 | `container-width` | As larguras variam: lista sem limite, detalhe `max-w-5xl`, formulário `max-w-2xl` | `index`, `show:7`, `new/edit:6` | Limite definido no `_page_header`, por tipo de tela | ✅ |
| U17 | `content-priority` | No celular, o título, os 4 cartões e a busca vêm antes da primeira pessoa | `index.html.erb:10-35` | Cartões compactos ou recolhidos no celular | ✅ |

### Média

| # | Regra | Problema | Onde | Correção | Em comum? |
|---|---|---|---|---|---|
| U18 | `error-placement`, `aria-live-errors`, `focus-management`, `error-summary` | Erros só num resumo no topo, sem `role="alert"`, sem foco, sem link para o campo e sem erro no campo (`aria-invalid`, `aria-describedby`) | `admin/shared/_erros.html.erb`, `_form.html.erb` | Resumo focável com links + erro inline por campo (exemplo da base: `<div role="alert" tabindex="-1">` + `aria-describedby`) | ✅ |
| U19 | `error-clarity` | Sem tradução dos atributos de Pessoa, as mensagens saem técnicas ("Nascimento dia não existe neste mês") | `config/locales/pt-BR.yml` | Traduzir `activerecord.attributes.pessoa` | ✅ |
| U20 | `forgiving-formats` | A busca não ignora acentos nem a formatação do telefone | `concerns/buscavel.rb:20-25`, `pessoas_controller.rb:15` | `unaccent` + busca por dígitos em `telefone_normalizado` | ✅ |
| U21 | `empty-states` (Search: No Results) | "Nenhuma pessoa encontrada." é um beco sem saída: não repete o termo buscado, não oferece "Limpar filtros" e não convida a cadastrar | `index.html.erb:40` | Estado vazio com o termo, "Limpar filtros" e "Cadastrar «termo»" | ✅ |
| U22 | `field-grouping` | A data de nascimento fica em três campos sem `fieldset`; o formulário tem 10 campos sem seções | `_form.html.erb:26-39` | `fieldset`/`legend`; seções Identificação, Contato, Nascimento | ✅ |
| U23 | `required-indicators`, `input-helper-text` | Campo obrigatório sem marca; "Nome" e "Nome completo" sem dica; "Ativo" sem explicar o efeito | `_form.html.erb:4-11,44-47` | Asterisco + legenda; dicas persistentes abaixo dos campos | ✅ |
| U24 | `unsaved-changes-guard` | **Cancelar, "← Pessoas" ou qualquer link da barra lateral descartam as edições sem perguntar** | `_form.html.erb`, `new/edit:3` | Controller Stimulus que marca o formulário como alterado e confirma ao sair, só se algo mudou | ❌ só ui-ux-pro-max |
| U25 | `persistent-errors`, `toast-accessibility` | O alerta ("não pode ser excluída") some em 5s. O alerta usa âmbar (tom de aviso) e `role="status"` | `shared/_flash.html.erb:2,4` | Alerta sem fechamento automático e com `role="alert"`; notice em 5s | ✅ |
| U26 | `destructive-emphasis` | O Excluir herda `text-slate-700` e `text-rose-700` ao mesmo tempo (vence a ordem do CSS) e fica ao lado do "Editar", sem separação | `show.html.erb:31` | Variante de perigo e espaço, ou posição separada | ✅ |
| U27 | `reduced-motion` | **Nenhuma animação respeita `prefers-reduced-motion`** (o drawer desliza em 300ms, o overlay, a barra lateral e os toasts) | `_list_toolbar.html.erb:21-22`, `layouts/admin.html.erb:27`, `_flash.html.erb:4` | `motion-reduce:transition-none` nos painéis | ❌ só ui-ux-pro-max |

### Baixa

| # | Regra | Problema | Onde | Correção | Em comum? |
|---|---|---|---|---|---|
| U28 | `no-emoji-icons` | "Aniversário hoje 🎉" usa emoji como ícone | `show.html.erb:59` | Ícone SVG (bolo ou presente) com `aria-hidden` | ❌ só ui-ux-pro-max (o impeccable citou o emoji como ponto positivo) |
| U29 | `truncation-strategy` | Nome e e-mail truncados na lista, sem `title` nem forma de ver o texto inteiro | `index.html.erb:51-52` | `title` com o texto completo, ou quebra de linha no celular | ❌ só ui-ux-pro-max |
| U30 | `undo-support` | A exclusão é definitiva, sem desfazer; inativar não é oferecido como alternativa | `show.html.erb:31`, `pessoas_controller.rb:58` | Sugerir "Inativar" no lugar; toast "Desfazer" se a exclusão for lógica | parcial |
| U31 | `icon-context` | O link do WhatsApp usa `title` (que leitor de tela e toque não leem) e abre em outra aba sem avisar | `_telefone.html.erb:3` | `aria-label` "Conversar no WhatsApp (abre o aplicativo)" | ✅ |

**Total:** 31 achados. Por prioridade, são 8 críticos, 9 altos, 10 médios e 4 baixos.

## O que as duas skills apontaram em comum

**Concordância forte.** As duas skills apontam os mesmos 19 problemas centrais:
- busca sem rótulo e ícones sem `aria-hidden`;
- drawer sem comportamento de diálogo;
- foco invisível;
- contraste de `slate-400`;
- overlay piscando na busca;
- dois cinzas, botões e sombras inconsistentes;
- Cancelar e Salvar perdem o contexto; "Editar" de ministro muda de tela;
- "Excluir" some sem motivo e tem a cor em conflito;
- larguras variáveis;
- cabeçalho alto no celular;
- erros só no topo e sem tradução;
- busca sem acento e sem formato de telefone;
- estado vazio sem saída;
- data sem `fieldset`;
- campos sem dica e sem marca de obrigatório;
- alertas que somem;
- link do WhatsApp.

**Onde a ui-ux-pro-max foi além** (regras objetivas de acessibilidade e celular):
1. **Zoom automático no iPhone ao tocar na busca** (campo com 14px). É o achado novo mais relevante para o coordenador no celular.
2. **Dois `h1` por página**, por causa do nome do app na barra lateral.
3. **Falta o link "Pular para o conteúdo".**
4. **Botões, busca e fechar do drawer abaixo de 44px**, e não só os chips.
5. **Edições descartadas sem perguntar** ao cancelar ou sair.
6. **Nenhum `prefers-reduced-motion`.**
7. **Rótulos de 11px** abaixo do mínimo.
8. **Emoji como ícone** e **texto truncado sem acesso ao texto completo**.

**Onde o impeccable foi além** (produto, comportamento e padrão reutilizável):
- busca que leva a **cadastro duplicado** e a falta de defesa contra ele;
- **cartões de resumo desatualizados** em relação ao filtro aplicado;
- **modelo confuso do drawer** (aplica na hora e também tem "Aplicar");
- falta de **ordenação**;
- **cartões copiados** para Grupos num formato diferente;
- **lógica de filtros duplicada** (`Filtravel`);
- `destroy!` mostrando erro 500;
- "Sexo" usando a constante de Ministro;
- título da aba;
- segunda linha da lista com significado variável;
- detalhe sem ação para adicionar a um grupo.

**Divergência:** o emoji "🎉". O impeccable o viu como um toque do produto; a ui-ux-pro-max o trata como emoji usado de ícone. Sugestão: manter o tom festivo com um ícone SVG.

## Ordem sugerida para montar o padrão de CRUD

Unindo as duas avaliações, em ordem de impacto:
1. **Toolbar e drawer compartilhados:** rótulo, diálogo acessível, sem overlay na busca, fonte de 16px no celular e 44px de altura. Corrigir aqui conserta 8 telas.
2. **Tokens `@theme` e helpers de botão:** uma neutra, uma cor de perigo, elevação, raio e foco visível.
3. **Helper de campo de formulário:** label, dica, obrigatório, erro inline com `aria-invalid`, resumo focável e proteção contra sair sem salvar.
4. **`_page_header`:** voltar com `return_to`, título, largura e ações.
5. **Busca tolerante:** `unaccent` e dígitos do telefone, mais aviso de duplicado.
6. **Layout:** um `h1` só, link para pular ao conteúdo e `motion-reduce`.
