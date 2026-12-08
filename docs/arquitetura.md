# Arquitetura

## Visão geral

```
                    GERAÇÃO (uma vez por livro)                       LEITURA (sempre offline)

 Modo nuvem   Kindle ──(blocos do texto, Wi-Fi)──> IA na nuvem
              Kindle <──(memória do bloco)──────── (Gemini, Claude...)
                 │                                                    Kindle lê memoria.json
                 └──────> grava memoria.json ─────────────────────>   e mostra as telas
                                                                      (sem internet)
 Modo PC      Calibre ──> processador no PC ──> Ollama (IA local)
                               │
                               └──> memoria.json vai junto com o livro ──>

 Sem IA       (nada é gerado; as telas usam buscas no próprio texto)
```

Princípios:

1. **A leitura nunca depende de internet.** Toda tela lê o `memoria.json` ou o próprio livro.
2. **Não há servidor rodando durante a leitura.** A base compartilhada (fase futura) só é consultada para baixar uma memória pronta.
3. **IA dentro do Kindle é impossível.** Com 512 MB de RAM, não cabe nem o menor modelo útil.
4. **Posição, não página.** O número da página muda com fonte e margem; a memória é indexada pela posição no texto (ver [formato-memoria.md](formato-memoria.md)).

## Como a memória é gerada

O livro é dividido em **blocos** (`fuxico/blocos.lua`): capítulos inteiros agrupados até cerca de 2 mil palavras. Um capítulo com mais de 3 mil vira mais de um bloco, cortado em fim de parágrafo, e uma sobra com menos de 500 se junta ao vizinho. Os capítulos vêm do sumário do livro; sem sumário, cada fragmento vale como um capítulo.

Páginas de sumário no meio do texto contam para a posição, mas não vão para a IA, porque os títulos dos próximos capítulos podem ser spoiler. Uma página é sumário quando tem pelo menos 5 linhas e 60% delas são títulos de capítulos.

Os **extras** (créditos, agradecimentos, sobre o autor, amostra do próximo livro) também ficam de fora, só nas pontas. São reconhecidos pelo título no sumário ou pela primeira linha da página. Nos primeiros 10% do livro, sai só a parte reconhecida. Nos últimos 10%, sai tudo a partir do primeiro extra, porque a amostra do próximo livro também tem "Prólogo" e "Capítulo 1"; um epílogo depois dos agradecimentos ficaria sem memória. O último bloco termina onde a história termina, e assim conta como lido quando a pessoa chega aos extras.

Nos 28 livros de teste, o último bloco terminou no fim da história em todos, e nenhuma parte da história saiu pelas pontas. Páginas sem título reconhecido antes da história (dedicatória, epígrafe, algumas folhas de rosto) continuam entrando.

Para cada bloco, em ordem, a IA recebe:
- a memória até o bloco anterior (resumo acumulado e a lista de personagens já conhecidos, com a última ficha de cada um; acima de 30 personagens, os mais antigos vão sem ficha);
- o texto do bloco.

