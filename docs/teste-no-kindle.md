# Teste no Kindle

O que conferir no aparelho de verdade antes de dar a etapa 1 por encerrada. O teste no KOReader do computador (`ferramentas/testes/koreader/`) já cobre a lógica e o desenho das telas; este roteiro cobre o que só aparece no Kindle: toque, e-ink, desempenho e o uso do dia a dia.

**Aparelho de referência:** Kindle básico de 10ª geração (512 MB de RAM, 1 GHz, 167 ppi), com o KOReader em português do Brasil.

## Preparar

1. Copiar a pasta do repositório para `koreader/plugins/fuxico.koplugin` (sem `.git`).
2. Reiniciar o KOReader, **abrir um livro** e conferir que **Ferramentas › Fuxico** aparece. O menu só existe com um livro aberto (na lista de arquivos não aparece) e fica no fim da aba Ferramentas, que pode ter mais de uma página.
3. Ter à mão três livros EPUB:
   - um romance curto com nomes repetidos (por exemplo, *Dom Casmurro*);
   - um livro grande, de 1.000 páginas ou mais;
   - um livro sem sumário (sem capítulos marcados).

## Checklist

> **Com o Zen OS instalado:** o Fuxico se apresenta ao Zen OS como plugin conhecido (veja a [arquitetura](arquitetura.md#integração-com-o-zen-os)), e o botão aparece logo embaixo dos ícones, no dicionário e no menu de seleção, sem mexer em nenhuma opção. Se não aparecer, procure "Fuxico" no `koreader/crash.log` e confira que a versão instalada tem `fuxico/integracao_zen.lua`.

Anote em cada item: ✅ funcionou, ⚠️ funcionou com ressalva, ❌ não funcionou, com uma linha do que viu.

### Dicionário e menu de seleção

- [x] Segurar o dedo num nome ("Capitu") abre o dicionário com o botão **Quem é esse?** embaixo.
- [x] Segurar numa palavra comum em minúscula ("cerca", "então") abre o dicionário **sem** o botão. Com maiúscula no começo da frase ("Então") o botão aparece, e quem barra é a gaveta (veja o último item da Gaveta).
- [x] Tocar em **Quem é esse?** no dicionário fecha o dicionário e abre a gaveta.
- [x] Nome composto ("José Dias") selecionado com o arraste mostra o botão no menu de seleção.
- [x] Nome com acento ("Ângela", "Élio") mostra o botão.
- [x] Com **Só em nomes próprios** desligado, o botão aparece em qualquer palavra.

### Busca

- [x] A mensagem "Procurando menções… (toque para cancelar)" aparece e some.
- [x] Tocar na mensagem cancela a busca sem travar o KOReader.
- [x] **Tempo no romance curto:** 9 segundos (*A Arma Escarlate*).
- [ ] **Tempo no livro de 1.000 páginas** com um personagem principal: ___ segundos. Se passar de 10 s, anotar.
- [x] O Kindle não fica sem responder durante a busca.

### Gaveta

- [x] Abre por cima da página, com a página visível em cima.
- [x] Os números batem: menções, "desde", "até a pág.".
- [x] A miniatura da linha do tempo tem os tracinhos antes do cursor e o tracejado depois.
- [x] **Cartão preto do aviso de sumiço:** o texto branco fica legível, e ao fechar a gaveta **não sobra fantasma** na página. Testar com um personagem que some por muitas páginas.
- [x] Tocar num cartão leva ao trecho e fecha a gaveta.
- [x] Tocar fora da gaveta fecha.
- [x] Deslizar para baixo fecha.
- [x] Com **Só em nomes próprios** ligado, segurar numa palavra comum com maiúscula no começo da frase ("Então", "Quando", "Depois") e tocar em **Quem é esse?**: aparece "Não parece ser um nome", e Dicionário, Buscar e "Mostrar mesmo assim" funcionam. Com a opção desligada o aviso nunca aparece, de propósito.

### Tela completa

- [x] "Ver as N menções" abre a tela cheia, sem resto da gaveta por baixo.
- [x] Os cartões cabem na tela e o rodapé mostra o intervalo ("1–5 de 103").
- [x] Os botões ‹ e › e o deslizar para os lados trocam a página.
- [x] "Recentes" e "Por capítulo" trocam a ordem e voltam para a primeira página.
- [x] O X fecha a tela.
- [x] A troca de página não deixa fantasma (é uma atualização parcial do e-ink).

### Ir e voltar

- [x] Tocar numa menção pula para a página certa.
- [x] O "voltar" do KOReader (gesto ou menu) retorna à página em que você estava.

### Menu e configurações

- [x] **Ferramentas › Fuxico › Ajustes do "Quem é esse?"** mostra as quatro opções, e cada uma muda o comportamento.
- [x] "Avisar quando sumiu por" abre a lista de opções (10, 20, 30, 50 e 100 páginas), e o valor novo aparece no texto do item.
- [x] "Pular a gaveta e abrir a lista de menções" pula a gaveta.
- [x] As opções continuam valendo depois de reiniciar o KOReader.
- [x] "Sobre e privacidade" mostra a versão e o link do repositório.

### Tradução

- [x] Toda a interface do Fuxico aparece em português, inclusive o nome e a descrição na lista de plugins. Se aparecer em inglês, procurar "Fuxico: tradução" no `koreader/crash.log`.
- [x] Os plurais estão certos ("1 menção", "2 menções", "há 1 página").

### Casos difíceis

- [ ] Livro sem sumário: a gaveta mostra "pág. N" no lugar do capítulo, sem erro.
- [x] Nome que só aparece uma vez (a seleção é a primeira menção): "Esta é a primeira menção.", sem botão de ver todas.
- [ ] Livro em PDF: o botão não aparece.
- [x] "com" depois de "Com" abre na hora, sem buscar de novo.
- [x] Palavra comum que só aparece em começo de frase no livro inteiro ("Agradeço"): "Não parece ser um nome".
- [ ] Girar a tela com a gaveta aberta não trava (ela pode fechar).

## Depois do teste

- Anotar o resultado numa seção nova neste arquivo, com a data e a versão do KOReader.
- Abrir um item no roteiro para cada ❌ e cada ⚠️ que precise de correção.
- Se tudo passar, marcar o teste no Kindle no [roteiro](roteiro.md) e encerrar a etapa 1.

## Resultados

### 27/11/2026 · KOReader v2026.07.2 · Fuxico 0.1.0

Instalação. Primeira tentativa, ainda sem o checklist:

- ⚠️ O menu não aparecia em Ferramentas. Na verdade só aparece com um livro aberto, e o passo 2 dizia o contrário. O passo foi corrigido.
- ❌ Com o livro aberto, o menu apareceu em inglês ("Who is this?", "About and privacy"), embora o KOReader estivesse em `pt_BR` e o `.mo` estivesse instalado. A causa provável são outros plugins instalados no aparelho que substituem ou recarregam o `gettext`. A correção foi o catálogo de tradução próprio (veja a [arquitetura](arquitetura.md)). ✅ Com ela, o menu apareceu em português.
- ❌ Segurar o dedo num nome não mostrava o botão. Segurar numa palavra só abre direto o dicionário, não o menu de seleção, e o botão só existia no menu de seleção. O teste no computador não pegou o problema porque abria o menu de seleção direto. Agora o botão também aparece no dicionário, e o teste no computador passa por ele. Falta confirmar no aparelho.
- ⚠️ No Kindle de teste, o Zen OS esconde os botões de outros plugins no dicionário e no menu de seleção (`allow_unknown_items` desligado nas duas partes). O Fuxico não deve mudar a configuração de outro plugin, então a orientação foi para as docs: ligar **Mostrar outros itens** no Zen OS.
- ⚠️ O item "Quem é esse?" nas configurações parecia a própria função. Virou Ajustes do "Quem é esse?".
- ❌ Com a versão que põe o botão no dicionário instalada e **Mostrar outros itens** ligado no Zen OS, o botão **ainda não apareceu**. O teste parou aqui.

#### Onde paramos

> **Resolvido em 28/11/2026.** O que segue é o registro daquele dia; veja a [atualização](#atualização-o-botão-aparece).

**Funciona no Kindle:** o plugin carrega, o menu Ferramentas › Fuxico aparece com um livro aberto e a interface está em português.

**Não funciona no Kindle:** o botão "Quem é esse?" não aparece ao selecionar um nome. Sem ele, o resto do checklist não dá para testar no aparelho. No KOReader do computador, sem o Zen OS, o botão aparece no dicionário e no menu de seleção, e o roteiro automático passa inteiro (14 fotos).

**Instalado no Kindle:** o Fuxico do PR #4 (branch `fix/traducao-propria`, commit `20f2418`), com o catálogo de tradução próprio e o botão no dicionário.

**Ambiente do Kindle:** KOReader v2026.07.2, `default_highlight_action = "ask"`, sem `highlight_action_on_single_word`, sem `dict_button_config` (botões do dicionário nunca personalizados). Plugins que mexem no dicionário ou no menu de seleção: Zen OS (`dict_quick_lookup` e `highlight_lookup` ligados), além de Page Scrubber (`floating_dict.lua`) e Inline Hints.

#### O que ainda não sabemos

- Se o botão falhou no dicionário, no menu de seleção (arrastando sobre "José Dias", atrás do **Mais**) ou nos dois.
- Se o KOReader foi reiniciado depois de ligar **Mostrar outros itens**. O Zen OS lê a configuração na hora de montar a janela, mas não foi conferido.
- Se o Fuxico deu algum erro: o `koreader/crash.log` não foi lido depois dessa tentativa.

#### Hipóteses, da mais provável para a menos

1. **O dicionário do Zen OS em "Encaixar embaixo" (bottom sheet, ligado por padrão) não passa pelo `buildButtonLayout`.** O código lido (`zenos.koplugin/modules/reader/patches/dict_quick_lookup.lua`, linhas 311 a 460) só preserva os botões desconhecidos nesse caminho. Se a janela embaixo for montada em outro lugar, o botão do Fuxico some. Teste: desligar "Encaixar embaixo" em Destacar / Consultar › Consulta e segurar num nome de novo.
2. **A opção ligada não é a que vale.** `LookupPluginItems.shouldShow` (`modules/reader/lookup_plugin_items.lua`, linha 59) lê `config.dict_quick_lookup.allow_unknown_items` e `config.highlight_lookup.allow_unknown_items`. Teste: conferir as linhas 220 e 454 de `koreader/settings/ZenOS/config.lua`; as duas devem estar `true`.
3. **Outro plugin abre a palavra antes do dicionário do KOReader.** Page Scrubber tem um dicionário flutuante e Inline Hints mexe na seleção. Teste: desligar um de cada vez em Gerenciamento de plugins.
4. **O Fuxico registra o botão, mas a proteção recusa a palavra.** Pouco provável, porque no computador "Capitu" passa. Teste: desligar **Só em nomes próprios** e segurar em qualquer palavra.
5. **O Fuxico não chega a registrar o botão no dicionário** (por exemplo, se o Zen OS trocar o `ui.dictionary`). Teste: procurar "Fuxico" e "fuxico" no `crash.log` e ver se há erro.

#### Para continuar

1. Ligar o Kindle no cabo e ler `koreader/crash.log` e `koreader/settings/ZenOS/config.lua` (hipóteses 2 e 5).
2. No Kindle, testar em ordem: desligar "Encaixar embaixo" (1); arrastar sobre "José Dias" e abrir o **Mais** (descobre se o menu de seleção funciona); desligar **Só em nomes próprios** (4); desligar Page Scrubber e Inline Hints (3).
3. Se for o Zen OS, ler o caminho do bottom sheet no `dict_quick_lookup.lua` dele e decidir: integrar o Fuxico do jeito que o Zen OS reconhece, oferecer outro acesso (por exemplo, um gesto ou um item no menu que use a palavra selecionada) ou só documentar.
4. Com o botão aparecendo, retomar o checklist do começo.


#### Atualização: o botão aparece

- ✅ A causa era a opção **Mostrar outros itens** do Zen OS: estava desligada em Destacar / Consultar › Consulta, embora as notas acima digam o contrário. Ligada, o "Quem é esse?" aparece no dicionário, numa linha de texto embaixo dos ícones. A hipótese 1 (o modo "encaixar embaixo") estava errada: ele só muda o desenho da janela.
- ⚠️ No menu de seleção ("Edifício da Justiça"), com **Mostrar outros itens** ligado também em Destaque, o botão aparece, mas fica atrás do **Mais** (⋮). Funciona, porém escondido demais.
- A correção foi a [integração com o Zen OS](arquitetura.md#integração-com-o-zen-os): o Fuxico se apresenta como plugin conhecido e o botão vai para baixo dos ícones nos dois lugares, sem depender da opção. ✅ Confirmado no aparelho.
- ✅ Com a integração, o botão aparece embaixo dos ícones no dicionário e no menu de seleção, mesmo com **Mostrar outros itens** desligado.
- ⚠️ A mensagem "Procurando menções…" aparecia numa faixa no pé da tela, feia. Virou um cartão no meio da tela, como os avisos do KOReader, com o nome procurado ("Procurando menções de “Katniss”…"). Tocar nele continua cancelando. ✅ Conferido no aparelho em 28/11/2026.

### 29/11/2026 · KOReader v2026.07.2 · Fuxico 0.1.0

Dicionário e menu de seleção:

- ✅ Palavra comum abre o dicionário sem o botão.
- ✅ Nome com acento ("Idá") mostra o botão.
- ✅ Com **Só em nomes próprios** desligado, o botão aparece numa palavra comum ("ameaça").

Busca:

- ✅ Tocar na mensagem cancela a busca sem travar o KOReader.
- ⚠️ No romance curto (*A Arma Escarlate*) a busca levou 9 segundos, perto do limite de 10 s. Num livro de 1.000 páginas deve passar disso. Ainda não foi testado, porque não havia um livro grande no aparelho.
- ✅ Durante a busca, o único toque que funciona é o que cancela; o resto da tela espera a busca acabar. É o comportamento esperado do Trapper, não um travamento.

Gaveta:

- ✅ Abre por cima da página, e os números batem.
- ⚠️ Miniatura da linha do tempo: com 2.106 menções, os tracinhos viram uma linha preta quase contínua. Funciona, mas não informa nada para um personagem principal. Fica como melhoria no roteiro.
- ✅ Cartão preto do aviso de sumiço legível, com a informação certa e sem fantasma ao fechar.
- ✅ Tocar num cartão, tocar fora e deslizar para baixo fecham a gaveta. O pulo para a menção funciona, e o "voltar para a pág. N" no canto inferior esquerdo também.
- ✅ "Não parece ser um nome" aparece em "Por" com **Só em nomes próprios** ligado. (Na primeira tentativa a opção estava desligada, e aí o aviso não aparece por desenho; o item do checklist foi reescrito.) Dicionário abre a palavra, e dali o "Quem é esse?" volta; Buscar funciona.
- ❌ "Mostrar mesmo assim" em "Com" listou também "completa", "Como", "recomendou" e "acompanhado". A busca aceita o nome dentro de outra palavra. Isso vale para nomes também ("Ana" em "Mariana") e infla a contagem e a miniatura.
- ⚠️ "Agradeço" passou como nome e abriu a gaveta normal. Como a palavra só aparece no começo de frase, nunca em minúscula no meio, a regra não tem como desconfiar.

Tela completa:

- ✅ Abre sem resto da gaveta; os cartões cabem e o rodapé mostra o intervalo.
- ✅ Paginação (‹ ›, deslizar), Recentes / Por capítulo e o X funcionam.
- ⚠️ O destaque preto do botão de página apertado fica colado nos números do rodapé. Falta um respiro entre eles.
- ⚠️ Sobra um pouco de fantasma ao trocar de página.
- ⚠️ Tocar numa menção (na tela ou na gaveta) fecha tudo. Se o toque foi sem querer, ou para ver outra menção depois, é preciso refazer a busca. Ideias: guardar o último resultado para reabrir na hora, e um jeito rápido de voltar à lista (por exemplo, "Quem é esse?" no mesmo nome reabre sem buscar, ou um item "Voltar às menções").

Menu e configurações:

- ✅ As quatro opções aparecem; "Avisar quando sumiu por" muda o número e o texto do item; as opções continuam depois de reiniciar.
- ⚠️ "Abrir direto a tela completa" funciona, mas o nome não deixa claro o que faz. Algo como "Pular a gaveta e abrir a lista de menções" explicaria melhor.
- ✅ "Sobre e privacidade" mostra a versão, o texto sobre privacidade e o link do repositório.

Tradução e casos difíceis:

- ✅ Tudo em português, inclusive na lista de plugins; plurais certos.
- ⚠️ O seletor de "Avisar quando sumiu por" (o seletor de números padrão do KOReader) é estranho: o valor padrão e os botões de diminuir e aumentar não parecem botões. Uma lista curta de opções (10, 20, 30, 50, 100 páginas) seria mais clara.
- ✅ Nome que só aparece uma vez: "Esta é a primeira menção.", sem botão de ver todas.
- ⏳ Não testados: livro sem sumário e PDF (não havia no aparelho), girar a tela e o livro de 1.000 páginas.

### 02/12/2026 · Reteste das correções (PR #7)

- ✅ "Com" mostra "Não parece ser um nome". Com a proteção desligada, só aparece a palavra inteira ("Com", "COM"), sem "completa" nem "recomendou".
- ✅ A miniatura com milhares de menções virou barras de densidade e ficou legível.
- ✅ Depois de pular para uma menção, o botão "‹ Menções de X" reabre a lista, e o ✕ esconde o botão.
- ✅ Buscar de novo o mesmo nome abre na hora.
- ❌ → corrigido: buscar "com" depois de "Com" não aproveitava a busca guardada. A chave agora ignora maiúsculas. ✅ Conferido no aparelho.
- ⚠️ → corrigido no PR #8 e conferido no aparelho: "Agradeço" ainda passa como nome. São 2 menções no livro inteiro, as duas em começo de frase, e a regra não tinha com o que comparar. Agora decide a lista de palavras comuns.
- ✅ Menu novo, respiro na paginação e troca de página sem fantasma.

### 02/12/2026 · Ficha da memória (PRs #8 a #18) · KOReader v2026.07.2

Com a memória dos 10 primeiros blocos de *Jogos Vorazes*, feita no PC e copiada ao lado do livro:

- ✅ A memória foi para a pasta `.sdr` ao abrir o livro.
- ✅ A ficha aparece na hora, o cartão preto é legível e não sobra fantasma.
- ✅ "Como a ficha mudou" e "Procurar as menções no livro".
- ✅ No começo do capítulo 1, "Prim" abre a versão sem ficha.
- ⏳ "padeiro" com **Só em nomes próprios** ligado: o botão não apareceu. No computador aparece, mas só depois do bloco em que a memória o conhece (fim da primeira metade do capítulo 3). Falta saber em que página foi o teste.
- ✅ "Agradeço" mostra "Não parece ser um nome", e "com" depois de "Com" abre na hora.
- Tempos, medidos por SSH com o motor de leitura: ler a memória 0,09 s, conferir o livro 0,13 s, posição 0,01 s, dividir o livro em 54 blocos 0,87 s.
