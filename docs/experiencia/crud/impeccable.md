# Pessoas (/admin/pessoas): crítica de design

> Laboratório de experiência. Skill: impeccable (critique). Data: 2027-01-02.
> Versão avaliada: `main` em `f0aad5a`, a partir da leitura do código-fonte. O app não foi aberto no navegador.
> Objetivo: usar este fluxo como padrão de CRUD para o restante do projeto.

### Resumo
O domínio está bem resolvido: telefone com link de WhatsApp, aniversário parcial e lista responsiva. Três coisas derrubam a experiência.

1. **A busca engana.** Ela não ignora acentos, não acha telefone digitado em outro formato e borra a tela a cada pausa na digitação. O resultado é a conclusão errada de que "a pessoa não está cadastrada", seguida de um cadastro duplicado.
2. **Há duas linguagens visuais.** A lista e o detalhe usam `slate` e `rounded-xl`; o formulário, a toolbar e os erros usam `stone` e `rounded-lg`.
3. **O formulário não ajuda quando há erro.** As mensagens ficam só no topo, com nomes técnicos e sem marcar o campo.

A maior oportunidade está nos componentes compartilhados. Corrigir a toolbar e o drawer de filtros uma vez conserta 8 telas. Vale fazer isso e extrair botões, cabeçalho de página e campo de formulário antes de copiar o padrão.

### Parece feito para o produto?
Em parte. Os detalhes são da paróquia: WhatsApp, "Aniversário hoje 🎉", estrela de coordenador, "Cadastro único de quem participa da comunidade" e iniciais que ignoram "de/da/dos". O esqueleto é de dashboard SaaS genérico: quatro cartões de indicador com rótulo em maiúsculas pequenas, sombra e anel, e paginação em gradiente. Nada ali foi pensado para o voluntário de 55 anos que vai usar a tela no celular.

### Varredura automática
A varredura leu as 7 views de pessoas, os partials de `admin/shared` e o layout admin. Não encontrou nenhum problema real nas telas de pessoas nem nos partials. Os 20 alertas que deu foram todos de texto cinza sobre fundo colorido nos links da barra lateral, e todos são falsos positivos: a classe do item ativo vem de um trecho condicional do ERB, e no item ativo `text-white` vence `text-slate-300` pela ordem do CSS gerado.

Esse mecanismo é o mesmo de um achado da revisão de design: no botão Excluir, a cor depende de qual classe vem depois no CSS, e não da classe escrita no código. As duas avaliações concordam que esse padrão é frágil. A varredura não mede layout, foco nem contraste renderizado, porque não houve navegador nesta rodada.

### O que funciona
- **Dados do domínio bem tratados.** O telefone é normalizado e vira link `wa.me`. O aniversário aceita só dia e mês. O "+ Adicionar" sabe se deve abrir a edição de pessoa ou a de ministro (`_telefone.html.erb:11-15`).
- **Lista responsiva pensada.** No desktop é uma tabela em grid; no celular é um cartão empilhado, alinhado ao avatar (`index.html.erb:42-61`).
- **Cuidados de acessibilidade já existem.** Há `aria-current` nos cartões, estrela com texto para leitor de tela, avatar com `aria-hidden`, `lang="pt-BR"` e flash com `role="status"`.

### Corrigir primeiro (12)

**A tela pisca e borra a cada pausa na busca.**
A busca faz submit, e todo submit dispara o overlay de tela cheia "Carregando…" com blur, que bloqueia cliques. Parece que travou. Como a toolbar é compartilhada, isso acontece em 8 telas.
Correção: não mostrar o overlay em submits GET ou que atualizam só um frame. Para o frame, usar um estado local (`turbo-frame[busy]` com opacidade e um spinner no campo).
Onde: `app/javascript/application.js:33-34`, `admin/shared/_list_toolbar.html.erb:4-6`.

**Buscar "jose" não acha "José".**
A busca usa `LOWER(...) LIKE` e não ignora acentos. Para esse público, isso equivale a dizer que a pessoa não existe.
Correção: usar a extensão `unaccent` do Postgres ou uma coluna de busca normalizada.
Onde: `app/controllers/concerns/buscavel.rb:20-25`.

