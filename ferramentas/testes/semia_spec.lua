local Semia = require("fuxico/semia")

local falhas = {}
local function confere(descricao, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %s, veio %s", descricao, tostring(esperado), tostring(obtido)))
    end
end

for texto, esperado in pairs({
    ["Capitu"] = true,
    ["capitu"] = false,
    ["Então"] = false,
    ["Ele"] = false,
    ["Senhor"] = false,
    ["Eu"] = false,
    ["José Dias"] = true,
    ["Rio de Janeiro"] = true,
    ["Ezequiel de Sousa Escobar"] = true,
    ["de Janeiro"] = false,
    ["Rio de"] = false,
    ["Ângela"] = true,
    ["Élio"] = true,
    ["\226\128\156Capitu,\226\128\157"] = true,
    ["Matacavalos."] = true,
    ["cerca"] = false,
    ["Dom Casmurro"] = true,
    ["Quando ela chegou ao fim da rua"] = false,
}) do
    confere("pareceNome(" .. texto .. ")", Semia.pareceNome(texto), esperado)
end

confere("limpar com aspas", Semia.limpar("\226\128\156Capitu,\226\128\157"), "Capitu")
confere("chave ignora maiúsculas", Semia.chave("“Com,”"), Semia.chave("com"))
confere("limpar com ponto", Semia.limpar("  Capitu. "), "Capitu")
confere("limpar com travessão", Semia.limpar("\226\128\148 José Dias"), "José Dias")

confere("inicioDeFrase vazio", Semia.inicioDeFrase(""), true)
confere("inicioDeFrase ponto", Semia.inicioDeFrase("e riu. "), true)
confere("inicioDeFrase travessão", Semia.inicioDeFrase("disse \226\128\148 "), true)
confere("inicioDeFrase meio", Semia.inicioDeFrase("a filha do vizinho, a "), false)

confere("cortarAntes com ponto", Semia.cortarAntes("Ele saiu. Depois viu a "), "Depois viu a")
confere("cortarAntes sem ponto", Semia.cortarAntes("a filha do vizinho, a"), "\226\128\166a filha do vizinho, a")
confere("cortarDepois com ponto", Semia.cortarDepois(" riu e voltou. Depois saiu"), "riu e voltou.")
confere("cortarDepois sem ponto", Semia.cortarDepois(" riu e voltou"), "riu e voltou\226\128\166")
confere("cortarAntes com título de capítulo", Semia.cortarAntes("Capítulo 8\nA visita de "), "A visita de")
confere("cortarAntes com título e frase anterior", Semia.cortarAntes("Capítulo 8\nEle chegou. A visita de "), "A visita de")
confere("cortarDepois com quebra", Semia.cortarDepois(" trouxe notícias\nCapítulo 9"), "trouxe notícias")

confere("ehTodaMaiuscula CAPITU", Semia.ehTodaMaiuscula("CAPITU"), true)
confere("ehTodaMaiuscula Capitu", Semia.ehTodaMaiuscula("Capitu"), false)
confere("ehTodaMaiuscula ÂNGELA", Semia.ehTodaMaiuscula("ÂNGELA"), true)

local contexto = {
    comparar = function(a, b)
        a, b = tonumber(a), tonumber(b)
        if a == b then return 0 end
        return b > a and 1 or -1
    end,
    pagina = function(xp) return tonumber(xp) * 10 end,
    capitulo = function(xp) return "Cap. " .. xp end,
    pagina_atual = 30,
    total_paginas = 101,
}
local function ocorrencia(xp, antes, texto, depois)
    return { start = xp, ["end"] = xp, prev_text = antes, matched_text = texto, next_text = depois }
end

local nome = Semia.montar(contexto, "Capitu", {
    ocorrencia("1", "Era uma vez. ", "Capitu", " riu."),
    ocorrencia("2", "a filha do vizinho, a", "Capitu", ", e isso."),
    ocorrencia("3", "olhou para", "Capitu", " sem dizer nada."),
    ocorrencia("4", "depois", "Capitu", " saiu."),
}, "3")
confere("montar total até o corte", nome.total, 3)
confere("montar atual", nome.atual, 3)
confere("montar anterior", nome.anterior and nome.anterior.xp, "2")
confere("montar primeira", nome.primeira and nome.primeira.xp, "1")
confere("montar parece nome", nome.parece_nome, true)
confere("capítulo só quando pedido", nome.primeira.capitulo, nil)
confere("montar capítulo", Semia.capitulo(nome, nome.primeira), "Cap. 1")
confere("montar frase antes", nome.mencoes[2].antes, "\226\128\166a filha do vizinho, a")
confere("montar frase depois", nome.mencoes[2].depois, ", e isso.")

local comum = Semia.montar(contexto, "Cerca", {
    ocorrencia("1", "Fim. ", "Cerca", " de dez."),
    ocorrencia("2", "voltou à", "cerca", " do quintal."),
    ocorrencia("3", "pulou a", "cerca", " outra vez."),
}, "3")
confere("palavra comum não parece nome", comum.parece_nome, false)

local titulo = Semia.montar(contexto, "Capitu", {
    ocorrencia("1", "olhou para", "CAPITU", ""),
    ocorrencia("2", "viu", "Capitu", " rir."),
}, "2")
confere("título em maiúsculas não conta", titulo.meio, 1)

local function pedaco(xp, prefixo, texto, sufixo)
    local r = ocorrencia(xp, "e ", texto, " depois.")
    r.matched_word_prefix, r.matched_word_suffix = prefixo, sufixo
    return r
end
local com = Semia.montar(contexto, "Com", {
    pedaco("1", "", "Com", ""),
    pedaco("2", "", "com", "pleta"),
    pedaco("3", "", "Com", "o"),
    pedaco("4", "re", "com", "endou"),
    pedaco("5", "a", "com", "panhado"),
}, "5")
confere("só a palavra inteira conta", com.total, 1)
confere("palavra inteira vira o trecho", com.mencoes[1].trecho, "Com")
local ana = Semia.montar(contexto, "Ana", {
    pedaco("1", "Mari", "ana", ""),
    pedaco("2", "", "Ana", ""),
}, "2")
confere("nome dentro de outro nome não conta", ana.total, 1)
confere("nome dentro de outro nome não vira a primeira", ana.primeira.xp, "2")

-- "Agradeço" só em começo de frase até aqui, mas em minúscula mais adiante no livro.
local verbo = Semia.montar(contexto, "Agradeço", {
    ocorrencia("1", "— ", "Agradeço", " muito."),
    ocorrencia("2", "Fim. ", "Agradeço", " a todos."),
    ocorrencia("3", "eu lhe", "agradeço", " a visita."),
    ocorrencia("4", "ela", "agradeço", " depois."),
}, "2")
confere("regra olha o livro inteiro", verbo.parece_nome, false)
confere("menções continuam só até aqui", verbo.total, 2)

-- "Agradeço" só em começo de frase no livro inteiro: decide a lista de palavras comuns.
local so_inicio = Semia.montar(contexto, "Agradeço", {
    ocorrencia("1", "— ", "Agradeço", " muito."),
    ocorrencia("2", "Fim. ", "Agradeço", " a todos."),
}, "2")
confere("palavra comum sem pistas no livro", so_inicio.parece_nome, false)
local nome_so_inicio = Semia.montar(contexto, "Katniss", {
    ocorrencia("1", "Fim. ", "Katniss", " saiu."),
}, "1")
confere("nome sem pistas no livro continua nome", nome_so_inicio.parece_nome, true)
confere("ehComum agradeço", Semia.ehComum("Agradeço"), true)
confere("ehComum Rosa fica de fora", Semia.ehComum("Rosa"), false)
confere("ehComum nome composto nunca", Semia.ehComum("José Dias"), false)

confere("posicao início", Semia.posicao({ total_paginas = 101 }, 1), 0)
confere("posicao fim", Semia.posicao({ total_paginas = 101 }, 101), 1)
confere("posicao meio", Semia.posicao({ total_paginas = 101 }, 51), 0.5)

return falhas
