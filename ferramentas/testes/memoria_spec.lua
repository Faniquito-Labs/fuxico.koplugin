-- Recebe o caminho de um arquivo para gravar. Roda no testar.py (com um json de mentira) e também
-- no LuaJIT do KOReader (com o json de verdade).
local ARQUIVO = ...
local Memoria = require("fuxico/memoria")

local falhas = {}
local function confere(descricao, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %s, veio %s", descricao, tostring(esperado), tostring(obtido)))
    end
end

local function bloco(n)
    return {
        bloco = n,
        inicio = { fragmento = n, palavra = 0 },
        fim = { fragmento = n, palavra = 100 },
        capitulos = { "Cap " .. n, "Cap " .. n },
        de = 1, ate = 2, palavras = 100,
    }
end

local m = Memoria.nova({ titulo = "Dom Casmurro" }, { modo = "nuvem" })
confere("nova é válida", Memoria.problema(m), nil)

local ok, erro = Memoria.incorporar(m, bloco(2), { resumo_ate_aqui = "x" })
confere("não pula bloco", ok, nil)
confere("diz qual faltou", erro, "bloco 2 no lugar do 1")
confere("resposta sem resumo é recusada", Memoria.incorporar(m, bloco(1), {}), nil)
confere("novo sem nome é recusado", Memoria.incorporar(m, bloco(1), {
    resumo_ate_aqui = "x",
    personagens_novos_ou_atualizados = { { id = "a", nome = "A" }, { id = "b" } },
}), nil)
confere("recusa não deixa rastro", #m.personagens + #m.blocos, 0)

confere("bloco 1", Memoria.incorporar(m, bloco(1), {
    resumo_ate_aqui = "Bentinho apresenta a casa.",
    resumo_do_bloco = "A casa.",
    fios_soltos = { "a promessa" },
    presentes = { "bentinho", "matacavalos", "ninguem" },
    personagens_novos_ou_atualizados = {
        { id = "bentinho", nome = "Bentinho", tipo = "pessoa", apelidos_novos = { "Dom Casmurro", "bentinho" },
            quem_e_ate_aqui = "O narrador." },
        { id = "matacavalos", nome = "Matacavalos", tipo = "lugar", apelidos_novos = {}, quem_e_ate_aqui = "A rua." },
    },
}), true)
confere("bloco 2", Memoria.incorporar(m, bloco(2), {
    resumo_ate_aqui = "Chega a Capitu.",
    presentes = { "capitu", "bentinho" },
    personagens_novos_ou_atualizados = {
        { id = "bentinho", nome = "Bento Santiago", apelidos_novos = { "Santiago" }, quem_e_ate_aqui = "Apaixonado." },
        { id = "capitu", nome = "Capitu", tipo = "pessoa", apelidos_novos = { "Santiago" }, quem_e_ate_aqui = "A vizinha." },
        { id = "matacavalos", quem_e_ate_aqui = "A rua." },
    },
}), true)
confere("memória válida", Memoria.problema(m), nil)
confere("presente desconhecido sai", #m.blocos[1].presentes, 2)
confere("apelido igual ao nome não repete", #Memoria.personagemAte(m.personagens[1], 1).apelidos, 1)
confere("ficha igual não repete", #Memoria.porId(m, "matacavalos").fichas, 1)
confere("só o que é do formato", m.blocos[1].de, nil)

-- Sem spoiler.
confere("no bloco 1 ninguém sabe da Capitu", #Memoria.procurar(m, "Capitu", 1), 0)
confere("no bloco 2, sim", Memoria.procurar(m, "capitu,", 2)[1].ficha.quem_e_ate_aqui, "A vizinha.")
confere("ficha do bloco 1", Memoria.procurar(m, "Dom Casmurro", 1)[1].ficha.quem_e_ate_aqui, "O narrador.")
confere("ficha do bloco 2", Memoria.procurar(m, "Dom Casmurro", 2)[1].ficha.quem_e_ate_aqui, "Apaixonado.")
confere("nome novo vira apelido, só a partir daqui", #Memoria.procurar(m, "Bento Santiago", 1), 0)
confere("nome novo achado depois", Memoria.procurar(m, "Bento Santiago", 2)[1].nome, "Bentinho")
confere("apelido de dois devolve os dois", #Memoria.procurar(m, "Santiago", 2), 2)
confere("nada lido, nada mostrado", #Memoria.procurar(m, "Bentinho", 0), 0)
confere("nome vazio", #Memoria.procurar(m, "", 2), 0)
confere("presentes do bloco 2", Memoria.presentes(m, 2)[1].nome, "Capitu")
confere("presentes sem bloco", #Memoria.presentes(m, 0), 0)
confere("tipo animal", Memoria.tipo({ tipo = "animal" }), "animal")
confere("tipo desconhecido é pessoa", Memoria.tipo({ tipo = "robô" }), "pessoa")
confere("tipo lugar", Memoria.procurar(m, "Matacavalos", 1)[1].tipo, "lugar")

confere("aparece mais com, sem lugares", table.concat(Memoria.apareceMaisCom(m, "bentinho", 2), "|"), "Capitu")
confere("aparece mais com, sem spoiler", #Memoria.apareceMaisCom(m, "bentinho", 1), 0)
local haymitch = { nome = "Haymitch Abernathy", apelidos = {
    { apelido = "Haymitch", desde_bloco = 2 }, { apelido = "Bebum", desde_bloco = 1 } } }
confere("nome curto", Memoria.nomeCurto(haymitch, 2), "Haymitch")
confere("nome curto, só o já conhecido", Memoria.nomeCurto(haymitch, 1), "Haymitch Abernathy")
local historico = Memoria.resumirHistorico{ { capitulo = "1", v = 1 }, { capitulo = "1", v = 2 }, { capitulo = "2", v = 3 } }
confere("histórico por capítulo", #historico, 2)
confere("histórico fica com a última", historico[1].v, 2)
confere("sem título de capítulo não junta", #Memoria.resumirHistorico{ { capitulo = "" }, { capitulo = "" } }, 2)
confere("ao lado do livro", Memoria.caminhoAoLado("/a.b/Dom Casmurro.epub"), "/a.b/Dom Casmurro.memoria.json")

local rue = { nome = "garota de doze anos", apelidos = { { apelido = "Rue", desde_bloco = 3 } }, id = "r",
    desde_bloco = 1, fichas = {} }
confere("nome mostrado antes", Memoria.nomeMostrado(rue, 2), "garota de doze anos")
confere("nome mostrado depois", Memoria.nomeMostrado(rue, 3), "Rue")
confere("nome mostrado: curto segue o próprio", Memoria.nomeCurto(rue, 3), "Rue")
confere("também: a forma antiga", Memoria.personagemAte(rue, 3).outros[1], "garota de doze anos")
confere("pedaço do nome não troca", Memoria.nomeMostrado({ nome = "garota Avox",
    apelidos = { { apelido = "Avox", desde_bloco = 1 } } }, 1), "garota Avox")
local rolou = Memoria.oQueRolou(m, 2)
confere("rolou: resumo", rolou.ate_aqui, "Chega a Capitu.")
confere("rolou: só trechos com texto", #rolou.trechos, 1)
confere("rolou: pessoas", #rolou.pessoas, 2)
confere("rolou: lugares do bloco 1", #Memoria.oQueRolou(m, 1).lugares, 1)
confere("rolou: nada lido", Memoria.oQueRolou(m, 0), nil)

package.preload["ffi/util"] = package.preload["ffi/util"] or function() return { template = function(s) return s end } end
local Textos = require("fuxico/componentes/textos")
local topicos = Textos.topicos("D. Glória chegou. Ele riu! Ela disse que o Sr. Silva viria")
confere("tópicos", #topicos, 3)
confere("tópicos: abreviação não corta", topicos[1], "D. Glória chegou.")
confere("tópicos: fim sem ponto", topicos[3], "Ela disse que o Sr. Silva viria")
confere("tópicos: vazio", #Textos.topicos(""), 0)

local Parada = require("fuxico/parada")
local DIA = 86400
confere("parada: dias inteiros", Parada.dias(0, 9 * DIA + 100), 9)
confere("parada: menos de um dia", Parada.dias(1000, 1000 + DIA - 1), 0)
confere("parada: relógio para trás", Parada.dias(5000, 1000), 0)
confere("parada: sem data", Parada.dias(nil, 1000), 0)
confere("parada: curta", Parada.oQueFazer(2, 3), nil)
confere("parada: média", Parada.oQueFazer(3, 3), "avisar")
confere("parada: quase longa", Parada.oQueFazer(19, 3), "avisar")
confere("parada: longa", Parada.oQueFazer(20, 3), "abrir")
confere("parada: desligada", Parada.oQueFazer(90, 0), nil)

local gente = Memoria.nova()
local function pessoa(id, nome, desde, apelidos, tipo)
    local lista_apelidos = {}
    for _, a in ipairs(apelidos or {}) do
        table.insert(lista_apelidos, { apelido = a, desde_bloco = desde })
    end
    table.insert(gente.personagens, { id = id, nome = nome, tipo = tipo or "pessoa", desde_bloco = desde,
        apelidos = lista_apelidos, fichas = {} })
end
pessoa("peeta", "Peeta Mellark", 2)
pessoa("katniss", "Katniss", 1, { "Katniss Everdeen" })
pessoa("prim", "Prim", 1, { "Primrose Everdeen" })
pessoa("mae", "mãe de Katniss", 1)
pessoa("d12", "Distrito 12", 1, {}, "lugar")
pessoa("grupo", "Tributos Carreiristas", 1)
local function achados(nome, n)
    local ids = {}
    for _, v in ipairs(Memoria.procurar(gente, nome, n)) do
        table.insert(ids, v.id)
    end
    return table.concat(ids, " ")
end
confere("parte do nome", achados("Peeta", 2), "peeta")
confere("parte do nome, sem spoiler", achados("Peeta", 1), "")
confere("sobrenome de dois", achados("Everdeen", 2), "katniss prim")
confere("parte de apelido", achados("Primrose", 2), "prim")
confere("exato ganha da parte", achados("Katniss", 2), "katniss")
confere("pedaço de palavra não é parte", achados("Peet", 2), "")
confere("lugar não por parte", achados("Distrito", 2), "")
confere("minúscula não acha parte", achados("peeta", 2), "")
confere("grupo pela parte", achados("Carreiristas", 2), "grupo")

local Citados = require("fuxico/citados")
local function citados(t)
    local partes = {}
    for _, c in ipairs(Citados.nomes(t)) do
        table.insert(partes, c.nome .. " " .. c.vezes)
    end
    return table.concat(partes, ", ")
end
confere("citados: conta e junta o nome completo",
    citados("Então Peeta riu. Vi Peeta de novo.\nEra Peeta Mellark, o Peeta da padaria."), "Peeta 4")
confere("citados: começo de frase não prova", citados("Agradeço muito. Agradeço a todos.\n– Obrigada – disse. – Obrigada!"), "")
confere("citados: depois de travessão não prova", citados("– Claro que sim.\n– Claro!"), "")
confere("citados: número faz parte", citados("ela veio do Distrito 12 e voltou ao Distrito 12."), "Distrito 12 2")
confere("citados: uma vez só não entra", citados("viu Rue e foi embora."), "")
confere("citados: título em maiúsculas não conta", citados("o CAPÍTULO e o CAPÍTULO"), "")
confere("citados: nome com ligação", citados("no Rio de Janeiro, e o Rio de Janeiro."), "Rio de Janeiro 2")
confere("citados: vazio", citados(""), "")
confere("trecho curto fica inteiro", Citados.trecho("Um dia.\n\nOutro dia. "), "Um dia.\nOutro dia.")
local longo = string.rep("palavra ", 100) .. "fim. Começa aqui " .. string.rep("palavra ", 60) .. "fim."
confere("trecho longo começa na frase", Citados.trecho(longo):sub(1, 12), "Começa aqui")
confere("trecho cortado ganha reticências", Citados.trecho("Ele foi até a"), "Ele foi até a…")
confere("trecho cortado em letra com acento", Citados.trecho("Ele foi até"), "Ele foi até…")
confere("trecho inteiro não ganha", Citados.trecho("Ele foi.”"), "Ele foi.”")
confere("trecho sem frase não some", #Citados.trecho(string.rep("palavra ", 500)) > 100, true)

local function cena(texto_da_pagina, n, nomes)
    local c = Memoria.cena(gente, n, texto_da_pagina, nomes)
    local partes = {}
    for _, visto in ipairs(c.na_pagina) do
        table.insert(partes, visto.id)
    end
    return table.concat(partes, " "), c
end
confere("cena: na ordem da página", (cena("Prim riu. — Peeta! — disse Katniss.", 2)), "prim peeta katniss")
confere("cena: sem spoiler", (cena("Peeta entrou.", 1)), "")
confere("cena: descrição em começo de frase", (cena("Mãe de Katniss? Não.", 1)), "mae katniss")
confere("cena: pedaço de palavra não conta", (cena("Primavera e primos.", 1)), "")
confere("cena: minúscula não é nome próprio", (cena("a prim do verbo", 1)), "")
local _, c_lugar = cena("Voltou ao Distrito 12.", 1)
confere("cena: lugar vai para onde", c_lugar.onde[1].id, "d12")
local _, c_novo = cena("Cinna e Prim.", 1, { { nome = "Cinna" }, { nome = "Prim" } })
confere("cena: nome sem ficha", #c_novo.sem_ficha == 1 and c_novo.sem_ficha[1].nome, "Cinna")
confere("presentes na ordem", Citados.presentes("Vi Ana, e João.", { { nome = "João" }, { nome = "Ana" }, { nome = "Rui" } })[1].nome, "Ana")
confere("em palavras", Citados.emPalavras("“Olá”, disse D. Ana…"), " Olá disse D Ana ")

-- Até onde leu.
local meio = { fragmento = 2, palavra = 50 }
confere("no meio do último bloco", Memoria.blocoLido(m, meio, false), 1)
confere("na última página do livro", Memoria.blocoLido(m, meio, true), 2)
confere("posição desconhecida na última página", Memoria.blocoLido(m, nil, true), 0)

-- Arquivo.
confere("lista vazia", Memoria.listasVazias('{"apelidos":{},"x":{}}'), '{"apelidos":[],"x":{}}')
confere("lista vazia dentro de texto fica", Memoria.listasVazias([[{"t":"\\"apelidos\\":{}"}]]), [[{"t":"\\"apelidos\\":{}"}]])
confere("grava", Memoria.gravar(ARQUIVO, m), true)
confere("grava por cima", Memoria.gravar(ARQUIVO, m), true)
local lida, motivo = Memoria.ler(ARQUIVO)
confere("lê sem erro", motivo, nil)
confere("lê o mesmo", lida and Memoria.procurar(lida, "Capitu", 2)[1].ficha.quem_e_ate_aqui, "A vizinha.")
confere("lê lista vazia", lida and #Memoria.porId(lida, "matacavalos").apelidos, 0)
confere("lê acentos", lida and lida.blocos[1].fios_soltos[1], "a promessa")
confere("não sobra provisório", io.open(ARQUIVO .. ".novo"), nil)
confere("não existe", select(2, Memoria.ler(ARQUIVO .. ".nada")), "nao_existe")
local f = io.open(ARQUIVO, "wb")
f:write('{"formato": 1, "blocos": [')
f:close()
confere("arquivo cortado", (Memoria.ler(ARQUIVO)), nil)
local ruim = Memoria.nova()
ruim.formato = 2
confere("formato novo é recusado", Memoria.problema(ruim), "formato")
confere("não grava memória torta", Memoria.gravar(ARQUIVO .. ".x", ruim), nil)
ruim = Memoria.nova()
ruim.blocos = { bloco(2) }
confere("bloco faltando", Memoria.problema(ruim), "bloco 1")
ruim.blocos = { bloco(1), bloco(2) }
ruim.blocos[2].inicio.fragmento = 1
confere("bloco fora de ordem", Memoria.problema(ruim), "ordem do bloco 2")
os.remove(ARQUIVO)

return falhas
