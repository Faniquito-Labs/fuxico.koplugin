-- Monta o pedido de um bloco à IA, a partir do prompt em fuxico/prompt.lua.
local Memoria = require("fuxico/memoria")
local Prompt = require("fuxico/prompt")

local Pedido = {
    COM_FICHA = 30, -- acima disso, os mais antigos vão sem ficha
}

local function preencher(modelo, campos)
    return (modelo:gsub("{{([%w_]+)}}", function(campo)
        return campos[campo]
    end))
end

local function recente(p)
    local ultima = p.fichas[#p.fichas]
    return math.max(p.desde_bloco, ultima and ultima.bloco or 0)
end

-- Uma linha por pessoa, animal ou lugar, na ordem em que entraram.
function Pedido.conhecidos(memoria)
    local personagens = memoria.personagens
    if #personagens == 0 then
        return "(nenhum ainda)"
    end
    local ordem = {}
    for i, p in ipairs(personagens) do
        ordem[i] = { i = i, quando = recente(p) }
    end
    table.sort(ordem, function(a, b)
        if a.quando == b.quando then
            return a.i < b.i
        end
        return a.quando > b.quando
    end)
    local com_ficha = {}
    for n = 1, math.min(Pedido.COM_FICHA, #ordem) do
        com_ficha[ordem[n].i] = true
    end
    local linhas, outros = {}, {}
    for i, p in ipairs(personagens) do
        local apelidos = {}
        for _, a in ipairs(p.apelidos) do
            table.insert(apelidos, a.apelido)
        end
        local linha = string.format("- %s | %s | %s | apelidos: %s", p.id, p.nome,
            Memoria.tipo(p), #apelidos > 0 and table.concat(apelidos, ", ") or "—")
        if com_ficha[i] then
            local ultima = p.fichas[#p.fichas]
            table.insert(linhas, linha .. " | " .. (ultima and ultima.quem_e_ate_aqui or ""))
        else
            table.insert(outros, linha)
        end
    end
    if #outros > 0 then
        table.insert(linhas, "")
        table.insert(linhas, "Outros personagens, animais e lugares (sem ficha):")
        table.insert(linhas, table.concat(outros, "\n"))
    end
    return table.concat(linhas, "\n")
end

function Pedido.montar(memoria, bloco, total, texto)
    local anterior = memoria.blocos[bloco.bloco - 1]
    local fios = {}
    for _, fio in ipairs(anterior and anterior.fios_soltos or {}) do
        table.insert(fios, "- " .. fio)
    end
    local modelo = Prompt.pedido
    local primeiro, ultimo = bloco.capitulos[1], bloco.capitulos[2]
    if primeiro == "" and ultimo == "" then
        modelo = modelo:gsub(" %(capítulos [^\n]*%)", "", 1)
    end
    return preencher(modelo, {
        n = tostring(bloco.bloco),
        total = tostring(total),
        capitulo_inicial = primeiro,
        capitulo_final = ultimo,
        resumo_ate_aqui_anterior = anterior and anterior.resumo_ate_aqui or "(início do livro)",
        fios_soltos_anteriores = #fios > 0 and table.concat(fios, "\n") or "(nenhum)",
        personagens_conhecidos = Pedido.conhecidos(memoria),
        texto_do_bloco = texto,
    })
end

function Pedido.correcao(problemas)
    local vistos, linhas = {}, {}
    for _, p in ipairs(problemas) do
        local linha = string.format('- o campo "%s" %s', p.campo, p.problema)
        if not vistos[linha] then
            vistos[linha] = true
            table.insert(linhas, linha)
        end
    end
    return preencher(Prompt.correcao, { problemas = table.concat(linhas, "\n") })
end

-- Formato que a IA é obrigada a seguir. Os limites de tamanho não cabem no esquema; quem confere
-- é fuxico/checagem.lua.
local function texto()
    return { type = "string" }
end
local function lista(itens)
    return { type = "array", items = itens }
end

Pedido.ESQUEMA = {
    type = "object",
    additionalProperties = false,
    required = { "bloco", "resumo_ate_aqui", "resumo_do_bloco", "fios_soltos", "presentes",
        "personagens_novos_ou_atualizados" },
    properties = {
        bloco = { type = "integer" },
        resumo_ate_aqui = texto(),
        resumo_do_bloco = texto(),
        fios_soltos = lista(texto()),
        presentes = lista(texto()),
        personagens_novos_ou_atualizados = lista{
            type = "object",
            additionalProperties = false,
            required = { "id", "apelidos_novos", "quem_e_ate_aqui" },
            properties = {
                id = texto(),
                nome = texto(),
                tipo = { type = "string", enum = { "pessoa", "animal", "lugar" } },
                apelidos_novos = lista(texto()),
                quem_e_ate_aqui = texto(),
            },
        },
    },
}

return Pedido
