-- Confere a resposta da IA: nomes que ainda não apareceram no texto e limites de tamanho. É a
-- checagem do teste com Dom Casmurro (ferramentas/teste-dom-casmurro) trazida para o Kindle.
local Memoria = require("fuxico/memoria")
local Posicao = require("fuxico/posicao")
local Semia = require("fuxico/semia")

local ok_utf8proc, Utf8Proc = pcall(require, "ffi/utf8proc")
local minusculo = ok_utf8proc and function(s) return Utf8Proc.lowercase(s) end or string.lower

local Checagem = {
    RESUMO_ATE_AQUI = 150,
    RESUMO_DO_BLOCO = 50,
    FICHA = 30,
    FIOS = 3,
    FIO = 15,
    PESSOAS_PRESENTES = 10,
    LUGARES_PRESENTES = 3,
}

-- Letras com acento em UTF-8 (U+00E0 a U+00FF), pelo segundo byte.
local SEM_ACENTO = {}
for letra, bytes in pairs{
    a = { 160, 161, 162, 163, 164, 165 }, c = { 167 }, e = { 168, 169, 170, 171 },
    i = { 172, 173, 174, 175, 189, 191 }, n = { 177 }, o = { 178, 179, 180, 181, 182 },
    u = { 185, 186, 187, 188 },
} do
    for _, b in ipairs(bytes) do
        SEM_ACENTO["\195" .. string.char(b)] = letra
    end
end