**Buscar por telefone não acha a pessoa.**
O campo promete busca por telefone, mas compara com a coluna crua. "98765-4321" não acha "(11) 987654321".
Correção: quando o termo tiver dígitos, buscar também em `telefone_normalizado`.
Onde: `pessoas_controller.rb:15`, `concerns/buscavel.rb`.

**Nada impede cadastrar a mesma pessoa duas vezes.**
Junto com as duas falhas de busca acima, a base vai se fragmentar.
Correção: no cadastro, se já existir alguém com o mesmo telefone normalizado ou o mesmo nome, avisar: "Já existe Maria José com este telefone. [Abrir cadastro] [Salvar mesmo assim]".
Onde: `pessoas_controller.rb:34-41`, `models/pessoa.rb`.

**Os cartões de resumo mostram um filtro que não está aplicado.**
Os cartões ficam fora do frame da lista e não se atualizam quando você filtra pelo drawer ou pela busca. Com a URL de filtros vazios, nenhum cartão fica ativo. Os links dos cartões também descartam a busca e o grupo.
Correção: aplicar `compact_blank` em `filtro_atual` e colocar os cartões dentro do frame (ou atualizá-los por `turbo_stream`).
Onde: `admin/pessoas/index.html.erb:8,19-28,37`.

**Erros do formulário aparecem longe do campo, com nomes técnicos.**
Os erros ficam só numa lista no topo. Nenhum campo fica marcado, e não há `aria-invalid` nem foco no bloco de erros. Como falta a tradução dos atributos de Pessoa em `pt-BR.yml`, as mensagens saem como "Nascimento dia não existe neste mês".
Correção:
- traduzir os atributos de `pessoa`;
- usar o `form-errors-focus` que já existe, com `role="alert"`, no bloco de erros;
- criar um helper de campo que mostra label, dica e erro inline.

Onde: `admin/shared/_erros.html.erb`, `_form.html.erb`, `config/locales/pt-BR.yml`.

**"Editar" um ministro leva para outra tela sem avisar.**
Para quem é ministro, "Editar" e "+ Adicionar" abrem a edição de ministro: outro título, outro "voltar", e depois de salvar você cai no ministro, não na pessoa.
Correção: nomear o botão ("Editar no cadastro de ministro") ou mostrar um aviso no detalhe, e fazer o retorno voltar para a pessoa.
Onde: `show.html.erb:3,29`, `_telefone.html.erb:11-12`, `pessoas_controller.rb:68-72`.

**O botão principal tem três visuais diferentes.**
É `slate-900` com `rounded-xl` na lista e no detalhe, e `slate-600` com `rounded-lg` no formulário e no drawer. Os botões secundários também variam.
Correção: helpers únicos `botao_primario`, `botao_secundario` e `botao_perigo`.
Onde: `_form.html.erb:49-50`, `index.html.erb:16`, `show.html.erb:29`, `_list_toolbar.html.erb:34`.

**Dois sistemas de cinza e dois vermelhos.**
O formulário, a toolbar e os erros usam `stone`; a lista e o detalhe usam `slate`. Os erros usam `red`, enquanto o resto usa `rose`.
Correção: escolher uma só escala de cinza (slate) e declarar tokens em `@theme` (`--color-ink`, `--color-muted`, `--color-danger`).
Onde: `new`, `edit`, `_form`, `_erros`, `_list_toolbar`.

**O campo de busca não tem rótulo.**
Só há placeholder, que some ao digitar. Os ícones também não têm `aria-hidden`.
Correção: `aria-label="Buscar pessoas"` no campo e `aria-hidden` nos SVGs.
Onde: `_list_toolbar.html.erb:9-15`.

**O drawer de filtros prende e confunde quem usa teclado.**
Faltam `role="dialog"` e o foco não vai para dentro nem volta ao fechar. O Tab escapa para a página atrás e o Esc não fecha. O botão "Filtros" não tem `aria-expanded`.
Correção: ajustar o `drawer_controller` e o partial. Como ele é compartilhado, corrigir uma vez conserta 8 telas.
Onde: `_list_toolbar.html.erb:14,21-36`, `drawer_controller.js`.

