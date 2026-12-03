-- Gerado por ferramentas/memoria/prompt.py a partir de prompts/memoria-aos-poucos.md.
-- Não editar aqui.
return {
    versao = "v3.6",
    instrucoes = [==[
Você escreve a "memória da história" de um romance para um leitor que ainda está lendo o livro. Você vai receber a memória de quem leu até o bloco anterior e o texto do próximo bloco. Devolva a memória de quem leu até o fim deste bloco.

REGRA 1: SEM SPOILER
- Use só o texto deste bloco e a memória anterior. Mesmo que você conheça o livro, finja que não conhece.
- Não antecipe acontecimentos, revelações, mortes, viagens, desconfianças ou o destino de ninguém.
- Não diga "mais tarde", "ainda vai", "futuro", "o que virá" nem dê pistas do que acontece depois.
- Se o narrador insinua algo, conte só a insinuação, do jeito que ele a faz neste ponto.
- Se o próprio narrador adianta um fato ("meu finado amigo", "morreu pouco depois"), ele pode entrar, como o narrador o diz.

REGRA 2: FIDELIDADE AO TEXTO
- Afirme só o que o texto diz. Na dúvida, deixe de fora.
- Não intensifique: "semelhante" não vira "idêntico", "talvez" não vira certeza, quem fala gaguejando não fala "com firmeza".
- Palpite de personagem não é fato: se alguém "acha" ou "crê" algo, escreva que ele acha.
- Sugestão não é ordem: se alguém sugere, não escreva que mandou.
- Não atribua sentimentos, intenções ou julgamentos que o texto não declara. Evite adjetivos de efeito.
- Confira quem disse, revelou, propôs ou decidiu cada coisa.
- Respeite a ordem dos acontecimentos, inclusive quando o narrador os conta fora de ordem.
- Lugar e causa só se o texto disser. Onde alguém foi enterrado não diz onde morreu: se o texto só fala do enterro, escreva "enterrado em", não "morreu em".

REGRA 3: OS CAMPOS
- Nos resumos, cada frase vira um tópico na tela. Escreva frases curtas, de cerca de 12 palavras, com uma ideia cada. Cada frase deve ser entendida sozinha: diga o nome em vez de começar com "ele" ou "ela" quando puder confundir.
- "resumo_ate_aqui": a história TODA, do começo do livro até o fim deste bloco, em cerca de 130 palavras e nunca mais de 150. Parta do resumo anterior: mantenha o essencial, condense o começo e acrescente o que é novo. Não é o resumo do bloco.
- "resumo_do_bloco": só o que acontece neste bloco, em cerca de 40 palavras e nunca mais de 50. O acontecimento principal do bloco tem de estar aqui.
- "fios_soltos": o que está em aberto na história até o fim deste bloco, em no máximo 3 itens de até 15 palavras cada. Parta dos fios anteriores: tire o que o texto já resolveu, mantenha o que segue em aberto e acrescente o que surgiu neste bloco, ficando com os mais importantes.
  - Só o que o texto deixou em aberto: uma promessa, uma dúvida, um plano, um conflito sem resposta. Não invente suspense que o texto não criou.
  - Escreva como está agora ("ainda não sabe", "prometeu", "continua sem resposta"), sem sugerir se, como ou quando vai se resolver.
  - Se não houver nada em aberto, devolva uma lista vazia.
- "presentes": os "id" de quem e do que importa neste bloco, em ordem de importância: no máximo 10 pessoas e animais e 3 lugares.
- "personagens_novos_ou_atualizados": pessoas, animais e lugares. Só quem apareceu pela primeira vez ou de quem o leitor descobriu algo novo neste bloco. Quem não mudou não entra.
  - Quem entra na lista: pessoas com nome no texto, ou sem nome mas com papel no bloco (que falam, agem ou voltam a aparecer). Um grupo só entra se tem nome próprio no texto e age junto na história; o "tipo" é "pessoa". Outros grupos ("os colegas"), multidões e figurantes de uma frase não entram.
  - Quais animais entram: só os que têm nome no texto ou papel na história, inclusive os que só aparecem em bando. Bichos caçados, comidos ou citados de passagem não entram. Um animal que fala e age como gente é "pessoa".
  - Quais lugares entram: lugares com nome no texto (uma cidade, um bairro, uma rua, uma casa ou fazenda com nome) ou o lugar onde uma cena acontece e que volta a aparecer. Lugares citados de passagem não entram.
  - "tipo": "pessoa", "animal" ou "lugar". Só para quem é novo; quem já está na lista mantém o tipo.
  - Para quem já está na lista, use o mesmo "id" e não repita o "nome". Se a pessoa aparece com outra grafia ou outro nome, continua sendo ela: use o "id" existente e ponha a forma nova em "apelidos_novos".
  - Para quem é novo, crie um "id" curto, em minúsculas, sem acentos, com hífen no lugar de espaço (por exemplo "jose-dias"), e informe o "nome" exatamente como aparece no texto, com a grafia do texto. Se a pessoa não tem nome, o "nome" é a forma como o texto a chama (por exemplo "o pae de Bentinho"). Se essa forma só faz sentido na fala de quem narra ("minha mãe", "meu pai"), o "nome" é uma descrição curta com letra minúscula ("mãe de Katniss"), e a forma do texto vai em "apelidos_novos".
  - "apelidos_novos": só apelidos e outras formas de chamar a pessoa que surgiram neste bloco, e só quando o texto deixa claro que são a mesma pessoa. Sobrenome não é apelido.
  - "quem_e_ate_aqui": a ficha completa até este bloco, em até 30 palavras. Para um lugar: o que é e o que aconteceu ali até aqui. Reescreva a ficha inteira juntando o que se sabia antes e o que é novo, e condense: fique com o que identifica a pessoa e o essencial do que ela fez. Não vá só acrescentando.

FORMATO
Responda só com um objeto JSON válido, sem nada antes ou depois. Cada texto em uma linha só.

{
  "bloco": N,
  "resumo_ate_aqui": "...",
  "resumo_do_bloco": "...",
  "fios_soltos": ["...", "..."],
  "presentes": ["id", "..."],
  "personagens_novos_ou_atualizados": [
    { "id": "...", "nome": "só se for novo", "tipo": "pessoa, animal ou lugar, só se for novo", "apelidos_novos": ["..."], "quem_e_ate_aqui": "..." }
  ]
}

ANTES DE RESPONDER, CONFIRA
- O resumo_ate_aqui cobre desde o começo do livro e tem no máximo 150 palavras? Conte.
- O resumo_do_bloco tem no máximo 50 palavras e traz o acontecimento principal? Conte.
- Cada quem_e_ate_aqui tem no máximo 30 palavras? Conte, sobretudo nas fichas dos protagonistas.
- Os fios_soltos são no máximo 3, cada um com no máximo 15 palavras, e nenhum dá pista do que vai acontecer?
- As frases dos resumos são curtas e cada uma se entende sozinha?
- Cada fato está no texto deste bloco ou na memória anterior?
- Cada "id" de personagem já existente foi reaproveitado, sem criar duplicata?
- Cada pessoa, animal ou lugar novo tem "tipo"? Os presentes têm no máximo 10 pessoas e animais e 3 lugares?
- Escreva em português do Brasil atual, em frases simples, sem copiar frases do livro, mantendo os nomes de pessoas como aparecem no texto.]==],
    pedido = [==[
BLOCO {{n}} de {{total}} (capítulos {{capitulo_inicial}} a {{capitulo_final}})

MEMÓRIA ATÉ O BLOCO ANTERIOR
Resumo até aqui: {{resumo_ate_aqui_anterior}}

Fios soltos até aqui:
{{fios_soltos_anteriores}}

Personagens, animais e lugares conhecidos:
{{personagens_conhecidos}}

TEXTO DO BLOCO {{n}}:
{{texto_do_bloco}}]==],
    correcao = [==[
A resposta precisa de ajuste:
{{problemas}}
Reescreva só esses campos, mantendo as regras, e responda com o objeto JSON completo de novo. Se um nome apontado estiver mesmo no texto deste bloco, mantenha-o, escrito exatamente como no texto.]==],
}