E devolve a memória até este bloco: `resumo_ate_aqui`, `resumo_do_bloco`, quem está presente e só os personagens novos ou com algo novo. O plugin junta isso numa lista única de personagens, que nunca perde ninguém (ver [formato-memoria.md](formato-memoria.md#personagens)). O prompt está em [prompts/](../prompts/).

**Por que bloco a bloco, e não o livro inteiro de uma vez?** Porque a IA só vê o texto até aquele ponto, o que reduz o risco de spoiler, e porque o resumo acumulado sai melhor. No teste com *Dom Casmurro* (ver [teste-dom-casmurro.md](teste-dom-casmurro.md)), o modo livro inteiro funcionou bem no Claude, mas a Gemini não acumulou o resumo. O modo livro inteiro continua útil para gerar memórias de referência no PC.

**Risco que sobra:** em livros famosos, a IA pode "conhecer" o final mesmo sem vê-lo. O prompt manda ignorar esse conhecimento, e a checagem de spoiler (ver abaixo) pega parte dos deslizes.

## Modo nuvem (padrão)

- Ao abrir o livro, o plugin verifica quantos blocos à frente da posição atual já têm memória. Se faltar, e houver Wi-Fi, gera os próximos (configurável, por exemplo 2 capítulos à frente).
- Um pedido por bloco, pequeno: cerca de 6 mil tokens de entrada e 1 mil de saída ([prompt v3.3](../prompts/memoria-aos-poucos.md)).
- A geração roda em segundo plano e para se o Wi-Fi cair ou a bateria baixar do limite configurado.
- A chave de API fica nas configurações do plugin, só no Kindle.

**Serviços considerados:**

| Serviço | Custo | Observação |
|---|---|---|
| Claude (API) | pago | melhor qualidade no teste; escolhido por enquanto |
| Gemini | grátis com limites | no plano grátis, o Google pode usar o texto para treinar |
| DeepSeek | pago, barato | servidores na China |
| Groq | grátis com limite por minuto | limite atrapalha pouco no modo aos poucos |

O plugin deve aceitar mais de um serviço por trás da mesma interface (`gerar_bloco(memoria_anterior, texto) -> memoria`).

**Conexão:** o serviço é o único que fala com a internet, sempre em segundo plano. O KOReader, por padrão, não confere o certificado do site; o Fuxico confere o certificado e o nome, porque vai uma chave que vale dinheiro. Um relógio muito errado no Kindle faz a conferência falhar. O texto do bloco vai para o serviço escolhido.

**Recusas:** um livro de crime ou terror pode esbarrar num filtro da IA. O pedido já sai com `fallbacks`, e outro modelo do Claude assume; se todos recusarem, o erro é `recusa`.

**Quando a correção também falha:** saem as frases, os fios e os personagens que citam nomes do futuro, e o bloco fica marcado em `checagem`. Se o primeiro bloco ficar sem resumo, ele não é gravado.

## Modo PC

**Por enquanto, a memória é criada no PC, sem chave de API** (decisão de 02/12/2026), e depois vai para o Kindle. `ferramentas/memoria/gerar.lua` roda com o LuaJIT e o motor de leitura do KOReader para Linux (no WSL), usando os mesmos `blocos.lua`, `pedido.lua`, `checagem.lua` e `memoria.lua` do plugin. Ele mostra o pedido de cada bloco, confere a resposta e grava o `memoria.json`. Quem responde é de fora: primeiro o Claude, numa conversa. O plano com IA local continua abaixo.

### IA local (privado)

- Um programa no PC (Python) observa a biblioteca do Calibre ou é chamado por um plugin do Calibre.
- Quando um EPUB entra, divide em blocos, gera a memória com o Ollama e grava o `memoria.json`.
- Na GTX 1650 (4 GB): modelos de 4B levam de 30 a 45 min por livro; os de 8B, cerca de 2 h (estimativas sem teste).
- O arquivo vai para o Kindle junto com o livro (ver "Onde os arquivos ficam").

## Modo sem IA

Funciona sempre, como plano B. Só busca no texto do livro, no próprio Kindle. Detalhes em [funcoes.md](funcoes.md).

## Checagem de spoiler

Roda depois de gerar cada bloco, no Kindle ou no PC:

- Todo nome e apelido citado na memória do bloco N precisa aparecer no texto até o bloco N. Se não aparecer, o bloco é refeito uma vez; se falhar de novo, o nome é removido e o bloco é marcado.
- Todo campo precisa respeitar o limite de palavras. Se passar, só aquele campo é reescrito, uma vez.
- Verificação de enredo (opcional, futura): um modelo barato de decisão responde "este resumo revela algo que não está no texto até aqui?".

O script do teste (`checar.py`) é a primeira versão dessa checagem.

## Onde os arquivos ficam

O KOReader guarda os dados de cada livro numa pasta ao lado dele: `Livro.epub` → `Livro.sdr/`. A memória fica ali:

```
Livros/
  Dom Casmurro.epub
  Dom Casmurro.sdr/
    metadata.epub.lua       (do KOReader)
    memoria.json            (deste plugin)
```

No modo PC, o Calibre manda só o livro. O processador grava `Dom Casmurro.memoria.json` ao lado do EPUB, e o plugin, ao abrir o livro, move o arquivo para dentro da pasta `.sdr`. *(A confirmar: se o envio sem fio do Calibre aceita arquivos extras. Se não, a alternativa é copiar pelo USB ou o plugin baixar do PC pela rede de casa.)*

## Peças do plugin

O repositório é a própria pasta do plugin. `_meta.lua` e `main.lua` ficam na raiz, como o KOReader exige; o resto fica dentro de `fuxico/`, para os módulos serem carregados como `require("fuxico/...")` e não colidirem com arquivos de mesmo nome de outros plugins (o KOReader junta as pastas de todos os plugins no mesmo caminho de busca).

```
fuxico.koplugin/
  _meta.lua                 nome, descrição e versão
  main.lua                  registra o menu e o "Quem é esse?" no dicionário e na seleção, faz a busca
  fuxico/
    traducao.lua            catálogo de tradução próprio do plugin (lê o .mo)        (etapa 1)
    semia.lua               buscas do modo sem IA e a proteção de nomes próprios     (etapa 1)
    palavras_comuns.lua     palavras que quase nunca são nome (gerado, não editar)   (etapa 1)
    configuracoes.lua       configurações gerais, em fuxico.lua na pasta do KOReader (etapa 1)
    integracao_zen.lua      faz o Zen OS mostrar o botão embaixo dos ícones          (etapa 1)
    parei_aqui.lua          quando a palavra marcada some e quando é preciso ir até ela
    mais_lida.lua           a página mais lida e quando oferecer a volta a ela
    componentes/marcador.lua  pinta a palavra marcada, invertida, por cima da página
    menu.lua                o menu em Ferramentas › Fuxico                           (etapa 1)
    telas/                  gaveta_quem_e, tela_mencoes (etapa 1) , tela_o_que_rolou e gaveta_cena (etapa 3)
    componentes/            estilo, textos, cartão, cartão da IA, linha do tempo e botão de voltar         (etapa 1)
    memoria.lua             lê, grava e consulta o memoria.json                      (etapa 2)
    posicao.lua             converte a posição do KOReader para (fragmento, palavra) (etapa 2)
    citados.lua             trecho antes da página e nomes mais citados, sem memória (etapa 3)
    parada.lua              há quantos dias o livro está parado, e o que fazer       (etapa 3)
    impressao.lua           confere se a memória é do livro aberto                   (etapa 2)
    blocos.lua              divide o livro em blocos                                 (etapa 2)
    prompt.lua              o prompt (gerado de prompts/, não editar)                (etapa 2)
    pedido.lua              monta o pedido de um bloco e o formato da resposta       (etapa 2)
    checagem.lua            confere nomes do futuro e limites                        (etapa 2)
    gerador.lua             pede, confere, corrige e incorpora um bloco              (etapa 2)
    servicos/               um arquivo por serviço de IA                             (etapa 2)
  l10n/                     fuxico.pot e uma pasta por idioma (pt_BR/fuxico.po e .mo)
  ferramentas/l10n/         extrair.py (gera o .pot) e compilar.py (gera os .mo e confere a tradução)
  ferramentas/palavras_comuns/ gerar.py: monta palavras_comuns.lua a partir de uma pasta de EPUBs
  ferramentas/memoria/      posicao.py: o lado do PC da posição; prompt.py: gera o prompt.lua; gerar.lua: gera a memória no PC
  ferramentas/testes/       testar.py: sintaxe de todo .lua e testes do semia.lua, do traducao.lua, do posicao.lua, do blocos.lua, do memoria.lua, da conversa com a IA (simulada) e da integração com o Zen OS
```

Os textos da interface são escritos em inglês no código, como no resto do KOReader, e traduzidos em `l10n/`. O português do Brasil é a tradução principal e tem de estar sempre completa (`compilar.py` falha se faltar algo).

O Fuxico não usa a tradução global do KOReader. Todo arquivo usa `local _ = require("fuxico/traducao")`, que lê o `.mo` do plugin num catálogo só dele e, para o que não estiver lá, cai no `gettext` do KOReader. O idioma vem da configuração `language` do KOReader. Se não houver pasta para o idioma exato (`pt_PT`), tenta a do idioma base (`pt`); o resultado aparece no registro do KOReader como "Fuxico: tradução carregada de…".

Motivo: no Kindle de teste, o Fuxico apareceu em inglês, embora no KOReader do computador estivesse em português. Lá havia outros plugins que substituem ou recarregam o módulo `gettext` (Zen OS, Customisable Sleep Screen, Z-Library, FineKo). Num cartão FAT, o KOReader carrega os plugins na ordem em que as pastas foram criadas, então o Fuxico, recém-copiado, era o último a carregar. Com o catálogo próprio, a ordem e o que os outros plugins fazem com o `gettext` deixam de importar. Bookshelf e Customisable Sleep Screen fazem o mesmo.

### Integração com o Zen OS

O [Zen OS](https://github.com/xZenLabs/zen-os) redesenha o dicionário e o menu de seleção como uma linha de ícones. Por padrão ele esconde os botões de plugins que não conhece. Com **Mostrar outros itens** ligado, mostra esses botões no dicionário numa linha de texto, mas no menu de seleção os deixa atrás de um botão **Mais** (⋮). Só três plugins que ele conhece (X-Ray, KOAssistant e AI Assistant) aparecem logo embaixo dos ícones.

No teste no Kindle, o botão sumia por isso, e escondido no ⋮ ficava difícil de achar. Então `fuxico/integracao_zen.lua` faz o Fuxico se apresentar ao Zen OS como plugin conhecido. O Zen OS decide quem é conhecido em `modules/reader/lookup_plugin_items.lua`, pelas funções `settingForHighlightKey` e `settingForDictButton`. O Fuxico embrulha essas duas para responder `show_fuxico` quando o item é o "Quem é esse?", e deixa todas as outras respostas como estavam.

- Com isso, o botão aparece embaixo dos ícones nos dois lugares, sem mexer em nenhuma opção do Zen OS. O Fuxico continua sem gravar nada na configuração de outro plugin.
- A integração roda no `init` e de novo no `onReaderReady`, porque o Zen OS pode carregar depois do Fuxico.
- Se o Zen OS não estiver instalado ou mudar esse módulo, nada acontece, e o botão volta a depender de **Mostrar outros itens**.
- Conferido no código do Zen OS de 12/11/2026 (commit `0e54fca`). O caminho certo, a longo prazo, é o Zen OS ter um jeito oficial de reconhecer outros plugins.

A lógica (busca, proteção, leitura da memória) fica separada das telas, para o visual mudar sem mexer na busca.

Pontos do KOReader a usar. Os marcados com ✓ foram conferidos no código do KOReader v2026.07 em 27/11/2026:
- ✓ `ui.highlight:addToHighlightDialog(id, função)` acrescenta o botão "Quem é esse?" ao menu de seleção. A função recebe o `ReaderHighlight`, de onde sai `selected_text.text`, e pode esconder o botão com `show_in_highlight_dialog_func` (é onde entra a camada 1 da proteção). Esse menu só aparece ao selecionar mais de uma palavra: segurar o dedo numa palavra só abre direto o dicionário.
- ✓ `ui.dictionary:addToDictButtons(spec)` acrescenta um botão à janela do dicionário. O Fuxico usa `conditional = true`, para o botão entrar numa linha própria mesmo quando a pessoa já personalizou os botões do dicionário (botões não condicionais só entram sozinhos numa instalação nova). O `show_func` recebe a janela, com `word`, `is_wiki` e `highlight` (o `ReaderHighlight`, de onde sai `selected_text.pos0`).
- ✓ `ui.document:findAllText(padrão, ignorar_maiúsculas, palavras_de_contexto, máximo, regex, flags)` busca no livro inteiro e devolve, para cada ocorrência, `start` e `end` (xpointers), `prev_text`, `matched_text` e `next_text`, mais `matched_word_prefix` e `matched_word_suffix` quando o texto achado está dentro de uma palavra maior ("Com" em "re**com**endou"). O Fuxico descarta esses e conta só a palavra inteira. A busca do próprio KOReader roda dentro de `Trapper:dismissableRunInSubprocess`, para não travar e poder ser cancelada; o Fuxico faz igual.
- A busca vai até o fim do livro, mesmo que só as menções até a posição atual apareçam. Por isso o Fuxico guarda os resultados dos últimos 5 nomes buscados no livro aberto: perguntar de novo pelo mesmo nome, em qualquer página, é na hora. A regra do "parece nome" usa o livro inteiro (só sai dela um sim ou não), e a lista de menções, só até aqui. Quando o livro não dá pistas (a palavra só aparece em começo de frase, como "Agradeço"), vale `fuxico/palavras_comuns.lua`: umas 12 mil palavras que, em 28 livros em português, aparecem em minúscula no meio da frase e quase nunca com maiúscula. Nomes que também são palavras (Rosa, Clara, Luz) ficam de fora por uma lista de exceções no `gerar.py`. Só vale para palavra única, nunca para nome composto. A lista só muda a gaveta para "Não parece ser um nome"; o botão continua aparecendo.
- ✓ `ui.document:getXPointer()` dá a posição atual, e `ui.document:compareXPointers(a, b)` diz se `b` vem depois de `a` (1), antes (-1) ou é igual (0). É o que corta tudo depois da posição atual.
- ✓ `ui.document:getPageFromXPointer(xp)` dá a página, para "até a pág. 71" e "há 2 páginas".
- ✓ `ui.toc:getTocTitleByPage(xp)` dá o título do capítulo de uma ocorrência.
- ✓ `ui.link:addCurrentLocationToStack()` seguido de `ui.rolling:onGotoXPointer(xp)` pula até uma menção guardando a posição para o "voltar" nativo.
- Depois do pulo, `componentes/botao_voltar.lua` mostra "‹ Menções de X ✕" no canto da página, que reabre a gaveta ou a lista onde você estava. Não é uma janela, que bloquearia a leitura: é um módulo da página (`ui.view:registerViewModule`) mais uma zona de toque no leitor (`ui:registerTouchZones`), que só pega o toque em cima do botão.
- ✓ `ui.menu:registerToMainMenu(plugin)` com `addToMainMenu(menu_items)` cria o menu do plugin.
- ~~Traduções do plugin carregadas com `gettext.loadMO(caminho)`, como faz o AnnotationSync.~~ Trocado pelo catálogo próprio em `fuxico/traducao.lua`, porque outros plugins mexem no `gettext` global (veja acima).
- Evento `onReaderReady` para checar a memória ao abrir o livro.
- `NetworkMgr` para esperar o Wi-Fi.
- `DocSettings` para achar a pasta `.sdr` do livro.

## Limites conhecidos

- **PDF:** fora do escopo inicial (posição e texto funcionam diferente). Os manuais de jogos em PDF não usam o plugin.
- **Livros com DRM** (comprados na Amazon): não abrem no KOReader, então ficam de fora.
- **Livros sem capítulos:** viram blocos por contagem de palavras.
- **Livros muito longos:** a memória cresce com o livro; o `resumo_ate_aqui` continua limitado a 150 palavras, então o começo vai sendo condensado.
