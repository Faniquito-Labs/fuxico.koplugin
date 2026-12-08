# Funções

Cada função tem duas versões: **com memória**, quando o livro tem um `memoria.json`, e **sem IA**, quando não tem (nenhuma IA configurada, sem Wi-Fi ou livro ainda não processado). O modo sem IA nunca escreve resumo; ele só mostra trechos do próprio livro, que nunca saem do Kindle.

As funções têm nome de **pergunta que o leitor faz**: "Quem é esse?", "O que rolou?", "Quem tá na cena?" e "Onde eu parei?".

Em todas elas, a regra é a mesma: **nada depois da posição atual de leitura**. A exceção é o modo releitura (ver [Memória deste livro](#memória-deste-livro)).

O visual de cada tela segue os princípios de [design.md](design.md).

## Quem é esse?

### Como abre

O Fuxico acrescenta um botão **"Quem é esse?"** nos dois lugares em que o KOReader mostra uma seleção. Tocar nele abre a gaveta.
- **No dicionário.** Segurar o dedo numa palavra só abre direto o dicionário (é o padrão do KOReader), e o botão fica numa linha própria embaixo dele.
- **No menu de seleção** (Destacar, Copiar, Dicionário, Buscar...), que aparece ao arrastar para selecionar mais de uma palavra ("José Dias") ou quando o KOReader está configurado para abrir esse menu também numa palavra só.

**Com o Zen OS:** o Zen OS troca o dicionário e o menu de seleção pelos dele e, por padrão, esconde os botões de outros plugins. Para o "Quem é esse?" aparecer, é preciso ligar **Mostrar outros itens** nas configurações do Zen OS, em Destacar / Consultar, nas duas partes:
- em **Consulta**: o botão aparece embaixo dos ícones do dicionário;
- em **Destaque**: o botão fica atrás do botão **Mais** do menu de seleção.

### Proteção: só em nomes próprios

Duas camadas, para o botão não aparecer em palavras comuns:

1. **Antes de mostrar o botão (instantânea).** O botão só aparece se a seleção parecer um nome:
   - começa com maiúscula, inclusive acentuada ("Ângela", "Élio");
   - em nomes compostos, cada palavra começa com maiúscula, menos as ligações (de, da, do, dos, das, e): "José Dias", "Rio de Janeiro", "Ezequiel de Sousa Escobar";
   - palavras de 1 ou 2 letras e uma lista fixa de palavras comuns que costumam abrir frases (Ele, Ela, Quando, Então, Senhor...) não contam.
2. **Depois da busca (a prova real).** A busca já acontece de qualquer jeito, então o plugin confere as ocorrências **no meio da frase**, onde a maiúscula não é obrigatória:
   - quase sempre com maiúscula: é nome próprio, e a gaveta abre normal;
   - aparece com minúscula: é palavra comum que estava no começo de uma frase. A gaveta mostra **"Não parece ser um nome"**, com atalhos para **Dicionário** e **Buscar**, e um "Mostrar mesmo assim" discreto.

Títulos de capítulo em MAIÚSCULAS não contam na conferência. A proteção pode ser desligada em "Só em nomes próprios", para livros que escrevem nomes em minúscula de propósito.

A mesma regra vale para **lugares e nomes de coisas** ("Matacavalos", "Engenho Novo", "Seminário de São José"). Sem memória, os textos são neutros e não chamam lugar de personagem.

### Gaveta sem memória

De cima para baixo:

1. **Nome** em destaque. Sem avatar nem inicial.
2. **Linha de resumo:** número de menções, desde que capítulo e até que página ("27 menções · desde o cap. III · até a pág. 71").
3. **Aviso de sumiço**, só quando a menção anterior está longe (padrão: 30 páginas): "Sumiu por 58 páginas. Última vez no cap. LXXI."
4. **Miniatura da linha do tempo** de aparições, só até a posição atual.
5. **"Antes desta, a última vez":** a frase da menção anterior, com capítulo e distância ("há 1 página"). Vem primeiro porque o "quem é esse?" costuma acontecer quando o personagem volta depois de sumir.
6. **"Primeira aparição":** a frase, com capítulo.
7. Botão **"Ver as N menções"**, que abre a tela completa.
8. Se uma IA estiver configurada: um convite discreto **"Gerar a memória deste livro"**.

Os cartões de trecho são tocáveis: levam ao trecho no livro, guardando a posição atual para o "voltar" nativo do KOReader.

### Gaveta com memória

1. **Nome**, com o **tipo** ("pessoa", "animal", "lugar") ao lado.
2. **Linha de resumo**, com os **apelidos** conhecidos até aqui ("também: Capitolina · 27 menções · até a pág. 71").
3. **Ficha** com a barra à esquerda e o título "Quem é, até aqui" e o texto mais recente da IA. No rodapé:
   - "Atualizada no cap. XXXI": quando a ficha mudou pela última vez. Se for antiga em relação à posição atual, o personagem passou muito tempo sem novidade;
   - "primeira vez no cap. III";
   - "Aparece mais com: Bentinho, José Dias": os personagens que mais dividem trechos com ele até aqui, calculados da lista `presentes` dos blocos, sem chamada extra à IA.
   
   O botão **"Como a ficha mudou (N)"**, embaixo do cartão, abre o histórico, com a última versão de cada capítulo: como ela mudou ao longo do livro, só até onde você leu.
4. Aviso de sumiço, miniatura da linha do tempo e "Antes desta, a última vez", como na versão sem memória.
5. Botão "Ver as N menções".

Quem entrou na história sem nome ("garota de doze anos") passa a aparecer pelo nome próprio ("Rue") quando o leitor já o conhece; a forma antiga fica no "também".

A ficha aparece **na hora**, sem esperar a busca no livro (uns 9 s no Kindle). Os itens 4 e 5 só aparecem depois de tocar em **"Procurar as menções no livro"**, ou se o nome já foi buscado. Com memória, o botão "Quem é esse?" também aparece para quem não tem nome próprio ("padeiro"), desde que a memória o conheça até aqui. Se mais de um personagem tiver o nome, cada um ganha um cartão.

A ficha é a do último bloco lido por inteiro: quem surgiu no bloco em que você está cai na versão sem memória.

A primeira aparição sai da gaveta e fica só na tela completa, porque a ficha já explica quem é.

Se o nome não estiver na lista de personagens da memória, a gaveta cai na versão sem memória.

### Tela completa ("Ver as N menções")

- Linha do tempo grande, só até a posição atual, com "você está aqui".
- Filtros em pílulas: **Recentes** ou **Por capítulo**.
- As menções em cartões, com a frase inteira, o capítulo e a distância ("há 2 páginas").
- Opção nas configurações para abrir direto esta tela, em vez da gaveta.

### Para decidir depois

- **"Também se chama…"**: juntar à mão dois nomes da mesma pessoa no modo sem IA ("Capitu" e "Capitolina"), guardado nos dados do livro.

## O que rolou?

*Desenho aprovado em 27/11/2026.*

O resumo do que aconteceu até aqui, para quem volta ao livro depois de alguns dias.

### Como abre

- **Ao abrir um livro parado**, aparece um **aviso pequeno no topo**: "Faz 9 dias. Quer ver o que rolou?", com um botão "Ver". Ele some sozinho em alguns segundos, e a tela só abre se você tocar.
- **Parada longa** (padrão: mais de 20 dias): a tela abre direto, sem aviso.
- A qualquer momento, pelo menu (Ferramentas › Fuxico › O que rolou?) ou por um gesto. Nada se perde ao fechar: a memória fica no arquivo do livro, então reabrir é instantâneo e funciona sem internet.

### Na medida do tempo parado

O tamanho do resumo acompanha há quanto tempo você não lê aquele livro. Os limites são configuráveis.

- **Parada curta (até 3 dias):** um lembrete rápido na **gaveta**, com "O que rolou?", há quanto tempo, capítulo e percentual; o cartão da IA "Nos últimos capítulos" com os resumos dos trechos da última sessão, num texto só; as pílulas "Quem tá na cena?"; e os botões "Ver tudo" (abre a tela completa) e "Continuar".
- **Parada média (4 a 20 dias):** a **tela completa**, com "A história até aqui" recolhida nas primeiras linhas e "Ler tudo".
- **Parada longa (mais de 20 dias):** a tela completa, com "A história até aqui" já aberta por inteiro.

### O que já existe

A tela completa com memória, pelo menu (Ferramentas › Fuxico › O que rolou?) e como ação para gestos: o último bloco lido ("Há pouco"), "Fios soltos", as pílulas de pessoas e animais ("Quem tá na cena?") e de lugares ("Onde"). Dois botões ficam sempre no pé da tela: "A história até aqui" e "Começo do capítulo"; o X volta ao livro. Os textos vêm em tópicos, uma frase em cada, em letra maior. "A história até aqui" também vem em tópicos: no primeiro teste no Kindle, tudo junto ficou com texto demais e letra pequena. Se não couber, passa de página com ‹ e ›. Se a memória acabar antes de onde a pessoa está, o primeiro cartão diz até onde ela vai. Ainda faltam o que depende das estatísticas de leitura, o "Logo antes desta página", e a gaveta curta.

**Sem memória** (ou antes do primeiro bloco): um cartão com o trecho logo antes da página, umas 75 palavras, e as pílulas dos nomes mais citados do capítulo anterior até aqui, com a contagem. Tocar num nome abre o "Quem é esse?". Só conta nome que apareça com maiúscula no meio de alguma frase, duas vezes ou mais, e olha no máximo as últimas 8 mil palavras.

**Aviso ao abrir:** com o livro parado há 3 dias ou mais (dá para escolher nunca, 2, 3, 7 ou 15), aparece no topo por 12 segundos "Faz 9 dias. Quer ver o que rolou?". A partir de 20 dias, a tela abre direto. Com memória, depois do primeiro bloco; sem memória, a partir da página 15, e aí nunca abre direto. Também vale para o livro que ficou aberto com o aparelho dormindo. A última leitura é a última virada de página, guardada nos dados do livro; abrir e fechar sem virar página não apaga a parada.

### Tela completa (com memória)

De cima para baixo:

1. **"O que rolou?"**, o título do livro e uma linha com há quanto tempo, em que capítulo e em que percentual você parou.
2. **"Da última vez você leu do cap. XXVIII ao XXXII, em 40 min":** sai das estatísticas de leitura do KOReader, sem IA. Uma sessão é uma sequência de páginas lidas sem pausa longa (a definir na implementação, por exemplo 30 minutos). Sem estatísticas, a linha não aparece.
3. **"A história até aqui"** no cartão invertido: o `resumo_ate_aqui` do último bloco lido por inteiro.
4. **"Fios soltos"** no cartão invertido: os `fios_soltos` do último bloco lido, o que está em aberto (promessas, dúvidas, conflitos). É o que dá vontade de continuar. Memórias geradas antes do prompt v3.2 não têm o campo, e a seção não aparece.
5. **"Na sua última sessão":** os `resumo_do_bloco` dos blocos que você leu na última sessão, numa linha do tempo vertical, marcando o trecho em que você está. Sem estatísticas, os dois ou três últimos blocos.
6. **"Quem tá na cena?":** pílulas com os personagens `presentes` no bloco atual. Tocar num nome abre a gaveta do "Quem é esse?".
7. **"Logo antes desta página":** os parágrafos da página anterior à atual, como trecho do livro. Não mostra a página atual, que você vai ver ao voltar; mostra o gancho da cena, que você não vê.
8. Botões **"Começo do capítulo"**, que leva ao início do capítulo atual guardando a posição para o "voltar" (para quem prefere reler a ler resumo), e **"Continuar lendo"**.

### Sem IA

Enxuta, só com o que dá para tirar do texto e das estatísticas:

1. O mesmo cabeçalho (título, há quanto tempo, capítulo, percentual) e a linha "Da última vez você leu…".
2. **"Logo antes desta página":** um trecho maior antes da posição atual.
3. **"Mais citados nos últimos capítulos":** pílulas com os nomes próprios mais frequentes, com a contagem, tocáveis como as de "Quem tá na cena?".
4. Com uma IA configurada, um convite para gerar a memória.
5. Botões "Começo do capítulo" e "Continuar lendo".

### Livro anterior da série

Ao começar um livro que é o volume 2 ou seguinte de uma série, se o volume anterior tiver memória, o "O que rolou?" mostra **"No livro anterior"**:

- o título do volume anterior;
- **"Como terminou":** o `resumo_do_bloco` do último bloco do volume anterior, no cartão da IA;
- **"Fios soltos"** do último bloco do volume anterior;
- **"Personagens do livro anterior":** os mais presentes no volume anterior, tocáveis para ver a última ficha de cada um;
- o botão "Começar a ler".

A série e o número vêm dos metadados do livro (o Calibre grava série e número no EPUB). *A confirmar na implementação: como achar o arquivo do volume anterior no Kindle (metadados do Calibre guardados pelo KOReader, histórico de leitura ou busca na pasta de livros).*

Depois, já lendo o volume novo, o "Quem é esse?" pode procurar também na memória do volume anterior quando o nome ainda não apareceu na memória do atual.

## Quem tá na cena?

*Desenho aprovado em 27/11/2026.*

Quem e o que aparece no trecho em que você está, o antigo "X-Ray do capítulo". A ideia central é separar **quem está na página que você está vendo** de **quem está no trecho**.

### O que já existe

Feita em 03/12/2026, pelo menu e como ação para gestos (os cantos da tela se configuram no gerenciador de gestos do KOReader). Diferenças do desenho: cada pessoa da página mostra só a **primeira frase** da ficha, e "Também neste trecho" são pílulas, para ter pouco texto. Os lugares da página entram em "Onde". Nomes da página que a memória ainda não conhece aparecem em **"Ainda sem ficha"**. Quem aparece na página é achado pelo nome, pelos apelidos e pelo primeiro nome; quem narra em primeira pessoa quase nunca é achado.

### Como abre

Por um gesto, por um toque no canto da tela (configurável) ou pelo menu. Abre na gaveta.

### Com memória

1. "Quem tá na cena?" e uma linha com o capítulo, o título dele e "até a pág. N".
2. **"Nesta página":** cartões com nome, tipo e a ficha de quem aparece na página aberta. Para saber quem está na página, o plugin procura os nomes e apelidos da memória no texto da página atual.
3. **"Também neste trecho":** lista mais leve com as outras pessoas `presentes` no bloco, cada uma com uma descrição de poucas palavras (o começo da ficha).
4. **"Onde":** pílulas com os lugares `presentes` no bloco.

Tocar em qualquer nome ou lugar abre a gaveta do "Quem é esse?".

### Sem memória

1. "Quem tá na cena?" e "do começo do capítulo até aqui".
2. **"Nesta página":** pílulas com os nomes próprios da página aberta.
3. **"Mais citados neste capítulo":** os nomes próprios do começo do capítulo até a posição atual, com a contagem e uma barrinha proporcional. Usa a mesma proteção de nomes próprios do "Quem é esse?". Pessoas e lugares vêm misturados, porque sem IA não dá para separar.
4. Com uma IA configurada, um convite para gerar a memória.

## Onde eu parei?

*Desenho aprovado em 27/11/2026.*

Para **se achar no livro**: em que ponto do capítulo você está, quanto falta e como voltar se perdeu a página. O "O que rolou?" responde o que aconteceu na história; o "Onde eu parei?" responde onde você está no livro.

### Como abre

Por um gesto, pelo menu ou, se ligado, ao abrir o livro. Abre na gaveta.

Se o "abrir ao retomar" estiver ligado e o livro estiver parado há tempo suficiente para o aviso do "O que rolou?", vale o "O que rolou?": as duas coisas não aparecem juntas ao abrir o livro.

### Com memória

1. "Onde eu parei?", o título do livro e o percentual do livro.
2. **O capítulo atual** (número e título), com uma barra de progresso **dentro do capítulo** ("pág. 3 de 5 do capítulo") e **quanto falta para terminar** ("uns 4 min para terminar"), calculado pelo ritmo de leitura das estatísticas do KOReader. Sem estatísticas, sem a estimativa de tempo.
3. **"Neste trecho"** no cartão invertido: o `resumo_do_bloco` do trecho em que você está, seguindo a mesma regra do resto do plugin (só o que já foi lido).
4. **"Suas últimas paradas":** os lugares onde você parou de ler, com dia, hora e capítulo, tirados das estatísticas do KOReader. A primeira é a posição atual ("você está aqui"). Tocar numa parada leva até ela, guardando a posição para o "voltar". Resolve a página perdida: o livro abriu no lugar errado, alguém mexeu no Kindle, você foi parar num link ou numa nota, ou pulou páginas sem querer.

### Sem memória

Igual, trocando "Neste trecho" por **"Como o capítulo começou"**: o primeiro parágrafo do capítulo atual, como trecho do livro, para situar a cena.

## Parei de ler aqui

*Decidido em 07/12/2026, a partir de uma conversa sobre retomar a leitura no ponto exato da página.*

O KOReader reabre o livro na página certa, mas não mostra **onde na página** a pessoa parou, e ela relê a página inteira. Esta função resolve isso sem marcar trechos à mão.

### Como funciona

1. Ao parar de ler, segurar o dedo na palavra e tocar em **Parei de ler aqui**. O botão fica no menu de seleção e no dicionário (e embaixo dos ícones no Zen OS).
2. Ao voltar ao livro, a palavra aparece **invertida** (fundo preto, letra branca), o destaque mais legível em e-ink.
3. A marca some quando a pessoa **avança para a próxima tela**. Voltar uma página **não** apaga a marca.

Só existe uma marca por livro: marcar outra palavra substitui a anterior.

### Detalhes

- Não é um destaque do KOReader: não entra na lista de destaques nem nas anotações do livro.
- A posição é guardada como posição no texto (xpointer), então sobrevive a mudar a fonte ou a margem.
- Se a palavra não está na página aberta, aparece o aviso "Você parou na página N." com o botão **Ir**. Também há **Ferramentas › Fuxico › Ir para onde parei** e uma ação para o Gerenciador de gestos.
- Só vale para EPUB e outros livros de texto corrido.

## Página mais lida

Guarda a página mais avançada que a pessoa **realmente leu**, para voltar a ela depois de pular pelo livro (sumário, barra de progresso, uma menção do "Quem é esse?"). Inspirada no patch "Track Reading Location" da comunidade, reescrita para o plugin.

- Virar para frente até 2 páginas, ou voltar 1, é leitura: a referência avança sozinha, sem nada na tela.
- Pular mais que isso, para trás ou para frente, mostra um botão na parte de baixo, à esquerda: **‹ Voltar à página mais lida**. Tocar nele volta, guardando a posição para o "voltar" nativo do KOReader.
- Tocar no ✕ aceita a página de agora como nova referência. Ler normalmente até a referência, ou além dela, também esconde o botão.
- Mudar a fonte ou a margem não conta como pulo.
- **Ferramentas › Fuxico › Ir para a página mais lida** e a ação do Gerenciador de gestos funcionam sempre. O botão pode ser desligado em **Botão para voltar à página mais lida**.
- A referência fica na pasta `.sdr` do livro.

## Configurações

Ficam no menu nativo do KOReader, em **Ferramentas › Fuxico** (com um livro aberto), organizadas **por função**. O menu nativo não tem uma segunda linha por item, então o estado atual aparece no próprio texto do item (por exemplo, "Avisar quando sumiu por: 30 páginas").

No menu, cada seção de função se chama **Ajustes do "…"** (por exemplo, Ajustes do "Quem é esse?"), e não só o nome da função. Com o nome sozinho, o item parecia ser a própria função, e não as opções dela.

### Memória deste livro

A única seção que vale só para o livro aberto.
- Estado: quantos trechos estão prontos e até que capítulo ("32 de 61 trechos prontos · até o cap. XL"), ou o progresso quando está gerando.
- Gerar agora.
- Gerar à frente: quantos capítulos adiante (1, 2 ou 5).
- **Modo releitura:** libera o livro inteiro só neste livro, para quem já sabe o final.
- **Desligar o Fuxico neste livro:** o botão some do dicionário e do menu de seleção só neste livro (não ficção, contos, livros técnicos). PDFs já ficam de fora.
- **Exportar e importar a memória:** copiar o `memoria.json` para uma pasta e trazer de outra (backup, outro aparelho, base compartilhada).
- Apagar a memória deste livro.

### Ajustes do "Quem é esse?"

- Só em nomes próprios (ligado).
- Avisar quando sumiu por: 30 páginas.
- Mostrar a miniatura da linha do tempo (ligado).
- Abrir direto a tela completa (desligado).

### O que rolou?

- Avisar ao abrir um livro parado há mais de: desligado, 1, 3 ou 7 dias.
- Parada curta até: 3 dias. Parada longa a partir de: 20 dias (abre direto, sem aviso).
- Mostrar o livro anterior da série (ligado).
- Ligar a um gesto (explica o caminho no Gerenciador de gestos do KOReader).

### Quem tá na cena?

- Ligar a um gesto ou a um canto da tela.
- Mostrar lugares (ligado).

### Onde eu parei?

- Abrir ao retomar a leitura (desligado). Se o aviso do "O que rolou?" também valer para aquele livro, ele tem prioridade.
- Quantas paradas mostrar: 3 ou 5.

### Inteligência artificial

- Modo: nenhum (só sem IA), nuvem ou PC.
- Serviço: Gemini, Claude, DeepSeek ou Groq.
- Chave de API, mostrada mascarada (só os 4 últimos caracteres).
- **Importar chave de arquivo:** lê um `fuxico-chave.txt` copiado pelo USB para a raiz do Kindle e apaga o arquivo depois de importar.
- Testar conexão.
- Quando gerar: só no Wi-Fi, e **só carregando** ou com **bateria mínima** (padrão: 30%).
- **Uso:** "Este mês: 38 trechos gerados", e um **limite mensal** opcional para os serviços pagos.

### Sobre e privacidade

- Versão e link do repositório.
- Em poucas linhas, o que sai do Kindle e quando.

### O menu cresce com o plugin

O menu só mostra opções que já funcionam:
- **Etapa 1:** Quem é esse? e Sobre e privacidade.
- **Etapa 2:** entram Memória deste livro e Inteligência artificial.
- **Etapa 3:** entram O que rolou?, Quem tá na cena? e Onde eu parei?.

### Onde ficam guardadas

- Configurações gerais e chave de API: num arquivo próprio do plugin, na pasta de configurações do KOReader, só no Kindle.
- Configurações por livro (releitura, desligado neste livro) e a memória: na pasta `.sdr` do livro.
