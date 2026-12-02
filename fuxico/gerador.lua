-- Gera a memória de um bloco: pede à IA, confere, pede uma correção se precisar e incorpora.
-- Não sabe de telas, de Wi-Fi nem de quando gerar: só de um bloco por vez.
local Blocos = require("fuxico/blocos")
local Checagem = require("fuxico/checagem")
local Memoria = require("fuxico/memoria")
local Pedido = require("fuxico/pedido")
local Prompt = require("fuxico/prompt")

local Gerador = {}
Gerador.__index = Gerador

-- servico: veja fuxico/servicos. blocos e paragrafos: de Blocos.doLivro.
function Gerador.novo(servico, memoria, blocos, paragrafos)
    local textos = {}
    for n, bloco in ipairs(blocos) do
        textos[n] = Blocos.texto(paragrafos, bloco)
    end
    return setmetatable({
        servico = servico,
        memoria = memoria,
        blocos = blocos,
        textos = textos,
        checagem = Checagem.nova(textos),
    }, Gerador)
end

-- Número do próximo bloco a gerar, ou nil se a memória já tem o livro todo.
function Gerador:proximo()
    local n = #self.memoria.blocos + 1
    return self.blocos[n] and n or nil
end

local function somar(total, uso)
    for campo, valor in pairs(uso or {}) do
        total[campo] = (total[campo] or 0) + valor
    end
end

-- Gera o próximo bloco e o acrescenta à memória (quem chama grava o arquivo). Devolve
-- { bloco, uso, problemas } ou nil, o erro do serviço e o uso. Em caso de erro, a memória fica
-- como estava; o uso vem junto porque o que foi pedido é cobrado do mesmo jeito.
function Gerador:gerarProximo()
    local n = self:proximo()
    if not n then
        return nil, { codigo = "fim" }, {}
    end
    local uso = {}
    local mensagens = {
        { role = "user", content = Pedido.montar(self.memoria, self.blocos[n], #self.blocos, self.textos[n]) },
    }
    local resposta, erro = self.servico:conversar(Prompt.instrucoes, mensagens, Pedido.ESQUEMA)
    if not resposta then
        return nil, erro, uso
    end
    somar(uso, resposta.uso)
    local json = resposta.json
    local problemas = self.checagem:problemas(n, json, self.memoria)
    local refeito = false
    if #problemas > 0 then
        table.insert(mensagens, { role = "assistant", content = resposta.conteudo })
        table.insert(mensagens, { role = "user", content = Pedido.correcao(problemas) })
        local segunda = self.servico:conversar(Prompt.instrucoes, mensagens, Pedido.ESQUEMA)
        -- Se a correção não veio, segue com a primeira resposta, limpa.
        if segunda then
            somar(uso, segunda.uso)
            local restantes = self.checagem:problemas(n, segunda.json, self.memoria)
            refeito = true
            if #restantes <= #problemas then
                json, problemas = segunda.json, restantes
            end
        end
    end
    local conta = Checagem.contar(problemas)
    if #problemas > 0 then
        json = self.checagem:limpar(n, json, self.memoria)
    end
    local ok, motivo = Memoria.incorporar(self.memoria, self.blocos[n], json, {
        spoiler_nome = conta.spoiler_nome,
        limites = conta.limites,
        refeito = refeito,
    })
    if not ok then
        return nil, { codigo = "resposta", detalhe = motivo, tentar_de_novo = true }, uso
    end
    return { bloco = n, uso = uso, problemas = problemas }
end

return Gerador