**A data de nascimento está em três campos soltos, com o mês em número.**
Faltam `fieldset` e `legend`, então o leitor de tela anuncia "Dia" sem contexto. O mês de 1 a 12 exige conta mental, e nada diz que o ano é opcional.
Correção: usar `fieldset` com a legenda "Data de nascimento", mês como select com os nomes, a dica "Ano opcional" e `inputmode="numeric"`.
Onde: `_form.html.erb:26-39`.

### Vale corrigir (16)

**Cancelar e Salvar perdem o contexto.** "Cancelar" sempre volta para a lista sem filtros, e salvar vai para o detalhe. O `_return_to_hidden` existe e não é usado.
Correção: na edição, Cancelar volta para o detalhe; e propagar `return_to` a partir da lista.
Onde: `_form.html.erb:50`, `pessoas_controller.rb:37,49`.

**"Excluir" some sem explicação.** Quando a pessoa não pode ser excluída, o botão desaparece. A confirmação não cita o nome.
Correção: mostrar o botão desabilitado com o motivo ("Tem login ou é ministro: inative em vez de excluir") e uma confirmação com o nome.
Onde: `show.html.erb:30-33`.

**A cor do botão Excluir depende da ordem do CSS.** `text-slate-700` e `text-rose-700` estão no mesmo elemento, então o botão pode sair cinza. Este ponto também foi notado pela varredura automática.
Correção: variante `botao_perigo` sem classe de cor conflitante.
Onde: `show.html.erb:31`.

**Lista vazia e filtro sem resultado têm a mesma mensagem.** Não há convite para cadastrar, não há "Limpar filtros" e não aparece a contagem de resultados.
Correção: dois estados vazios distintos e "N pessoas" acima da lista.
Onde: `index.html.erb:39-41`.

**Não dá para ordenar.** A lista é sempre por nome, as colunas não são clicáveis e não há ação em lote.
Correção: `params[:ordem]` com whitelist no concern, e cabeçalhos clicáveis com `aria-sort`.
Onde: `pessoas_controller.rb:23`, `index.html.erb:42-44`.

**O bloco de cartões de resumo já foi copiado para Grupos, num formato diferente.**
Correção: partial `admin/shared/_cartoes_resumo`.
Onde: `index.html.erb:2-7,19-28`, `admin/grupos/index.html.erb`.

**O "← Pessoas" e a largura da página mudam em cada tela.**
Correção: partial `_page_header` (voltar, título, subtítulo, ações) usado nas quatro telas.
Onde: `new.html.erb:3`, `edit.html.erb:3`, `show.html.erb:8`.

**O drawer mistura aplicar na hora com "Aplicar".** Digitar na busca aplica também os selects que ainda esperavam o clique em "Aplicar". "Limpar" recarrega a página inteira.
Correção: escolher um só modelo: tudo aplica na hora, ou a busca fica fora do drawer.
Onde: `_list_toolbar.html.erb:6,12`, `application_helper.rb:55-63`.

**"Nome" e "Nome completo" lado a lado, sem explicação e sem marca de obrigatório.**
Correção: rótulo "Como é chamado(a)" com a dica "Aparece nas escalas. Ex.: Dona Lurdes", e "Nome completo (para recibos)". Marcar os campos obrigatórios.
Onde: `_form.html.erb:4-11`.

**Não diz o que acontece com uma pessoa inativa, e o checkbox é pequeno.**
Correção: dica sobre o efeito de inativar e área de toque maior.
Onde: `_form.html.erb:44-47`.

**A validação do navegador não conversa com a do servidor.** Os balões do navegador e as mensagens do servidor têm estilos diferentes, e os limites estão duplicados.
Correção: mensagens do servidor equivalentes e inline, ou `novalidate` com um padrão único.
Onde: `_form.html.erb:6,29-37`, `nascimento_parcial.rb:13-18`.

**Textos importantes em `slate-400` sobre branco (cerca de 2,6:1).** Isso inclui "+ Adicionar", "Inativo" e "Não informado". Os grupos encerrados usam `opacity-60`.
Correção: `slate-500` ou `slate-600` no mínimo; indicar "encerrada" pela pill e pela data.
Onde: `_telefone.html.erb:12,14`, `index.html.erb:57-59`, `show.html.erb:51,58,79`.

