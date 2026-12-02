-- Serviço de IA: Claude, pela Messages API. Todo serviço tem a mesma interface:
--   Servico.novo{ chave, modelo } e servico:conversar(instrucoes, mensagens, esquema)
-- que devolve { json, conteudo, modelo, uso } ou nil e { codigo, detalhe, tentar_de_novo, esperar }.
-- `conteudo` volta como está na conversa, se for preciso pedir uma correção.
--
-- Bloqueia até a resposta chegar: rodar em segundo plano.
local Claude = {
    nome = "claude",
    ENDERECO = "https://api.anthropic.com/v1/messages",
    MODELO = "claude-opus-5-5",
    ESFORCO = "medium",
    MAXIMO = 16000,
    ESPERA = 180, -- segundos; a IA pensa antes de responder e não manda nada enquanto isso
    -- Certificados que o KOReader traz, relativo à pasta dele.
    CERTIFICADOS = "data/ca-bundle.crt",
}
Claude.__index = Claude

function Claude.novo(opcoes)
    return setmetatable({
        chave = opcoes.chave,
        modelo = opcoes.modelo or Claude.MODELO,
    }, Claude)
end

-- Corpo do pedido, como tabela.
function Claude:corpo(instrucoes, mensagens, esquema)
    return {
        model = self.modelo,
        max_tokens = Claude.MAXIMO,
        -- As instruções são iguais em todos os pedidos: ficam em cache no serviço.
        system = { { type = "text", text = instrucoes, cache_control = { type = "ephemeral" } } },
        messages = mensagens,
        output_config = {
            effort = Claude.ESFORCO,
            format = { type = "json_schema", schema = esquema },
        },
        -- Livros de crime e terror podem esbarrar num filtro; aí outro modelo assume o pedido.
        fallbacks = "default",
    }
end

local function erro(codigo, detalhe, tentar_de_novo, esperar)
    return nil, { codigo = codigo, detalhe = detalhe, tentar_de_novo = tentar_de_novo or false, esperar = esperar }
end

local function decodificar(texto)
    local ok, valor = pcall(require("json").decode, texto)
    if ok and type(valor) == "table" then
        return valor
    end
end

local function cabecalho(cabecalhos, nome)
    return type(cabecalhos) == "table" and cabecalhos[nome] or nil
end

-- O que deu errado num código HTTP que não é 200.
local function erroHTTP(codigo, corpo, cabecalhos)
    local resposta = decodificar(corpo)
    local detalhe = resposta and type(resposta.error) == "table" and resposta.error.message
    detalhe = type(detalhe) == "string" and detalhe or ("HTTP " .. tostring(codigo))
    local esperar = tonumber(cabecalho(cabecalhos, "retry-after"))
    local nao_tentar = cabecalho(cabecalhos, "x-should-retry") == "false"
    if codigo == 401 or codigo == 403 then
        return erro("chave", detalhe)
    elseif codigo == 402 then
        return erro("saldo", detalhe)
    elseif codigo == 429 then
        return erro("limite", detalhe, not nao_tentar, esperar)
    elseif codigo == 408 or codigo == 409 or codigo >= 500 then
        return erro("ocupado", detalhe, not nao_tentar, esperar)
    end
    return erro("pedido", detalhe)
end

-- O texto da resposta. Se um modelo recusou e outro assumiu, o dele vem depois do bloco "fallback".
local function textoDe(conteudo, so_do_ultimo)
    local partes = {}
    for _, bloco in ipairs(conteudo) do
        if type(bloco) == "table" then
            if bloco.type == "fallback" and so_do_ultimo then
                partes = {}
            elseif bloco.type == "text" and type(bloco.text) == "string" then
                table.insert(partes, bloco.text)
            end
        end
    end
    return table.concat(partes)
end

local function inteiro(valor)
    return type(valor) == "number" and valor or 0
end

