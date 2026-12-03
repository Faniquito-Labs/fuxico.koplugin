-- Pedido, checagem, gerador e serviço, com respostas simuladas e sem rede.
local Checagem = require("fuxico/checagem")
local Claude = require("fuxico/servicos/claude")
local Gerador = require("fuxico/gerador")
local Memoria = require("fuxico/memoria")
local Pedido = require("fuxico/pedido")
local Prompt = require("fuxico/prompt")
local json = require("json")

local falhas = {}
local function confere(descricao, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %s, veio %s", descricao, tostring(esperado), tostring(obtido)))
    end
end

-- Serviço: resposta HTTP.
local function resposta(campos)
    campos.content = campos.content or { { type = "text", text = '{"bloco": 1}' } }
    campos.stop_reason = campos.stop_reason or "end_turn"
    return json.encode(campos)
end
local certa = Claude.interpretar(200, resposta{
    model = "claude-opus-5-5",
    content = { { type = "thinking", thinking = "", signature = "x" }, { type = "text", text = '{"bloco": 7}' } },
    usage = { input_tokens = 10, output_tokens = 20, cache_read_input_tokens = 5 },
})
confere("lê o JSON", certa and certa.json.bloco, 7)
confere("lê o uso", certa and certa.uso.saida + certa.uso.cache_lido + certa.uso.cache_gravado, 25)
confere("guarda a conversa inteira", certa and #certa.conteudo, 2)
local assumida = Claude.interpretar(200, resposta{ content = {
    { type = "text", text = '{"bloco": 7, "resu' }, { type = "fallback" }, { type = "text", text = '{"bloco": 8}' },
} })
confere("outro modelo assumiu", assumida and assumida.json.bloco, 8)

local function codigo(...)
    local r, erro = Claude.interpretar(...)
    return r == nil and erro.codigo, r == nil and erro.tentar_de_novo, r == nil and erro.esperar
end
confere("recusa", codigo(200, resposta{ stop_reason = "refusal", content = {} }), "recusa")
confere("cortada", codigo(200, resposta{ stop_reason = "max_tokens" }), "cortada")
confere("texto que não é JSON", codigo(200, resposta{ content = { { type = "text", text = "oi" } } }), "resposta")
confere("página de Wi-Fi com login", codigo(200, "<html>"), "resposta")
confere("chave errada", codigo(401, "{}"), "chave")
confere("sem saldo", codigo(402, "{}"), "saldo")
confere("pedido errado", codigo(400, "{}"), "pedido")
confere("redirecionamento", codigo(302, ""), "pedido")
local c, tentar, esperar = codigo(429, "{}", { ["retry-after"] = "12" })
confere("limite", c, "limite")
confere("limite: tentar de novo", tentar, true)
confere("limite: esperar", esperar, 12)
confere("limite de gasto não adianta tentar", select(2, codigo(429, "{}", { ["x-should-retry"] = "false" })), false)
confere("sobrecarga", codigo(529, "lixo"), "ocupado")
confere("sem rede", codigo("timeout"), "rede")
local _, detalhado = Claude.interpretar(400, json.encode{ error = { message = "explicação" } })
confere("detalhe do erro", detalhado.detalhe, "explicação")

confere("certificado do site", Claude.nomeConfere({ "api.anthropic.com" }, "api.anthropic.com"), true)
confere("certificado de outro site", Claude.nomeConfere({ "example.com" }, "api.anthropic.com"), false)
confere("certificado com asterisco", Claude.nomeConfere({ "*.anthropic.com" }, "api.anthropic.com"), true)
confere("asterisco não cobre dois níveis", Claude.nomeConfere({ "*.anthropic.com" }, "a.api.anthropic.com"), false)
confere("sem nomes", Claude.nomeConfere(nil, "api.anthropic.com"), false)

local _, sem_chave = Claude.novo{ chave = " " }:conversar("x", {}, {})
confere("sem chave nem tenta", sem_chave.codigo, "chave")
local corpo = Claude.novo{ chave = "x" }:corpo("instruções", {}, Pedido.ESQUEMA)
confere("modelo padrão", corpo.model, "claude-opus-5-5")
confere("instruções em cache", corpo.system[1].cache_control.type, "ephemeral")
confere("a chave não vai no corpo", json.encode(corpo):find('"x"', 1, true), nil)

-- Checagem.
confere("normaliza", Checagem.normalizar("José — Ezequiel, d'Ávila!"), "jose esequiel d avila")
confere("ortografia antiga", Checagem.normalizar("Matacavallos"), Checagem.normalizar("Matacavalos"))
local textos = {
    "Bentinho mora na rua de Matacavalos. José Dias chegou.",
    "A vizinha, Capitu, riu. Bentinho gostou.",
    "Veio o amigo Escobar. Depois falou com Escobar e com Capitu.",
}
local ck = Checagem.nova(textos)
confere("primeiro bloco", ck:primeiroBloco("Escobar"), 3)
confere("nome composto", ck:primeiroBloco("josé dias"), 1)
confere("palavras espalhadas", ck:primeiroBloco("Capitu Escobar"), 3)
confere("nunca aparece", ck:primeiroBloco("Ezequiel"), nil)
confere("pedaço de palavra não conta", ck:primeiroBloco("Escob"), nil)
confere("nome do futuro no meio da frase", ck:nomesDoFuturo("Ele teme o Escobar.", 2)[1], "Escobar")
confere("nome do futuro no começo da frase", ck:nomesDoFuturo("Escobar chega.", 2)[1], "Escobar")
confere("palavra comum no começo da frase", #ck:nomesDoFuturo("Depois, Bentinho sai.", 1), 0)
confere("nome já conhecido", #ck:nomesDoFuturo("Capitu fala com José Dias.", 2), 0)
confere("nome que não está no livro não é do futuro", #ck:nomesDoFuturo("Ele lê Homero.", 1), 0)
local n = Checagem.nomes("Ana viu Rio de Janeiro, Maria e o Pedro.")
confere("nomes separados", #n, 4)
confere("nome com ligação", n[2].nome, "Rio de Janeiro")

local function boa(numero, campos)
    local r = {
        bloco = numero,
        resumo_ate_aqui = "Bentinho mora em Matacavalos.",
        resumo_do_bloco = "Bentinho apresenta a casa.",
        fios_soltos = {},
        presentes = { "bentinho" },
        personagens_novos_ou_atualizados = {},
    }
    for campo, valor in pairs(campos or {}) do
        r[campo] = valor
    end
    return r
end
local bentinho = { id = "bentinho", nome = "Bentinho", tipo = "pessoa", apelidos_novos = {}, quem_e_ate_aqui = "O narrador." }
local vazia = Memoria.nova()
local function tipos(r, numero)
    local lista = {}
    for _, p in ipairs(ck:problemas(numero or 1, r, vazia)) do
        table.insert(lista, p.tipo)
    end
    return table.concat(lista, " ")
end
confere("resposta boa", tipos(boa(1, { personagens_novos_ou_atualizados = { bentinho } })), "")
confere("presente desconhecido", tipos(boa(1)), "estrutura")
confere("resumo longo", tipos(boa(1, { presentes = {}, resumo_do_bloco = string.rep("palavra ", 51) })), "limites")
confere("fios demais", tipos(boa(1, { presentes = {}, fios_soltos = { "a", "b", "c", "d" } })), "limites")
confere("spoiler na ficha", tipos(boa(1, { personagens_novos_ou_atualizados = {
    { id = "bentinho", nome = "Bentinho", tipo = "pessoa", apelidos_novos = {}, quem_e_ate_aqui = "Amigo de Escobar." },
} })), "spoiler_nome")
confere("apelido do futuro", tipos(boa(1, { personagens_novos_ou_atualizados = {
    { id = "bentinho", nome = "Bentinho", tipo = "pessoa", apelidos_novos = { "Escobar" }, quem_e_ate_aqui = "x" },
} })), "spoiler_nome")
local function comNome(nome)
    return boa(1, { presentes = {}, personagens_novos_ou_atualizados = {
        { id = "x", nome = nome, tipo = "pessoa", apelidos_novos = {}, quem_e_ate_aqui = "x" } } })
end
confere("descrição no lugar do nome", tipos(comNome("mãe de Bentinho")), "")
confere("descrição com nome do futuro", tipos(comNome("mãe de Escobar")), "spoiler_nome")
confere("nome inventado continua barrado", tipos(comNome("Fulana")), "spoiler_nome")
confere("limpar mantém a descrição", #ck:limpar(1, comNome("mãe de Bentinho"), vazia).personagens_novos_ou_atualizados, 1)
confere("limpar tira a descrição com spoiler", #ck:limpar(1, comNome("mãe de Escobar"), vazia).personagens_novos_ou_atualizados, 0)
local distritos = Checagem.nova{ "Ela veio do Distrito 12 e viu o Distrito 11." }
local function duplicatas(nome)
    local m = Memoria.nova()
    m.personagens[1] = { id = "d12", nome = "Distrito 12", tipo = "lugar", desde_bloco = 1, apelidos = {}, fichas = {} }
    local r = boa(1, { presentes = {}, resumo_ate_aqui = "x", resumo_do_bloco = "x", personagens_novos_ou_atualizados = {
        { id = "novo", nome = nome, tipo = "lugar", apelidos_novos = {}, quem_e_ate_aqui = "x" } } })
    return #distritos:problemas(1, r, m)
end
confere("números diferentes não são duplicata", duplicatas("Distrito 11"), 0)
confere("mesmo número é duplicata", duplicatas("Distrito 12"), 1)
confere("novo sem tipo", tipos(boa(1, { personagens_novos_ou_atualizados = {
    { id = "bentinho", nome = "Bentinho", apelidos_novos = {}, quem_e_ate_aqui = "x" },
} })), "estrutura")
confere("animal é tipo válido", tipos(boa(1, { personagens_novos_ou_atualizados = {
    { id = "bentinho", nome = "Bentinho", tipo = "animal", apelidos_novos = {}, quem_e_ate_aqui = "x" },
} })), "")
confere("resposta torta não quebra", type(tipos{ presentes = "x", personagens_novos_ou_atualizados = { "y" } }), "string")

-- Gerador com um serviço de mentira.
local function bloco(numero)
    return { bloco = numero, inicio = { fragmento = numero, palavra = 0 }, fim = { fragmento = numero, palavra = 9 },
        capitulos = { "Cap " .. numero, "Cap " .. numero }, de = numero, ate = numero }
end
local blocos, paragrafos = {}, {}
for i, t in ipairs(textos) do
    blocos[i], paragrafos[i] = bloco(i), { texto = t }
end
local function novo(respostas)
    local servico = { pedidos = {} }
    function servico:conversar(instrucoes, mensagens)
        table.insert(self.pedidos, mensagens[#mensagens].content)
        self.conversa = mensagens
        local r = table.remove(respostas, 1)
        if r.codigo then
            return nil, r
        end
        return { json = r, conteudo = { { type = "text", text = "x" } }, uso = { saida = 10 } }
    end
    return servico, Gerador.novo(servico, Memoria.nova(), blocos, paragrafos)
end

local servico, gerador = novo{ boa(1, { personagens_novos_ou_atualizados = { bentinho }, fios_soltos = { "o 100% do plano" } }), boa(2) }
local feito = gerador:gerarProximo()
confere("gera o bloco 1", feito and feito.bloco, 1)
confere("um pedido só", #servico.pedidos, 1)
confere("pedido do começo", servico.pedidos[1]:find("(início do livro)", 1, true) ~= nil, true)
confere("pedido com capítulos", servico.pedidos[1]:match("^[^\n]*"), "BLOCO 1 de 3 (capítulos Cap 1 a Cap 1)")
confere("pedido só com o texto do bloco", servico.pedidos[1]:find("Capitu", 1, true), nil)
gerador:gerarProximo()
confere("segundo pedido leva os fios", servico.pedidos[2]:find("- o 100% do plano", 1, true) ~= nil, true)
confere("segundo pedido leva os personagens", servico.pedidos[2]:find("- bentinho | Bentinho | pessoa | apelidos: — | O narrador.", 1, true) ~= nil, true)
confere("não sobra campo", servico.pedidos[2]:find("{{", 1, true), nil)
confere("próximo", gerador:proximo(), 3)

-- Correção que dá certo.
local ruim = boa(1, { resumo_ate_aqui = "Bentinho teme o Escobar.", presentes = {} })
servico, gerador = novo{ ruim, boa(1, { presentes = {} }) }
feito = gerador:gerarProximo()
confere("pediu correção", #servico.pedidos, 2)
confere("correção diz o campo", servico.pedidos[2]:find('- o campo "resumo_ate_aqui" cita "Escobar"', 1, true) ~= nil, true)
confere("correção na mesma conversa", #servico.conversa, 3)
confere("corrigido", gerador.memoria.blocos[1].resumo_ate_aqui, "Bentinho mora em Matacavalos.")
confere("marca refeito", gerador.memoria.blocos[1].checagem.refeito, true)
confere("soma o uso", feito.uso.saida, 20)

-- Correção que falha: o spoiler sai.
local teimosa = boa(1, {
    resumo_ate_aqui = "Bentinho mora em Matacavalos. Ele teme o Escobar.",
    fios_soltos = { "o que quer o Escobar", "a casa" },
    presentes = { "escobar", "bentinho" },
    personagens_novos_ou_atualizados = { bentinho,
        { id = "escobar", nome = "Escobar", tipo = "pessoa", apelidos_novos = {}, quem_e_ate_aqui = "Amigo." } },
})
servico, gerador = novo{ teimosa, teimosa }
gerador:gerarProximo()
local b = gerador.memoria.blocos[1]
confere("tira a frase", b.resumo_ate_aqui, "Bentinho mora em Matacavalos.")
confere("tira o fio", table.concat(b.fios_soltos, "|"), "a casa")
confere("tira o personagem", #gerador.memoria.personagens, 1)
confere("tira dos presentes", table.concat(b.presentes, "|"), "bentinho")
confere("marca o bloco", b.checagem.spoiler_nome > 0, true)

-- Erros.
servico, gerador = novo{ { codigo = "rede", tentar_de_novo = true } }
local _, erro = gerador:gerarProximo()
confere("erro do serviço", erro.codigo, "rede")
confere("erro não muda a memória", #gerador.memoria.blocos, 0)
servico, gerador = novo{ ruim, { codigo = "rede" } }
gerador:gerarProximo()
confere("correção sem rede: segue limpa e sem spoiler", #gerador.memoria.blocos, 0)
servico, gerador = novo{}
gerador.memoria.blocos = { {}, {}, {} }
confere("fim do livro", select(2, gerador:gerarProximo()).codigo, "fim")

-- Muitos personagens: os mais antigos vão sem ficha.
local cheia = Memoria.nova()
for i = 1, 35 do
    cheia.personagens[i] = { id = "p" .. i, nome = "P" .. i, tipo = "pessoa", desde_bloco = i, apelidos = {},
        fichas = { { bloco = i, quem_e_ate_aqui = "ficha" .. i .. "." } } }
end
local conhecidos = Pedido.conhecidos(cheia)
confere("antigo sem ficha", conhecidos:find("ficha5.", 1, true), nil)
confere("recente com ficha", conhecidos:find("ficha6.", 1, true) ~= nil, true)
confere("antigo continua na lista", conhecidos:find("- p5 | P5 | pessoa | apelidos: —", 1, true) ~= nil, true)
local sem_titulo = bloco(1)
sem_titulo.capitulos = { "", "" }
confere("sem títulos de capítulo", Pedido.montar(Memoria.nova(), sem_titulo, 3, "x"):match("^[^\n]*"), "BLOCO 1 de 3")
confere("prompt tem versão", Prompt.versao:match("^v%d") ~= nil, true)

return falhas