-- Minúsculas, sem acento nem pontuação, e com a ortografia antiga aproximada da atual, para
-- "Escóbar" bater com "Escobar" e "Ezechiel" não atrapalhar. Uma palavra por espaço.
function Checagem.normalizar(texto)
    local s = minusculo(texto)
    s = s:gsub("\195[\128-\191]", SEM_ACENTO)
    s = s:gsub("[\204\205][\128-\191]", "") -- acentos soltos (Unicode decomposto)
    s = s:gsub("\194\173", ""):gsub("%-", "")
    s = s:gsub("ph", "f"):gsub("th", "t"):gsub("y", "i"):gsub("z", "s")
    s = s:gsub("([a-z])%1", "%1")
    return (s:gsub("[^a-z]+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- Guarda os textos dos blocos para as perguntas "já apareceu?". `textos[n]` é o do bloco n.
function Checagem.nova(textos)
    return setmetatable({ textos = textos, normais = {} }, { __index = Checagem })
end

function Checagem:_normal(n)
    if not self.normais[n] then
        self.normais[n] = " " .. Checagem.normalizar(self.textos[n]) .. " "
    end
    return self.normais[n]
end

function Checagem:_primeiroBloco(normal)
    for n = 1, #self.textos do
        if self:_normal(n):find(" " .. normal .. " ", 1, true) then
            return n
        end
    end
end

-- Bloco em que o nome aparece: inteiro ou, se não, quando a última das palavras dele aparece.
-- nil se nunca.
function Checagem:primeiroBloco(nome)
    local normal = Checagem.normalizar(nome)
    if normal == "" then
        return nil
    end
    local inteiro = self:_primeiroBloco(normal)
    if inteiro then
        return inteiro
    end
    local ultimo
    for palavra in normal:gmatch("%S+") do
        if #palavra > 2 then
            local n = self:_primeiroBloco(palavra)
            if not n then
                return nil
            end
            ultimo = math.max(ultimo or 0, n)
        end
    end
    return ultimo
end

-- O texto escreve a palavra com maiúscula no meio de uma frase, depois do bloco n?
function Checagem:_ehNomeDepois(palavra, n)
    for i = n + 1, #self.textos do
        local texto = self.textos[i]
        local a, b = texto:find(palavra, 1, true)
        while a do
            local antes = texto:sub(math.max(1, a - 40), a - 1)
            local inteira = not antes:match("[%w\128-\255]$") and not texto:sub(b + 1, b + 1):match("[%w\195]")
            if inteira and antes:match("[%w,]%s$") and not Semia.inicioDeFrase(antes) then
                return true
            end
            a, b = texto:find(palavra, b + 1, true)
        end
    end
    return false
end

local LIGACOES = { de = true, da = true, ["do"] = true, dos = true, das = true }

-- Só ASCII: em alguns sistemas o %p também pega bytes de letras com acento.
local function ehPontuacao(c)
    return c ~= "" and c:byte() < 128 and c:match("%p") ~= nil
end

-- Nomes citados num texto: palavras seguidas com maiúscula. Cada item diz se começa a frase, onde
-- a maiúscula não quer dizer nada.
function Checagem.nomes(texto)
    local nomes = {}
    local atual, ligacao
    local comeco = true
    local function fechar()
        if atual then
            table.insert(nomes, atual)
        end
        atual, ligacao = nil, nil
    end
    for pedaco in texto:gmatch("%S+") do
        local limpo = Semia.limpar(pedaco)
        local maiuscula = limpo ~= "" and Semia.ehMaiuscula(Semia.primeiroCaractere(limpo))
            and Semia.contarCaracteres(limpo) > 1
        local abre = ehPontuacao(pedaco:sub(1, 1))
        if abre then
            fechar()
        end
        if maiuscula then
            if atual then
                atual.nome = atual.nome .. (ligacao and " " .. ligacao or "") .. " " .. limpo
                ligacao = nil
            else
                atual = { nome = limpo, comeca_frase = comeco }
            end
        elseif atual and not ligacao and LIGACOES[limpo] then
            ligacao = limpo
        else
            fechar()
        end
        local fim = pedaco:sub(-1)
        if ehPontuacao(fim) then
            fechar()
        end
        comeco = pedaco:match("[%.!?]$") ~= nil or pedaco:match("[%.!?]\226\128\157$") ~= nil
    end
    fechar()
    return nomes
end

-- Nomes de um texto que só aparecem no livro depois do bloco n.
function Checagem:nomesDoFuturo(texto, n)
    local futuros = {}
    for _, achado in ipairs(Checagem.nomes(texto)) do
        local nome = achado.nome
        local pb = self:primeiroBloco(nome)
        -- Em começo de frase, a primeira palavra pode ser comum ("Desconfiado, José Dias…").
        if pb and pb > n and (not achado.comeca_frase or nome:find(" ") or not Semia.ehComum(nome)) then
            -- "Amigo de Escobar": basta uma das palavras ser nome mais adiante.
            local eh_nome = not achado.comeca_frase
            for p in nome:gmatch("%S+") do
                local pp = not eh_nome and self:primeiroBloco(p)
                eh_nome = eh_nome or (pp and pp > n and self:_ehNomeDepois(p, n))
            end
            if eh_nome then
                table.insert(futuros, nome)
            end
        end
    end
    return futuros
end

local function texto(valor)
    return type(valor) == "string" and valor or ""
end

local function lista(valor)
    return type(valor) == "table" and valor or {}
end

-- A normalização deixa os números de fora, e sem eles "Distrito 11" seria igual a "Distrito 12".
local function chaveDeNome(nome)
    return Checagem.normalizar(nome) .. " " .. nome:gsub("%D+", " ")
end

-- "mãe de Katniss": descrição no lugar do nome, para quem o narrador chama de "minha mãe". Não
-- precisa estar no texto, mas não pode citar nome do futuro.
local function ehDescricao(nome)
    return not Semia.ehMaiuscula(Semia.primeiroCaractere(nome))
end

-- Problemas da resposta r do bloco n, dada a memória até n - 1:
-- { campo, problema, tipo = "spoiler_nome" | "limites" | "estrutura" | "duplicata" }.
function Checagem:problemas(n, r, memoria)
    local problemas = {}
    local function aponta(campo, tipo, problema)
        table.insert(problemas, { campo = campo, tipo = tipo, problema = problema })
    end
    local function limite(campo, valor, maximo)
        local quantas = Posicao.contarPalavras(valor)
        if quantas > maximo then
            aponta(campo, "limites", string.format("tem %d palavras; o limite é %d", quantas, maximo))
        end
    end
    local function nomes(campo, valor)
        for _, nome in ipairs(self:nomesDoFuturo(valor, n)) do
            aponta(campo, "spoiler_nome", string.format('cita "%s", que ainda não apareceu no texto', nome))
        end
    end

    for _, par in ipairs{ { "resumo_ate_aqui", Checagem.RESUMO_ATE_AQUI }, { "resumo_do_bloco", Checagem.RESUMO_DO_BLOCO } } do
        local campo, valor = par[1], texto(r[par[1]])
        if valor:match("^%s*$") then
            aponta(campo, "estrutura", "está vazio")
        end
        limite(campo, valor, par[2])
        nomes(campo, valor)
    end

    local fios = lista(r.fios_soltos)
    if #fios > Checagem.FIOS then
        aponta("fios_soltos", "limites", string.format("tem %d itens; o limite é %d", #fios, Checagem.FIOS))
    end
    for i, fio in ipairs(fios) do
        local campo = "fios_soltos (item " .. i .. ")"
        limite(campo, texto(fio), Checagem.FIO)
        nomes(campo, texto(fio))
    end

    local conhecidos, donos = {}, {}
    for _, p in ipairs(memoria.personagens) do
        conhecidos[p.id] = Memoria.tipo(p)
        donos[chaveDeNome(p.nome)] = donos[chaveDeNome(p.nome)] or p.id
        for _, a in ipairs(p.apelidos) do
            local chave = chaveDeNome(a.apelido)
            donos[chave] = donos[chave] or p.id
        end
    end
    local tipos = {}
    for id, tipo in pairs(conhecidos) do
        tipos[id] = tipo
    end
    for _, p in ipairs(lista(r.personagens_novos_ou_atualizados)) do
        local id = type(p) == "table" and texto(p.id) or ""
        local campo = "personagens_novos_ou_atualizados (" .. id .. ")"
        if id == "" then
            aponta(campo, "estrutura", 'traz alguém sem "id"')
        else
            limite("quem_e_ate_aqui de " .. id, texto(p.quem_e_ate_aqui), Checagem.FICHA)
            nomes("quem_e_ate_aqui de " .. id, texto(p.quem_e_ate_aqui))
            local formas = {}
            for _, a in ipairs(lista(p.apelidos_novos)) do
                table.insert(formas, { "apelido", texto(a) })
            end
            if not conhecidos[id] then
                if texto(p.nome) == "" then
                    aponta(campo, "estrutura", string.format('traz o id "%s", que não está na lista, sem "nome"', id))
                end
                if not Memoria.tipoValido(p.tipo) then
                    aponta(campo, "estrutura", string.format('traz o id novo "%s" sem "tipo" válido ("pessoa", "animal" ou "lugar")', id))
                end
                tipos[id] = Memoria.tipo(p)
            end
            -- O "nome" de quem já existe vira apelido na memória: também é conferido.
            table.insert(formas, 1, { "nome", texto(p.nome) })
            for _, forma in ipairs(formas) do
                local nome = forma[2]
                if not nome:match("^%s*$") then
                    local dono = not conhecidos[id] and donos[chaveDeNome(nome)]
                    if dono and Semia.ehMaiuscula(Semia.primeiroCaractere(nome)) then
                        aponta(campo, "duplicata", string.format('cria o id novo "%s" para "%s", que já está na lista como "%s"', id, nome, dono))
                    end
                    local pb = self:primeiroBloco(nome)
                    if forma[1] == "nome" and ehDescricao(nome) then
                        nomes(campo, nome)
                    elseif not pb then
                        aponta(campo, "spoiler_nome", string.format('traz o %s "%s", que não aparece no texto', forma[1], nome))
                    elseif pb > n then
                        aponta(campo, "spoiler_nome", string.format('cita "%s", que ainda não apareceu no texto', nome))
                    end
                end
            end
        end
    end

    local pessoas, lugares = 0, 0
    for _, id in ipairs(lista(r.presentes)) do
        if tipos[id] == "lugar" then
            lugares = lugares + 1
        elseif tipos[id] then
            pessoas = pessoas + 1
        else
            aponta("presentes", "estrutura", string.format('traz o id "%s", que não está na lista nem entre os novos', tostring(id)))
        end
    end
    if pessoas > Checagem.PESSOAS_PRESENTES then
        aponta("presentes", "limites", string.format("tem %d pessoas e animais; o limite é %d", pessoas, Checagem.PESSOAS_PRESENTES))
    end
    if lugares > Checagem.LUGARES_PRESENTES then
        aponta("presentes", "limites", string.format("tem %d lugares; o limite é %d", lugares, Checagem.LUGARES_PRESENTES))
    end
    return problemas
end

-- Tira as frases que citam nomes do futuro.
function Checagem:_semFuturo(valor, n)
    if #self:nomesDoFuturo(valor, n) == 0 then
        return valor
    end
    local frases = {}
    for frase in (valor .. " "):gmatch("(.-[%.!?][\"\226\128\157]*)%s+") do
        table.insert(frases, frase)
    end
    local boas = {}
    for _, frase in ipairs(frases) do
        if #self:nomesDoFuturo(frase, n) == 0 then
            table.insert(boas, frase)
        end
    end
    return table.concat(boas, " ")
end

-- Última saída, quando a correção também falhou: tira o que citaria nome do futuro ou quebraria a
-- memória. Os limites de tamanho estourados ficam como vieram. Devolve uma cópia.
function Checagem:limpar(n, r, memoria)
    local limpa = {
        bloco = n,
        resumo_ate_aqui = self:_semFuturo(texto(r.resumo_ate_aqui), n),
        resumo_do_bloco = self:_semFuturo(texto(r.resumo_do_bloco), n),
        fios_soltos = {},
        presentes = {},
        personagens_novos_ou_atualizados = {},
    }
    if limpa.resumo_ate_aqui:match("^%s*$") then
        local anterior = memoria.blocos[n - 1]
        limpa.resumo_ate_aqui = anterior and anterior.resumo_ate_aqui or ""
    end
    for _, fio in ipairs(lista(r.fios_soltos)) do
        if #limpa.fios_soltos < Checagem.FIOS and texto(fio) ~= "" and #self:nomesDoFuturo(fio, n) == 0 then
            table.insert(limpa.fios_soltos, fio)
        end
    end
    local function jaApareceu(nome)
        local pb = self:primeiroBloco(nome)
        return pb ~= nil and pb <= n
    end
    local conhecidos = {}
    for _, p in ipairs(memoria.personagens) do
        conhecidos[p.id] = true
    end
    for _, p in ipairs(lista(r.personagens_novos_ou_atualizados)) do
        if type(p) == "table" and texto(p.id) ~= "" then
            local nome = texto(p.nome)
            local nome_bom = nome ~= "" and (jaApareceu(nome)
                or ehDescricao(nome) and #self:nomesDoFuturo(nome, n) == 0)
            if conhecidos[p.id] or nome_bom then
                conhecidos[p.id] = true
                local apelidos = {}
                for _, a in ipairs(lista(p.apelidos_novos)) do
                    if texto(a) ~= "" and jaApareceu(a) then
                        table.insert(apelidos, a)
                    end
                end
                local ficha = self:_semFuturo(texto(p.quem_e_ate_aqui), n)
                table.insert(limpa.personagens_novos_ou_atualizados, {
                    id = p.id,
                    nome = nome_bom and nome or nil,
                    tipo = p.tipo,
                    apelidos_novos = apelidos,
                    quem_e_ate_aqui = ficha,
                })
            end
        end
    end
    for _, id in ipairs(lista(r.presentes)) do
        if conhecidos[id] then
            table.insert(limpa.presentes, id)
        end
    end
    return limpa
end

-- Quantos problemas de cada tipo, para o campo `checagem` do bloco.
function Checagem.contar(problemas)
    local conta = { spoiler_nome = 0, limites = 0 }
    for _, p in ipairs(problemas) do
        if conta[p.tipo] then
            conta[p.tipo] = conta[p.tipo] + 1
        end
    end
    return conta
end

return Checagem
