-- Divide o livro em blocos: capítulos inteiros juntados até perto de ALVO palavras, e capítulos
-- longos cortados em fim de parágrafo. A memória é gerada bloco a bloco.
local Posicao = require("fuxico/posicao")

local ok_utf8proc, Utf8Proc = pcall(require, "ffi/utf8proc")
local minusculo = ok_utf8proc and function(s) return Utf8Proc.lowercase(s) end or string.lower

local Blocos = {
    ALVO = 2000,
    MAXIMO = 3000, -- acima disso, o capítulo vira mais de um bloco
    MINIMO = 500,  -- sobras menores que isso se juntam ao vizinho
    PONTA = 0.1,   -- parte do livro, em cada ponta, em que se procuram os extras
}

-- Partes que não são a história, sem espaços (há livros que escrevem "C R É D I T O S").
local EXTRAS = {}
for titulo in ([[
    capa quartacapa rosto frontis folhaderosto páginadetítulo créditos créditosdasilustrações
    dedicatória epígrafe copyright agradecimento agradecimentos oautor aautora autor autora sobreoautor sobreaautora
    sobreosautores notadoautor notadaautora notas extras colofão mídiassociais informações
    leiatambém saibamais
]]):gmatch("%S+") do
    EXTRAS[titulo] = true
end
-- Começos de título ou da primeira linha de uma página.
local COMECOS_DE_EXTRA = {
    "copyright©", "cip-brasil", "dadosinternacionaisdecataloga", "conheçaoutr", "conheçaoslivros",
    "conheçaosclássicos", "conheçaumdos", "conheçaalgunsdestaques", "leiaumtrecho", "leiatambém",
    "saibamais,", "informaçõessobre", "parasabermaissobreostítulos", "sobreaeditora",
    "sobreaarqueiro",
}

local function inicioDoFragmento(n)
    return "/body/DocFragment[" .. n .. "]/body.0"
end

local function raizUnica()
    return "/body/DocFragment/body.0"
end

-- Fim do último fragmento: o maior número que o KOReader aceita depois de "body.".
local function fimDoCorpo(documento, inicio)
    local base = inicio:gsub("%.0$", ".")
    local function existe(k)
        return documento:isXPointerInDocument(base .. k)
    end
    local baixo, alto = 0, 1
    while alto < 1000000 and existe(alto) do
        baixo, alto = alto, alto * 2
    end
    while alto - baixo > 1 do
        local meio = math.floor((baixo + alto) / 2)
        if existe(meio) then
            baixo = meio
        else
            alto = meio
        end
    end
    return base .. baixo
end

local function inicioDe(documento, n)
    local inicio = inicioDoFragmento(n)
    if documento:isXPointerInDocument(inicio) then
        return inicio
    end
    return n == 1 and documento:isXPointerInDocument(raizUnica()) and raizUnica() or nil
end

function Blocos.temFragmento(documento, n)
    return inicioDe(documento, n) ~= nil
end

-- Texto de um fragmento só, ou nil se ele não existe.
function Blocos.textoDoFragmento(documento, n)
    local inicio = inicioDe(documento, n)
    if not inicio then
        return nil
    end
    local fim = inicioDe(documento, n + 1) or fimDoCorpo(documento, inicio)
    -- Com início e fim iguais, o KOReader devolve texto que não está entre eles.
    local tem = (documento:compareXPointers(inicio, fim) or 0) > 0
    return tem and documento:getTextFromXPointers(inicio, fim) or ""
end