-- Traduz a resposta HTTP. Separado do envio para poder ser testado sem rede.
function Claude.interpretar(codigo, corpo, cabecalhos)
    if type(codigo) ~= "number" then
        return erro("rede", tostring(codigo), true)
    end
    if codigo ~= 200 then
        return erroHTTP(codigo, corpo, cabecalhos)
    end
    local resposta = decodificar(corpo)
    if not resposta or type(resposta.content) ~= "table" then
        return erro("resposta", "não é JSON", true)
    end
    if resposta.stop_reason == "refusal" then
        local motivo = type(resposta.stop_details) == "table" and resposta.stop_details.category
        return erro("recusa", type(motivo) == "string" and motivo or nil)
    elseif resposta.stop_reason == "max_tokens" then
        return erro("cortada", "a resposta passou do limite")
    end
    local json = decodificar(textoDe(resposta.content)) or decodificar(textoDe(resposta.content, true))
    if not json then
        return erro("resposta", "o texto não é um objeto JSON", true)
    end
    local uso = type(resposta.usage) == "table" and resposta.usage or {}
    return {
        json = json,
        conteudo = resposta.content,
        modelo = type(resposta.model) == "string" and resposta.model or nil,
        uso = {
            entrada = inteiro(uso.input_tokens),
            cache_gravado = inteiro(uso.cache_creation_input_tokens),
            cache_lido = inteiro(uso.cache_read_input_tokens),
            saida = inteiro(uso.output_tokens),
        },
    }
end

-- O nome do site está entre os nomes do certificado? Aceita "*." só no primeiro pedaço.
function Claude.nomeConfere(nomes, site)
    site = site:lower()
    for _, nome in ipairs(nomes or {}) do
        nome = tostring(nome):lower()
        if nome == site then
            return true
        end
        local resto = nome:match("^%*(%..+)$")
        if resto and site:match("^[^.]+(%..+)$") == resto then
            return true
        end
    end
    return false
end

-- Conexão que confere o certificado e o nome do site. Por padrão o KOReader não confere nenhum
-- dos dois, e aqui vai uma chave que vale dinheiro.
local function conexaoSegura()
    local https = require("ssl.https")
    local abrir = https.tcp{ verify = "peer", cafile = Claude.CERTIFICADOS, depth = 9 }
    return function()
        local conexao = abrir()
        local conectar = conexao.connect
        function conexao:connect(site, porta)
            local resultado = conectar(self, site, porta)
            local certificado = self.sock:getpeercertificate()
            local extensao = certificado and certificado:extensions()["2.5.29.17"]
            if not Claude.nomeConfere(extensao and extensao.dNSName, site) then
                self.sock:close()
                error({ "o certificado não é de " .. site })
            end
            return resultado
        end
        return conexao
    end
end

-- Envia e devolve código, corpo e cabeçalhos; sem rede, o código é um texto.
function Claude:enviar(corpo)
    local http = require("socket.http")
    local ltn12 = require("ltn12")
    local socket = require("socket")
    local socketutil = require("socketutil")
    local recebido = {}
    socketutil:set_timeout(Claude.ESPERA, Claude.ESPERA + 60)
    local ok, codigo, cabecalhos = pcall(function()
        return socket.skip(1, http.request{
            url = Claude.ENDERECO,
            method = "POST",
            headers = {
                ["content-type"] = "application/json",
                ["content-length"] = tostring(#corpo),
                ["x-api-key"] = self.chave,
                ["anthropic-version"] = "2026-10-21",
                ["anthropic-beta"] = "server-side-fallback-2026-07-01",
            },
            source = ltn12.source.string(corpo),
            sink = ltn12.sink.table(recebido),
            redirect = false,
            create = conexaoSegura(),
        })
    end)
    socketutil:reset_timeout()
    if not ok then
        codigo = type(codigo) == "table" and codigo[1] or codigo
        return tostring(codigo)
    end
    return codigo, table.concat(recebido), cabecalhos
end

function Claude:conversar(instrucoes, mensagens, esquema)
    if type(self.chave) ~= "string" or self.chave:match("^%s*$") or self.chave:find("[\r\n]") then
        return erro("chave", "falta a chave de API")
    end
    local ok, corpo = pcall(require("json").encode, self:corpo(instrucoes, mensagens, esquema))
    if not ok then
        return erro("pedido", "não deu para montar o pedido")
    end
    return Claude.interpretar(self:enviar(corpo))
end

return Claude