**Alvos de toque muito pequenos no celular.** Os chips de grupo têm uns 20px e o "+ Adicionar" é `text-xs`, então é fácil abrir o grupo em vez da pessoa.
Correção: chips sem link na lista do celular, ou altura mínima maior.
Onde: `_grupos.html.erb:2-3`, `_telefone.html.erb:12`.

**No celular, a primeira pessoa aparece só depois de uns 55% da tela.**
Correção: cartões numa faixa compacta com rolagem e subtítulo escondido no celular.
Onde: `index.html.erb:10-35`.

**O foco é quase invisível.** O anel de foco dos inputs tem 20% de opacidade, e links e botões não têm estilo de foco.
Correção: um token único de `focus-visible` em `@layer base`.
Onde: `_form.html.erb:6-42`, `index.html.erb:22-23,48`.

**Avisos importantes somem em 5 segundos.** Isso vale também para os alertas longos, e o aviso cobre os botões do cabeçalho.
Correção: alertas sem fechamento automático e com `role="alert"`, e pausar o tempo no hover ou no foco.
Onde: `shared/_flash.html.erb:4`, `flash_controller.js:6-9`.

### Acabamento (7)
- **"Sexo" usa a constante de Ministro.** Mover para `Pessoa::SEXOS` (`_form.html.erb:22-25`).
- **Título da aba genérico em novo e editar.** Usar `content_for :title` no page header (`new`, `edit`).
- **A segunda linha da lista alterna entre e-mail e nome completo.** Fixar o nome completo (`index.html.erb:52`).
- **O link do WhatsApp não avisa que abre o app, e o número inteiro é clicável.** Adicionar `aria-label` e um ícone separado (`_telefone.html.erb:3`).
- **Não dá para adicionar a pessoa a um grupo pelo detalhe.** Adicionar um CTA no estado vazio, não renderizar `ul` vazio e mostrar "Coordenador · encerrada" (`show.html.erb:71-92`).
- **A lógica de filtros está inline e duplicada.** Declarar os filtros uma só vez num objeto ou concern `Filtravel` (`pessoas_controller.rb:8-24`).
- **`destroy!` mostra erro 500 em vez de aviso.** Usar `destroy` com flash de alerta (`pessoas_controller.rb:58`).

Observação: o telefone é um campo único, sem máscara. Um número com dígitos a mais ou a menos perde o link do WhatsApp sem explicação (`pessoas_helper.rb:27-30`). Vale acrescentar a dica "Confira o DDD: 10 ou 11 dígitos".

### Como cada tipo de usuário se sai
- **Coordenador voluntário no celular, 55+:**
  - a busca sem acento e por número falha, e ele acaba criando um duplicado;
  - o overlay piscando parece travamento;
  - o mês vem em número;
  - chips minúsculos;
  - o aviso some antes de ele terminar de ler.
- **Quem usa só teclado ou leitor de tela:**
  - a busca não tem rótulo;
  - o drawer não fecha com Esc e não controla o foco;
  - a data de nascimento não tem legenda;
  - os erros não ficam marcados no campo;
  - o foco é quase invisível.
- **Secretária no desktop, com uso diário:**
  - não consegue ordenar;
  - perde os filtros ao salvar;
  - os cartões mostram um filtro diferente do aplicado;
  - não vê quantas pessoas o filtro retornou.
- **Primeiro uso:**
  - o estado vazio não convida a cadastrar;
  - "Nome" e "Nome completo" confundem;
  - "Excluir" some sem motivo.