-- Textos dos fragmentos, na ordem, ou nil se o livro não tem fragmentos.
function Blocos.textos(documento)
    local textos = {}
    while Blocos.temFragmento(documento, #textos + 1) do
        table.insert(textos, Blocos.textoDoFragmento(documento, #textos + 1))
    end
    return #textos > 0 and textos or nil
end

-- Começo de cada capítulo do sumário, em ordem: { titulo, fragmento, palavra }.
function Blocos.capitulos(documento)
    local capitulos = {}
    local anterior, xp_anterior
    for _, item in ipairs(documento:getToc() or {}) do
        local xp = item.xpointer
        local posicao
        -- No mesmo fragmento, conta só do capítulo anterior até aqui. Desde o começo, um livro
        -- inteiro num fragmento só seria relido uma vez por capítulo.
        if anterior and anterior.palavra > 0 and Posicao.fragmento(xp) == anterior.fragmento
                and documento:compareXPointers(xp_anterior, xp) == 1 then
            local texto = documento:getTextFromXPointers(xp_anterior, xp)
            posicao = texto and {
                fragmento = anterior.fragmento,
                palavra = anterior.palavra + Posicao.contarPalavras(texto),
            }
        else
            posicao = Posicao.de(documento, xp)
        end
        if posicao then
            anterior, xp_anterior = posicao, xp
            table.insert(capitulos, {
                titulo = item.title or "",
                fragmento = posicao.fragmento,
                palavra = posicao.palavra,
                ordem = #capitulos,
            })
        end
    end
    table.sort(capitulos, function(a, b)
        local c = Posicao.comparar(a, b)
        if c == 0 then
            return a.ordem < b.ordem
        end
        return c < 0
    end)
    return capitulos
end

local function chave(texto)
    return (texto:gsub("\194\160", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):lower())
end

-- Uma página de sumário entrega os títulos dos capítulos seguintes à IA. Suas palavras contam
-- para a posição, mas o texto não entra em bloco nenhum.
local function ehSumario(linhas, titulos)
    local achadas = 0
    for _, linha in ipairs(linhas) do
        if titulos[chave(linha)] then
            achadas = achadas + 1
        end
    end
    return #linhas >= 5 and achadas / #linhas >= 0.6
end

local function ehExtra(titulo)
    local s = minusculo(titulo):gsub("\194\160", ""):gsub("%s+", "")
    if EXTRAS[s] then
        return true
    end
    for _, comeco in ipairs(COMECOS_DE_EXTRA) do
        if s:sub(1, #comeco) == comeco then
            return true
        end
    end
    return false
end

-- Tira os extras das pontas. No começo, só a parte com título de extra, até o fim do fragmento
-- dela ou o próximo capítulo. No fim, tudo depois do primeiro extra, porque a amostra do próximo
-- livro também tem "Prólogo" e "Capítulo 1". No meio do livro, nada.
local function tirarExtras(paragrafos, capitulos)
    local total = 0
    for _, p in ipairs(paragrafos) do
        total = total + p.palavras
    end
    local partes = {}
    local antes = 0
    local proximo = 1
    local ultimo
    for i, p in ipairs(paragrafos) do
        local abre = p.fragmento ~= ultimo
        local extra = abre and ehExtra(p.texto)
        while capitulos[proximo] and Posicao.comparar(capitulos[proximo],
                { fragmento = p.fragmento, palavra = p.inicio }) <= 0 do
            -- Um capítulo de um fragmento sem texto não fala deste parágrafo.
            if capitulos[proximo].fragmento == p.fragmento then
                abre = true
                extra = extra or ehExtra(capitulos[proximo].titulo)
            end
            proximo = proximo + 1
        end
        if abre then
            table.insert(partes, { de = i, antes = antes, extra = extra })
        end
        ultimo = p.fragmento
        antes = antes + p.palavras
    end
    local no_fim = false
    for n, parte in ipairs(partes) do
        no_fim = no_fim or (parte.extra and parte.antes >= total * (1 - Blocos.PONTA))
        if no_fim or (parte.extra and parte.antes <= total * Blocos.PONTA) then
            local ate = partes[n + 1] and partes[n + 1].de - 1 or #paragrafos
            for i = parte.de, ate do
                paragrafos[i].fora = true
                paragrafos[i].palavras = 0
            end
        end
    end
end

-- Parágrafos do livro: { texto, fragmento, inicio, fim, palavras, fora }, com inicio e fim em
-- palavras desde o começo do fragmento. Os que estão fora (sumário e extras) contam para a
-- posição, mas não vão para a IA.
function Blocos.paragrafos(textos, capitulos)
    local titulos = {}
    for _, capitulo in ipairs(capitulos) do
        if chave(capitulo.titulo) ~= "" then
            titulos[chave(capitulo.titulo)] = true
        end
    end
    local paragrafos = {}
    for fragmento, texto in ipairs(textos) do
        local linhas = {}
        for linha in texto:gmatch("[^\n]+") do
            if Posicao.contarPalavras(linha) > 0 then
                table.insert(linhas, linha)
            end
        end
        local sumario = ehSumario(linhas, titulos)
        local conta = 0
        for _, linha in ipairs(linhas) do
            local n = Posicao.contarPalavras(linha)
            table.insert(paragrafos, {
                texto = linha,
                fragmento = fragmento,
                inicio = conta,
                fim = conta + n,
                palavras = sumario and 0 or n,
                fora = sumario,
            })
            conta = conta + n
        end
    end
    tirarExtras(paragrafos, capitulos)
    return paragrafos
end

-- Trechos seguidos de um mesmo capítulo: { de, ate, palavras, titulo }, índices de parágrafos.
local function trechos(paragrafos, capitulos)
    -- Sem sumário, cada fragmento vale como um capítulo.
    if #capitulos == 0 then
        capitulos = {}
        local ultimo
        for _, p in ipairs(paragrafos) do
            if p.fragmento ~= ultimo then
                table.insert(capitulos, { titulo = "", fragmento = p.fragmento, palavra = 0 })
                ultimo = p.fragmento
            end
        end
    end
    local lista = {}
    local atual
    local proximo = 1
    for i, p in ipairs(paragrafos) do
        local titulo
        while capitulos[proximo] and Posicao.comparar(capitulos[proximo],
                { fragmento = p.fragmento, palavra = p.inicio }) <= 0 do
            titulo = capitulos[proximo].titulo
            proximo = proximo + 1
        end
        if titulo or not atual then
            atual = { de = i, ate = i, palavras = 0, titulo = titulo or "" }
            table.insert(lista, atual)
        end
        atual.ate = i
        atual.palavras = atual.palavras + p.palavras
    end
    return lista
end

-- Corta um trecho longo em partes parecidas, sempre em fim de parágrafo.
local function cortar(trecho, paragrafos)
    if trecho.palavras <= Blocos.MAXIMO then
        return { trecho }
    end
    local quantas = math.max(2, math.floor(trecho.palavras / Blocos.ALVO + 0.5))
    local partes = {}
    local soma = 0
    local parte = { de = trecho.de, ate = trecho.de, palavras = 0, titulo = trecho.titulo }
    for i = trecho.de, trecho.ate do
        local n = paragrafos[i].palavras
        parte.ate = i
        parte.palavras = parte.palavras + n
        soma = soma + n
        if #partes < quantas - 1 and i < trecho.ate and soma >= trecho.palavras * (#partes + 1) / quantas then
            table.insert(partes, parte)
            parte = { de = i + 1, ate = i + 1, palavras = 0, titulo = trecho.titulo }
        end
    end
    table.insert(partes, parte)
    return partes
end

local function juntar(bloco, parte)
    bloco = bloco or { de = parte.de, palavras = 0, primeiro = "", ultimo = "" }
    bloco.ate = parte.ate
    bloco.palavras = bloco.palavras + parte.palavras
    -- Capa, sumário e extras não dão nome ao bloco.
    if parte.palavras > 0 and parte.titulo ~= "" then
        if bloco.primeiro == "" then
            bloco.primeiro = parte.titulo
        end
        bloco.ultimo = parte.titulo
    end
    return bloco
end

-- Blocos no formato do memoria.json (bloco, inicio, fim, capitulos), mais de/ate (parágrafos) e
-- palavras, que só servem para montar o pedido à IA.
function Blocos.dividir(paragrafos, capitulos)
    local soltos = {}
    local atual
    local function fechar()
        if atual then
            table.insert(soltos, atual)
            atual = nil
        end
    end
    for _, trecho in ipairs(trechos(paragrafos, capitulos)) do
        for _, parte in ipairs(cortar(trecho, paragrafos)) do
            if atual and atual.palavras >= Blocos.MINIMO
                    and atual.palavras + parte.palavras > Blocos.MAXIMO then
                fechar()
            end
            atual = juntar(atual, parte)
            if atual.palavras >= Blocos.ALVO then
                fechar()
            end
        end
    end
    if atual and atual.palavras < Blocos.MINIMO and #soltos > 0 then
        local anterior = soltos[#soltos]
        anterior.ate = atual.ate
        anterior.palavras = anterior.palavras + atual.palavras
        if atual.ultimo ~= "" then
            anterior.ultimo = atual.ultimo
        end
        atual = nil
    end
    if atual and atual.palavras > 0 then
        fechar()
    end
    -- O último bloco acaba onde a história acaba, para contar como lido ao chegar nos extras.
    local final = soltos[#soltos]
    while final and paragrafos[final.ate].fora do
        final.ate = final.ate - 1
    end

    local blocos = {}
    for n, b in ipairs(soltos) do
        local p, u = paragrafos[b.de], paragrafos[b.ate]
        blocos[n] = {
            bloco = n,
            inicio = { fragmento = p.fragmento, palavra = p.inicio },
            fim = { fragmento = u.fragmento, palavra = u.fim },
            capitulos = { b.primeiro, b.ultimo },
            palavras = b.palavras,
            de = b.de,
            ate = b.ate,
        }
    end
    return blocos
end

-- Texto de um bloco para mandar à IA, um parágrafo por linha sem sumário nem extras.
function Blocos.texto(paragrafos, bloco)
    local linhas = {}
    for i = bloco.de, bloco.ate do
        if not paragrafos[i].fora then
            table.insert(linhas, paragrafos[i].texto)
        end
    end
    return table.concat(linhas, "\n")
end

-- Divide o livro aberto. Devolve blocos e parágrafos, ou nil se o livro não tem fragmentos.
-- Lê o livro inteiro: rodar em segundo plano.
function Blocos.doLivro(documento)
    local textos = Blocos.textos(documento)
    if not textos then
        return nil
    end
    local capitulos = Blocos.capitulos(documento)
    local paragrafos = Blocos.paragrafos(textos, capitulos)
    return Blocos.dividir(paragrafos, capitulos), paragrafos
end

return Blocos
