# Roteiro

## Feito

- [x] Teste de qualidade das IAs com *Dom Casmurro* no modo livro inteiro ([resultado](teste-dom-casmurro.md))
- [x] Prompt v2, corrigido a partir dos erros do teste, e segunda rodada do Claude com ele ([resultado](teste-dom-casmurro.md#rodada-2-prompt-v2))
- [x] Formato da memória com lista única de personagens ([formato](formato-memoria.md))
- [x] Documentação inicial
- [x] Design das quatro funções ("Quem é esse?", "O que rolou?", "Quem tá na cena?" e "Onde eu parei?") e do menu de configurações, com as funções nomeadas como perguntas ([design](design.md), [funções](funcoes.md))

## 1. "Quem é esse?" sem IA

A primeira função, sem depender de nada externo. Funciona no KOReader do computador e no Kindle; faltam só os casos do último item.

- [x] Esqueleto do plugin (`_meta.lua`, `main.lua`, tradução pt-BR)
- [x] Menu inicial em Ferramentas › Fuxico: "Quem é esse?" e "Sobre e privacidade"
- [x] "Quem é esse?" no menu de seleção de texto, com a camada 1 da proteção (só nomes próprios)
- [x] "Quem é esse?" também no dicionário, que é o que abre ao segurar o dedo numa palavra só
- [x] Busca de todas as menções até a posição atual, em segundo plano
- [x] Camada 2 da proteção ("Não parece ser um nome", com Dicionário e Buscar)
- [x] Gaveta sem memória: resumo, aviso de sumiço, miniatura da linha do tempo, última vez, primeira aparição
- [x] Tela completa: linha do tempo grande, filtros e cartões
- [x] Ir até a menção guardando a posição para o "voltar" nativo
- [x] Ferramentas de tradução (extrair e compilar) e testes da lógica sem IA
- [x] Testar no KOReader do computador, com o teste automático de `ferramentas/testes/koreader/` (27/11/2026, KOReader para Mac v2026.07.2)
- [x] Fazer o botão "Quem é esse?" aparecer no Kindle com o Zen OS instalado ([integração com o Zen OS](arquitetura.md#integração-com-o-zen-os), 28/11/2026)
- [x] Testar no Kindle 10ª geração, seguindo o [checklist do teste no Kindle](teste-no-kindle.md) (29/11 a 02/12/2026)
- [x] Corrigir o que saiu do teste (PR #7): busca só da palavra inteira, busca guardada, botão de voltar às menções, miniatura por densidade, opções do menu, respiro e fantasma na tela completa
- [x] Lista de palavras comuns para quando o livro não dá pistas (PR #8)
- [ ] Conferir no Kindle o que falta: livro de 1.000 páginas, PDF, livro sem sumário e girar a tela

## 2. Memória direto no Kindle

- [x] Conversão de posição do KOReader para (fragmento, palavra), em `fuxico/posicao.lua`, com o mesmo cálculo no PC em `ferramentas/memoria/posicao.py`
- [x] Conferir no motor do KOReader se a contagem bate com a do PC ([resultado](formato-memoria.md#posição-no-texto), 02/12/2026)
- [x] Divisão em blocos, em `fuxico/blocos.lua` (0,87 s no Kindle para *Jogos Vorazes*)
- [x] Gravar, ler e consultar o `memoria.json` na pasta `.sdr`, em `fuxico/memoria.lua`
- [x] Conferir se a memória é do arquivo aberto, com as `impressoes` (`fuxico/impressao.lua`)
- [ ] Levar o `memoria.json` junto quando o livro muda de pasta ou de nome no KOReader
- [x] Serviço de IA: Claude primeiro, com interface comum para os outros (`fuxico/servicos/claude.lua`)
- [x] Pedido, checagem e geração de um bloco (`fuxico/pedido.lua`, `checagem.lua` e `gerador.lua`), com respostas simuladas
- [x] Gerar a memória no PC, sem chave de API, com `ferramentas/memoria/gerar.lua` (primeiro teste: 30 blocos de *Jogos Vorazes*, escritos numa conversa só; não vale como teste do prompt)
- [ ] Gerar um livro com a API do Claude, com uma chave (adiado)
- [ ] Geração aos poucos, à frente da leitura, só com Wi-Fi e bateria suficiente
- [x] Prompt v3 para o modo aos poucos, já no formato da lista única de personagens ([prompt](../prompts/memoria-aos-poucos.md))
- [x] Checagem de spoiler de nomes e de limites de palavras, com nova tentativa só do que falhou
- [ ] Menu "Memória deste livro": estado, gerar agora, gerar à frente, modo releitura, desligar neste livro, apagar
- [ ] Menu "Inteligência artificial": modo, serviço, chave mascarada, importar chave de arquivo, testar conexão
- [ ] Gerar só no Wi-Fi, só carregando ou com bateria mínima
- [ ] Contador de uso no mês e limite mensal opcional
- [x] Testar o prompt v3: rodar o modo aos poucos com *Dom Casmurro* e comparar com as rodadas do livro inteiro ([resultado](teste-dom-casmurro.md#rodada-3-prompt-v3-aos-poucos))
- [x] Prompt v3.2: fios soltos ([prompt](../prompts/memoria-aos-poucos.md)), com o gerador do teste já preparado para o campo novo
- [x] Prompt v3.3: lugares na lista, com `tipo` pessoa ou lugar, e o gerador do teste preparado para isso
- [x] Prompt v3.4: `tipo` animal
- [x] Prompt v3.5: descrição no lugar do nome ("mãe de Katniss")
- [x] Prompt v3.6: frases curtas, que viram tópicos, e regra de grupos
- [ ] Testar o prompt v3.6 (o v3.1 com fichas condensadas, quem entra na lista e personagens antigos sem ficha, mais os fios soltos do v3.2 e os lugares do v3.3) e a Gemini no modo aos poucos

## 3. Telas que usam a memória

- [x] "Quem é esse?" com ficha, testado no Kindle: tipo, apelidos, rodapé (atualizada em, primeira vez, aparece mais com) e histórico da ficha
- [x] O que rolou? com memória: tela completa, pelo menu e por gesto
- [x] Aviso ao abrir um livro parado, e tela aberta direto depois de 20 dias
- [x] O que rolou? sem memória
- [ ] O que rolou?: a gaveta curta
- [ ] "Da última vez você leu…" e "Na sua última sessão", a partir das estatísticas do KOReader
- [x] Fios soltos no O que rolou?
- [x] Botão "Começo do capítulo"
- [x] Quem tá na cena? (com e sem memória): "Nesta página", "Também neste trecho" e "Onde"
- [ ] Onde eu parei? (com e sem memória): progresso no capítulo, tempo para terminar e últimas paradas a partir das estatísticas do KOReader
- [ ] Ações para o Gerenciador de gestos do KOReader
- [x] "Parei de ler aqui": palavra destacada ao voltar, até avançar para a próxima tela
- [x] Página mais lida, com botão para voltar depois de pular pelo livro
- [ ] Conferir "Parei de ler aqui" e a página mais lida no Kindle (palavra no meio de uma linha, fim de capítulo, mudar a fonte)

## 4. Modo privado no PC

- [ ] Processador em Python: EPUB → blocos → Ollama → `memoria.json`
- [ ] Integração com o Calibre
- [ ] Levar o arquivo para o Kindle junto com o livro
- [ ] Medir tempo e qualidade na GTX 1650 (modelos de 4B e 8B)

## 5. Acabamento

- [ ] Apelidos e nomes compostos
- [ ] Livros sem capítulos
- [ ] Livros muito longos
- [ ] Publicar no `koreader/contrib` e nas lojas de plugins (App Store, Storefront)

## Depois

- [ ] Base compartilhada, fase 1: domínio público com curadoria ([detalhes](base-compartilhada.md))
- [ ] Estante de Clássicos Brasileiros
- [ ] Exportar e importar a memória de um livro
- [ ] "Também se chama…": juntar nomes à mão no modo sem IA
- [ ] Livro anterior da série no O que rolou?, e o "Quem é esse?" procurando também na memória do volume anterior