### Saúde do design: 22 de 40, aceitável
| | Nota | O que subiria a nota |
|---|---|---|
| Dá para saber o que está acontecendo | 2 | overlay na busca; cartões desatualizados; busca por telefone; estado vazio |
| Fala a língua do usuário | 3 | "Nome" e "Nome completo"; data em campos soltos; "Sexo" de Ministro |
| Fácil desfazer e sair | 2 | Cancelar perde o contexto; editar ministro muda de tela; drawer sem Esc |
| Consistente | 2 | botões; cinzas; cabeçalho de página; cartões copiados |
| Evita erros | 2 | cadastro duplicado; Excluir sem explicação; cor do Excluir |
| Nada para memorizar | 3 | busca sem rótulo; efeito de inativar |
| Rápido para quem volta | 2 | busca sem acento; ordenação |
| Nada desnecessário | 3 | contraste baixo; cabeçalho alto no celular |
| Ajuda a se recuperar de erros | 2 | erros no topo; estado vazio; validação do navegador |
| Ajuda quando precisa | 1 | Excluir sem explicação; "Nome" e "Nome completo"; modelo do drawer |

### Perguntas para pensar
- Se o cadastro é "único de quem participa da comunidade", por que a tela ajuda a *criar* e não a *achar*? O fluxo não deveria começar pela busca: "Quem você procura? Não achou? Cadastre"?
- Os cartões servem para decidir algo? "Sem telefone: 42" poderia abrir um fluxo de completar cadastros ("Próxima pessoa sem telefone →") em vez de só filtrar.
- Com Pessoa e Ministro editando os mesmos dados em telas diferentes, qual é a fonte da verdade para o usuário? O padrão copiado vai repetir essa porta dupla em Grupos e Financeiro?
- O que vira componente primeiro? Sugestão em ordem de impacto:
  1. toolbar e drawer (conserta 8 telas);
  2. campo com erro inline;
  3. tokens e botões;
  4. cabeçalho de página.

## Pontos em comum

**Entre as duas avaliações desta skill.** A revisão de design e a varredura automática concordam num ponto só: cor definida por classes conflitantes, que dependem da ordem do CSS gerado (o botão Excluir e o item ativo da barra lateral). A varredura não encontrou nenhum outro problema real. Todo o resto veio só da revisão de design.

