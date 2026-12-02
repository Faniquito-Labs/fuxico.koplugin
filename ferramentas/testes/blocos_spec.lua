local Blocos = require("fuxico/blocos")

local falhas = {}
local function confere(descricao, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %s, veio %s", descricao, tostring(esperado), tostring(obtido)))
    end
end

-- Texto com tantos parágrafos de cem palavras.
local function centenas(n)
    local linha = string.rep("palavra ", 100)
    local linhas = {}
    for i = 1, n do
        linhas[i] = linha
    end
    return table.concat(linhas, "\n")
end
local function livro(tamanhos, sem_sumario)
    local textos, capitulos = {}, {}
    for i, n in ipairs(tamanhos) do
        textos[i] = centenas(n)
        if not sem_sumario then
            capitulos[i] = { titulo = "Cap " .. i, fragmento = i, palavra = 0 }
        end
    end
    local paragrafos = Blocos.paragrafos(textos, capitulos)
    return Blocos.dividir(paragrafos, capitulos), paragrafos
end
local function desenho(blocos)
    local partes = {}
    for i, b in ipairs(blocos) do
        partes[i] = string.format("%d:%d-%d:%d", b.inicio.fragmento, b.inicio.palavra, b.fim.fragmento, b.fim.palavra)
    end
    return table.concat(partes, " ")
end

confere("junta capítulos curtos", desenho(livro{ 10, 10, 10, 10 }), "1:0-2:1000 3:0-4:1000")
confere("não passa do máximo", desenho(livro{ 15, 18, 20 }), "1:0-1:1500 2:0-2:1800 3:0-3:2000")
confere("corta capítulo longo em parágrafo", desenho(livro{ 60 }), "1:0-1:2000 1:2000-1:4000 1:4000-1:6000")
confere("capítulo até o máximo fica inteiro", desenho(livro{ 30 }), "1:0-1:3000")
confere("sobra pequena se junta ao anterior", desenho(livro{ 20, 2 }), "1:0-2:200")
confere("livro curto é um bloco", desenho(livro{ 2 }), "1:0-1:200")
confere("livro vazio não tem blocos", desenho(livro{}), "")
confere("sem sumário, vale o fragmento", desenho(livro({ 10, 10, 10 }, true)), "1:0-2:1000 3:0-3:1000")

local blocos = livro{ 10, 10, 10, 10 }
confere("numera", blocos[2].bloco, 2)
confere("primeiro capítulo", blocos[2].capitulos[1], "Cap 3")
confere("último capítulo", blocos[2].capitulos[2], "Cap 4")

-- Dois capítulos no mesmo fragmento.
local textos = { centenas(40) }
local capitulos = {
    { titulo = "A", fragmento = 1, palavra = 0 },
    { titulo = "B", fragmento = 1, palavra = 2200 },
}
local no_mesmo = Blocos.dividir(Blocos.paragrafos(textos, capitulos), capitulos)
confere("capítulo no meio do fragmento", desenho(no_mesmo), "1:0-1:2200 1:2200-1:4000")

-- Página de sumário: conta para a posição, mas não vai para a IA.
capitulos = {}
local linhas = { "Sumário" }
for i = 1, 6 do
    capitulos[i] = { titulo = "A morte de  Fulano " .. i, fragmento = 2, palavra = 0 }
    linhas[#linhas + 1] = "a morte de Fulano " .. i
end
local paragrafos = Blocos.paragrafos({ table.concat(linhas, "\n"), centenas(3) }, capitulos)
local com_sumario = Blocos.dividir(paragrafos, capitulos)
confere("sumário fora do texto", Blocos.texto(paragrafos, com_sumario[1]):find("Fulano"), nil)
confere("sumário não pesa", com_sumario[1].palavras, 300)
confere("sumário conta na posição", desenho(com_sumario), "1:0-2:300")
confere("texto do bloco", Blocos.texto(paragrafos, com_sumario[1]), centenas(3))

-- Extras das pontas.
local function comExtras(lista)
    local ts, cs = {}, {}
    for i, par in ipairs(lista) do
        ts[i] = par[2]
        cs[i] = { titulo = par[1], fragmento = i, palavra = 0 }
    end
    local ps = Blocos.paragrafos(ts, cs)
    return Blocos.dividir(ps, cs), ps
end
local extras, ps = comExtras{
    { "Créditos", "a editora agradece" },
    { "Capítulo 1", centenas(20) },
    { "Agradecimentos", centenas(1) .. "\nmeio" },
    { "Capítulo 2", centenas(20) },
    { "C R É D I T O S", "fim créditos" },
    { "Prólogo", "amostra do próximo livro" },
}
confere("extras: blocos", #extras, 2)
confere("extras: do começo fora do texto", Blocos.texto(ps, extras[1]):find("editora"), nil)
confere("extras: no meio do livro fica", Blocos.texto(ps, extras[2]):find("meio") ~= nil, true)
confere("extras: depois do primeiro do fim, tudo fora", Blocos.texto(ps, extras[2]):find("amostra"), nil)
confere("extras: último bloco acaba com a história", desenho{ extras[2] }, "3:0-4:2000")
confere("extras: não dão nome ao bloco", extras[1].capitulos[1], "Capítulo 1")
local sem_titulo, ps2 = comExtras{
    { "Capítulo 1", centenas(20) },
    { "", "CONHEÇA UM DOS MAIORES FENÔMENOS\nda editora" },
}
confere("extras: pela primeira linha", Blocos.texto(ps2, sem_titulo[1]):find("editora"), nil)
confere("extras: livro só de extras não tem blocos", #comExtras{ { "Créditos", "a b c" } }, 0)

-- Impressões.
local Impressao = require("fuxico/impressao")
local function doc(ts)
    return {
        isXPointerInDocument = function(_, xp)
            local f, k = xp:match("^/body/DocFragment%[(%d+)%]/body%.(%d+)$")
            return f ~= nil and tonumber(f) <= #ts and tonumber(k) <= 1
        end,
        compareXPointers = function(_, a, b) return a == b and 0 or 1 end,
        getTextFromXPointers = function(_, a) return ts[tonumber(a:match("%[(%d+)%]"))] end,
    }
end
local paginas = {}
for i = 1, 9 do
    paginas[i] = string.rep("palavra ", 60) .. ""
    paginas[i] = ("capítulo " .. string.char(96 + i)) .. " " .. paginas[i]
end
paginas[4] = "curto"
local marcas = Impressao.doLivro(paginas)
confere("impressão: fragmento curto fica fora", #marcas.impressoes, 8)
confere("impressão: tamanho", #marcas.impressoes[1].hash, 8)
confere("impressão: chave", #marcas.chave, 16)
confere("impressão: mesmo livro", Impressao.confere(doc(paginas), marcas), true)
confere("impressão: ignora maiúscula e pontuação", Impressao.doTexto(paginas[1]:upper() .. "!"), Impressao.doTexto(paginas[1]))
local outra = { unpack(paginas) }
outra[9] = "outra tradução " .. paginas[9]
confere("impressão: outra edição", Impressao.confere(doc(outra), marcas), false)
outra = { unpack(paginas) }
outra[10] = "a mais"
confere("impressão: fragmento a mais", Impressao.confere(doc(outra), marcas), false)
confere("impressão: sem impressões, não", Impressao.confere(doc(paginas), {}), false)

-- Documento de mentira: três fragmentos, o último com 5 filhos no corpo.
local pedidos = {}
local documento = {
    isXPointerInDocument = function(_, xp)
        local f, k = xp:match("^/body/DocFragment%[(%d+)%]/body%.(%d+)$")
        return f ~= nil and tonumber(f) <= 3 and tonumber(k) <= 5
    end,
    compareXPointers = function(_, a, b) return a == b and 0 or 1 end,
    getTextFromXPointers = function(_, a, b)
        table.insert(pedidos, a .. " " .. b)
        return "um dois"
    end,
    getToc = function()
        return {
            { title = "Dois", xpointer = "/body/DocFragment[3]/body.0" },
            { title = "Um", xpointer = "/body/DocFragment[1]/body.0" },
            { title = "Sem lugar", xpointer = nil },
        }
    end,
}
confere("um texto por fragmento", #Blocos.textos(documento), 3)
confere("fragmento vai até o seguinte", pedidos[1], "/body/DocFragment[1]/body.0 /body/DocFragment[2]/body.0")
confere("último vai até o fim do corpo", pedidos[3], "/body/DocFragment[3]/body.0 /body/DocFragment[3]/body.5")
local lidos = Blocos.capitulos({
    getToc = documento.getToc,
    isXPointerInDocument = documento.isXPointerInDocument,
    compareXPointers = documento.compareXPointers,
})
confere("capítulos em ordem", lidos[1].titulo, "Um")
confere("item sem lugar fica de fora", #lidos, 2)
confere("livro sem fragmentos", Blocos.doLivro({ isXPointerInDocument = function() return false end }), nil)

return falhas
