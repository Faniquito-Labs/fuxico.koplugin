-- Gera a memória de um livro no PC, bloco a bloco, com quem escreve a resposta de fora (uma IA
-- numa conversa, por exemplo). Usa o motor e o LuaJIT do KOReader para Linux, então o texto, as
-- posições e os blocos são os mesmos do Kindle. Rodar de dentro da pasta do KOReader:
--
--   ./luajit gerar.lua <repositório> preparar <pasta> <livro.epub> <título> <autor> <serviço> <modelo>
--   ./luajit gerar.lua <repositório> impressoes <pasta> <livro.epub>   (memória feita sem elas)
--   ./luajit gerar.lua <repositório> instrucoes <pasta>
--   ./luajit gerar.lua <repositório> pedido <pasta>
--   ./luajit gerar.lua <repositório> resposta <pasta> <resposta.json>
--
-- `pedido` mostra o pedido do próximo bloco. `resposta` confere; na primeira vez que houver
-- problema, mostra o pedido de correção e sai com 3; na segunda, limpa e incorpora. A pasta fica
-- com livro.json (os blocos), memoria.json (o resultado) e respostas/ (o que veio).
require("setupkoenv")
local raiz, comando, pasta = arg[1], arg[2], arg[3]
package.path = raiz .. "/?.lua;" .. package.path
local json = require("json")
-- util e ffi/util do KOReader carregam a tela inteira; aqui basta isto.
package.preload["util"] = function() return { makePath = function() return true end } end
package.preload["ffi/util"] = function() return { fsyncOpenedFile = function() end } end
local Blocos = require("fuxico/blocos")
local Checagem = require("fuxico/checagem")
local Impressao = require("fuxico/impressao")
local Memoria = require("fuxico/memoria")
local Pedido = require("fuxico/pedido")
local Prompt = require("fuxico/prompt")

local function ler(caminho)
    local f = assert(io.open(caminho, "rb"))
    local t = f:read("*a")
    f:close()
    return t
end

local function gravar(caminho, conteudo)
    local f = assert(io.open(caminho, "wb"))
    f:write(conteudo)
    f:close()
end

local function existe(caminho)
    local f = io.open(caminho, "rb")
    if f then f:close() end
    return f ~= nil
end

local function sair(codigo)
    io.stdout:flush()
    os.exit(codigo, false) -- sem fechar o crengine, que reclama
end

local function abrir(livro)
    local cre = require("libs/libkoreader-cre")
    cre.initCache("/tmp/fuxico-cre", 64 * 1024 * 1024, true, 40)
    cre.initHyphDict("./data/hyph/")
    for fonte in io.popen("find ./fonts/noto -name '*.ttf'"):lines() do
        pcall(cre.registerFont, fonte)
    end
    local documento = cre.newDocView(600, 800, 1)
    documento:readDefaults()
    documento:setIntProperty("crengine.render.requested_dom_version", cre.getLatestDomVersion())
    assert(documento:loadDocument(livro, false), "não abriu o livro")
    documento:setStyleSheet("./data/epub.css", "")
    documento:renderDocument()
    return documento
end

local function marcar(livro, documento)
    for campo, valor in pairs(Impressao.doLivro(Blocos.textos(documento))) do
        livro[campo] = valor
    end
    return livro
end

if comando == "impressoes" then
    local m = assert(Memoria.ler(pasta .. "/memoria.json"))
    marcar(m.livro, abrir(arg[4]))
    assert(Memoria.gravar(pasta .. "/memoria.json", m))
    print(#m.livro.impressoes .. " impressões")
    sair(0)
end

if comando == "preparar" then
    assert(not existe(pasta .. "/memoria.json"), "a pasta já tem uma memória")
    local documento = abrir(arg[4])
    local blocos, paragrafos = Blocos.doLivro(documento)
    assert(blocos, "o livro não tem fragmentos")
    for _, b in ipairs(blocos) do
        b.texto = Blocos.texto(paragrafos, b)
    end
    gravar(pasta .. "/livro.json", json.encode(blocos))
    assert(Memoria.gravar(pasta .. "/memoria.json", Memoria.nova(
        marcar({ titulo = arg[5], autor = arg[6], idioma = "pt-BR" }, documento),
        { modo = "pc", servico = arg[7], modelo = arg[8], prompt = Prompt.versao, data = os.date("%Y-%m-%d") })))
    print(#blocos .. " blocos")
    sair(0)
end

if comando == "instrucoes" then
    print(Prompt.instrucoes)
    sair(0)
end

local blocos = json.decode(ler(pasta .. "/livro.json"))
local memoria = assert(Memoria.ler(pasta .. "/memoria.json"))
local n = #memoria.blocos + 1
if not blocos[n] then
    print("o livro já está todo na memória")
    sair(0)
end

if comando == "pedido" then
    print(Pedido.montar(memoria, blocos[n], #blocos, blocos[n].texto))
elseif comando == "resposta" then
    local textos = {}
    for i, b in ipairs(blocos) do
        textos[i] = b.texto
    end
    local checagem = Checagem.nova(textos)
    local ok, r = pcall(json.decode, ler(arg[4]))
    if not ok or type(r) ~= "table" then
        print("a resposta não é um objeto JSON")
        sair(3)
    end
    local guardada = string.format("%s/respostas/bloco-%03d", pasta, n)
    os.execute("mkdir -p '" .. pasta .. "/respostas'")
    local segunda = existe(guardada .. "-original.json")
    local problemas = checagem:problemas(n, r, memoria)
    if #problemas > 0 and not segunda then
        gravar(guardada .. "-original.json", ler(arg[4]))
        print(Pedido.correcao(problemas))
        sair(3)
    end
    gravar(guardada .. ".json", ler(arg[4]))
    for _, p in ipairs(problemas) do
        print("ficou: " .. p.campo .. " " .. p.problema)
    end
    local conta = Checagem.contar(problemas)
    if #problemas > 0 then
        r = checagem:limpar(n, r, memoria)
    end
    assert(Memoria.incorporar(memoria, blocos[n], r, {
        spoiler_nome = conta.spoiler_nome, limites = conta.limites, refeito = segunda,
    }))
    assert(Memoria.gravar(pasta .. "/memoria.json", memoria))
    print(string.format("bloco %d de %d incorporado, %d personagens", n, #blocos, #memoria.personagens))
else
    error("comando desconhecido: " .. tostring(comando))
end
sair(0)