**Com a ui-ux-pro-max.** A comparação completa está em [ui-ux-pro-max.md](ui-ux-pro-max.md#o-que-as-duas-skills-apontaram-em-comum).

- **Em comum:** as duas apontaram os mesmos 19 problemas centrais: busca, drawer, foco, contraste, overlay, inconsistência visual, retorno após salvar ou cancelar, Excluir, erros do formulário, estado vazio, data de nascimento, dicas e alertas.
- **Só o impeccable viu** os problemas de produto e de padrão reutilizável: cadastro duplicado, cartões desatualizados, modelo do drawer, ordenação, filtros duplicados e `destroy!`.
- **Só a ui-ux-pro-max viu:**
  - zoom automático no iPhone na busca;
  - dois `h1`;
  - falta do link para pular ao conteúdo;
  - botões abaixo de 44px;
  - saída sem aviso de alterações não salvas;
  - falta de `prefers-reduced-motion`;
  - rótulos de 11px.

---

#### All Findings
| ID | P | H | Where | What | Fix |
|---|---|---|---|---|---|
| F1 | P1 | 1 | application.js:33-34; _list_toolbar:4-6 | Overlay de tela cheia a cada submit da busca | Não mostrar o overlay em GET/frame; estado busy local |
| F2 | P1 | 1,4 | pessoas/index:8,19-28,37 | Cartões fora do frame, desatualizados | compact_blank; cartões dentro do frame |
| F3 | P1 | 1,9 | pessoas_controller:15; buscavel | Busca por telefone na coluna crua | Buscar em telefone_normalizado |
| F4 | P1 | 7 | buscavel.rb:20-25 | Busca não ignora acentos | unaccent / coluna normalizada |
| F5 | P1 | 4 | _form:49-50; index:16; show:29; toolbar:34 | Três visuais de botão primário | helpers botao_* |
| F6 | P1 | 4 | new; edit; _form; _erros; toolbar | stone contra slate; red contra rose | Tokens @theme, uma neutra |
| F7 | P2 | 4 | new:3; edit:3; show:8 | Voltar e largura inconsistentes | partial _page_header |
| F8 | P1 | 9 | _erros; _form; pt-BR.yml | Erros só no topo, sem i18n | i18n pessoa; erro inline; foco |
| F9 | P2 | 3 | _form:50; controller:37,49 | Cancelar/Salvar perdem o contexto | return_to |
| F10 | P1 | 3,4 | show:3,29; _telefone:11-12; controller:68-72 | Editar ministro muda de tela sem aviso | Rótulo/aviso; retorno à pessoa |
| F11 | P1 | 5 | controller:34-41; pessoa.rb | Sem defesa contra duplicado | Aviso por telefone/nome |
| F12 | P2 | 5,10 | show:30-33 | Excluir some sem motivo; confirm genérico | Desabilitado com motivo; confirm com nome |
| F13 | P2 | 5 | show:31 | Cor do Excluir depende da ordem do CSS | Variante botao_perigo |
| F14 | P2 | 1,9 | index:39-41 | Estado vazio único, sem contagem | Dois estados; "N pessoas" |
| F15 | P2 | 7 | controller:23; index:42-44 | Sem ordenação | params[:ordem] + aria-sort |
| F16 | P2 | 4 | index:2-7,19-28; grupos/index | Cartões copiados com formato diferente | partial _cartoes_resumo |
| F17 | P1 | 6 | _list_toolbar:9-15 | Busca sem label | aria-label; aria-hidden nos SVGs |
| F18 | P1 | 3 | _list_toolbar:14,21-36; drawer_controller | Drawer sem dialog/foco/Esc | Corrigir o controller e o partial |
| F19 | P2 | 10 | _list_toolbar:6,12; application_helper:55-63 | Modelo misto aplicar/Aplicar | Um modelo único |
| F20 | P2 | 2,10 | _form:4-11 | Nome e Nome completo ambíguos | Rótulos e dicas; obrigatórios |
| F21 | P1 | 2 | _form:26-39 | Data sem fieldset; mês numérico | fieldset/legend; select de mês |
| F22 | P2 | 6 | _form:44-47 | Ativo sem explicação; alvo pequeno | Dica; área de toque |
| F23 | P2 | 9 | _form:6,29-37; nascimento_parcial:13-18 | Validação nativa e do servidor divergem | Padrão único |
| F24 | P3 | 2 | _form:22-25 | Ministro::SEXOS em Pessoa | Pessoa::SEXOS |
| F25 | P2 | 8 | _telefone:12,14; index:57-59; show:51,58,79 | slate-400 cerca de 2,6:1; opacity-60 | slate-500+; pill |
| F26 | P2 | 8 | _grupos:2-3; _telefone:12 | Alvos de toque pequenos | Chips sem link no celular; min-h |
| F27 | P2 | 8 | index:10-35 | Cabeçalho ocupa cerca de 55% da tela no celular | Faixa compacta |
| F28 | P2 | 4 | _form:6-42; index:22-23,48 | Foco quase invisível | focus-visible em @layer base |
| F29 | P2 | 1 | _flash:4; flash_controller:6-9 | Alertas somem em 5s | Alert persistente; pausar no hover |
| F30 | P3 | 1 | new; edit | Título da aba genérico | content_for :title |
| F31 | P3 | 2 | index:52 | Segunda linha alterna de significado | Fixar nome completo |
| F32 | P3 | 10 | _telefone:3 | WhatsApp sem aviso; número inteiro clicável | aria-label; ícone separado |
| F33 | P3 | 3 | show:71-92 | Detalhe sem ação de grupo; ul vazio | CTA; pill combinada |
| F34 | P3 | 4 | controller:8-24 | Filtros inline e duplicados | Filtravel |
| F35 | P3 | 9 | controller:58 | destroy! vira 500 | destroy + flash |

#### Heuristic Scores
1: 2, 2: 3, 3: 2, 4: 2, 5: 2, 6: 3, 7: 2, 8: 3, 9: 2, 10: 1

#### Run Details
Method: dual-agent (A: revisão de design · B: detector)
- Revisão de design feita só pelo código-fonte. O app não roda a partir da worktree (o Docker sobe da pasta principal, com outra versão), e não havia automação de navegador.
- Sobreposição no navegador ao vivo e `measure align`: pulados pelo mesmo motivo.
- Detector CLI: `app/views/admin/pessoas` (0), `app/views/admin/shared` (0), `app/views/layouts/admin.html.erb` (20 alertas, todos falsos positivos).
