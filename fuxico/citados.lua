-- O que dá para contar de um livro sem memória: o trecho logo antes da página e os nomes mais
-- citados. Só olha o texto que recebe, que vai no máximo até a posição atual.
local Semia = require("fuxico/semia")

local Citados = {
    PALAVRAS_DO_TRECHO = 75, -- para caber numa página junto com os nomes
    PALAVRAS_DOS_NOMES = 8000, -- só o fim do texto: no Kindle, contar tudo demoraria
    MINIMO = 2,
    QUANTOS = 8,
}

local LIGACOES = { de = true, da = true, ["do"] = true, das = true, dos = true }
local ASPAS = { "\226\128\156", "\226\128\152", "\194\171", '"' }
local TRAVESSOES = { "\226\128\148", "\226\128\147", "-" }

local function comecaCom(texto, lista)
    for _, s in ipairs(lista) do
        if texto:sub(1, #s) == s then
            return true
        end
    end
    return false
end

-- As últimas `quantas` palavras de um texto, sem quebrar os parágrafos.
function Citados.fim(texto, quantas)
    local posicoes = {}
    for inicio in (texto or ""):gmatch("()[^%s]+") do
        table.insert(posicoes, inicio)
    end
    if #posicoes <= quantas then
        return texto or "", false
    end
    return texto:sub(posicoes[#posicoes - quantas + 1]), true
end

-- Trecho logo antes da página: as últimas palavras, a partir do começo de uma frase.
function Citados.trecho(texto)
    local fim, cortado = Citados.fim(texto, Citados.PALAVRAS_DO_TRECHO)
    if cortado then
        -- Começa na frase seguinte ou, se não houver nenhuma logo, onde cortou.
        local _, ate = fim:find("[%.!?]%s+")
        local _, paragrafo = fim:find("\n+")
        if paragrafo and (not ate or paragrafo < ate) then
            ate = paragrafo
        end
        if ate and ate < #fim * 0.6 then
            fim = fim:sub(ate + 1)
        end
    end
    fim = fim:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s*\n%s*", "\n")
    -- A página costuma acabar no meio de uma frase.
    if fim:match("[%w,;]$") or fim:match("\195[\128-\191]$") then
        fim = fim:gsub("[,;]$", "") .. "…"
    end
    return fim
end

-- Nomes de um parágrafo: chama achou(nome, comeca_frase) para cada sequência com maiúscula.
local function nomesDoParagrafo(paragrafo, achou)
    local atual, comeca, ligacao
    local inicio_de_frase = true
    local function fechar()
        if atual then
            achou(atual, comeca)
        end
        atual, ligacao = nil, nil
    end
    for pedaco in paragrafo:gmatch("%S+") do
        local limpo = Semia.limpar(pedaco)
        if limpo == "" then
            -- Um travessão solto abre a fala de um diálogo ou separa a narração dela.
            fechar()
            if comecaCom(pedaco, TRAVESSOES) then
                inicio_de_frase = true
            end
        else
            if comecaCom(pedaco, ASPAS) or comecaCom(pedaco, TRAVESSOES) then
                fechar()
                inicio_de_frase = true
            end
            local maiuscula = Semia.ehMaiuscula(Semia.primeiroCaractere(limpo)) and not Semia.ehTodaMaiuscula(limpo)
            if maiuscula and atual then
                atual = atual .. (ligacao and " " .. ligacao or "") .. " " .. limpo
                ligacao = nil
            elseif maiuscula then
                atual, comeca = limpo, inicio_de_frase
            elseif atual and not ligacao and limpo:match("^%d+$") then
                atual = atual .. " " .. limpo -- "Distrito 12"
            elseif atual and not ligacao and LIGACOES[limpo] then
                ligacao = limpo
            else
                fechar()
            end
            if pedaco:match("[%.!?,;:%)]$") or pedaco:match("\226\128[\157\153\166]$") or pedaco:match("\194\187$") then
                fechar()
            end
            inicio_de_frase = pedaco:match("[%.!?:]$") ~= nil or pedaco:match("\226\128\166$") ~= nil
                or pedaco:match("[%.!?]\226\128\157$") ~= nil
        end
    end
    fechar()
end

-- Nomes mais citados: lista de { nome, vezes }, do mais para o menos citado. No começo de frase a
-- maiúscula não prova nada, então só conta quem também aparece no meio de alguma.
function Citados.nomes(texto, quantos)
    local fim = Citados.fim(texto, Citados.PALAVRAS_DOS_NOMES)
    local meio, total, ordem = {}, {}, {}
    for paragrafo in fim:gmatch("[^\n]+") do
        nomesDoParagrafo(paragrafo, function(nome, comeca)
            if not total[nome] then
                total[nome] = 0
                table.insert(ordem, nome)
            end
            total[nome] = total[nome] + 1
            meio[nome] = (meio[nome] or 0) + (comeca and 0 or 1)
        end)
    end
    local function vale(nome)
        return meio[nome] and meio[nome] > 0 and Semia.pareceNome((nome:gsub("%s%d+$", "")))
            and not Semia.ehComum(nome)
    end
    -- "Peeta Mellark" conta para "Peeta", se "Peeta" também aparece sozinho.
    local vezes = {}
    for _, nome in ipairs(ordem) do
        local dono = vale(nome) and nome
        for palavra in nome:gmatch("%S+") do
            if palavra ~= nome and total[palavra] and vale(palavra) and (not dono or dono == nome) then
                dono = palavra
            end
        end
        if dono then
            vezes[dono] = (vezes[dono] or 0) + total[nome]
        end
    end
    local lista = {}
    for i, nome in ipairs(ordem) do
        if vezes[nome] and vezes[nome] >= Citados.MINIMO then
            table.insert(lista, { nome = nome, vezes = vezes[nome], ordem = i })
        end
    end
    table.sort(lista, function(a, b)
        if a.vezes == b.vezes then
            return a.ordem < b.ordem
        end
        return a.vezes > b.vezes
    end)
    for i = #lista, (quantos or Citados.QUANTOS) + 1, -1 do
        lista[i] = nil
    end
    return lista
end

-- Só palavras e números, separados por um espaço e com um espaço em cada ponta, para procurar
-- nomes inteiros.
function Citados.emPalavras(texto)
    local s = texto:gsub("\226\128[\144-\191]", " "):gsub("\194[\160\171\187]", " "):gsub("[%z\1-\47\58-\64\91-\96\123-\127]+", " ")
    return " " .. s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") .. " "
end

-- Dos nomes dados ({ nome }), os que aparecem no texto, na ordem em que aparecem.
function Citados.presentes(texto, nomes)
    local palavras = Citados.emPalavras(texto)
    local achados = {}
    for _, n in ipairs(nomes) do
        local onde = palavras:find(Citados.emPalavras(n.nome), 1, true)
        if onde then
            table.insert(achados, { nome = n.nome, onde = onde })
        end
    end
    table.sort(achados, function(a, b) return a.onde < b.onde end)
    return achados
end

return Citados
