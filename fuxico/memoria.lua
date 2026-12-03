-- Lê, grava e consulta o memoria.json (veja docs/formato-memoria.md). Toda consulta recebe o
-- bloco N até onde a pessoa leu e nunca devolve nada de depois dele.
local Citados = require("fuxico/citados")
local Posicao = require("fuxico/posicao")
local Semia = require("fuxico/semia")

local Memoria = { FORMATO = 1 }

local TIPOS = { pessoa = true, lugar = true, animal = true }

-- O tipo de um personagem. Sem tipo, ou com um que não existe aqui, é pessoa.
function Memoria.tipo(p)
    return TIPOS[p.tipo] and p.tipo or "pessoa"
end

function Memoria.tipoValido(tipo)
    return TIPOS[tipo] == true
end

-- Caminho do memoria.json de um livro, dentro da pasta .sdr dele.
function Memoria.caminho(livro)
    return require("docsettings"):getSidecarDir(livro) .. "/memoria.json"
end

function Memoria.nova(livro, geracao)
    return {
        formato = Memoria.FORMATO,
        livro = livro or {},
        geracao = geracao or {},
        blocos = {},
        personagens = {},
    }
end

local function ehPosicao(p)
    return type(p) == "table" and type(p.fragmento) == "number" and type(p.palavra) == "number"
end

local function ehNumero(n)
    return type(n) == "number"
end

-- nil se está tudo certo, ou o que há de errado. Um arquivo torto é recusado inteiro: com um
-- bloco faltando, o número dos blocos deixaria de bater com as fichas.
function Memoria.problema(m)
    if type(m) ~= "table" or type(m.blocos) ~= "table" or type(m.personagens) ~= "table" then
        return "estrutura"
    end
    if m.formato ~= Memoria.FORMATO then
        return "formato"
    end
    local anterior
    for i, b in ipairs(m.blocos) do
        if type(b) ~= "table" or b.bloco ~= i or not ehPosicao(b.inicio) or not ehPosicao(b.fim) then
            return "bloco " .. i
        end
        if Posicao.comparar(b.inicio, b.fim) > 0
                or anterior and Posicao.comparar(anterior.fim, b.inicio) > 0 then
            return "ordem do bloco " .. i
        end
        anterior = b
    end
    for i, p in ipairs(m.personagens) do
        local nome = "personagem " .. i
        if type(p) ~= "table" or type(p.id) ~= "string" or type(p.nome) ~= "string"
                or not ehNumero(p.desde_bloco)
                or type(p.apelidos) ~= "table" or type(p.fichas) ~= "table" then
            return nome
        end
        for _, a in ipairs(p.apelidos) do
            if type(a) ~= "table" or type(a.apelido) ~= "string" or not ehNumero(a.desde_bloco) then
                return nome
            end
        end
        for _, f in ipairs(p.fichas) do
            if type(f) ~= "table" or type(f.quem_e_ate_aqui) ~= "string" or not ehNumero(f.bloco) then
                return nome
            end
        end
    end
end

-- A memória, ou nil e o motivo: "nao_existe" ou o que há de errado com o arquivo.
function Memoria.ler(caminho)
    local arquivo = io.open(caminho, "rb")
    if not arquivo then
        return nil, "nao_existe"
    end
    local conteudo = arquivo:read("*a")
    arquivo:close()
    local ok, m = pcall(require("json").decode, conteudo or "")
    if not ok then
        return nil, "json"
    end
    local problema = Memoria.problema(m)
    if problema then
        return nil, problema
    end
    return m
end

-- O json do KOReader escreve uma lista vazia como {}. Aqui viram [], para outros programas lerem.
-- Dentro de um texto as aspas vêm com barra, então o padrão não confunde.
function Memoria.listasVazias(conteudo)
    for _, campo in ipairs{ "apelidos", "fichas", "fios_soltos", "presentes", "blocos", "personagens", "impressoes" } do
        conteudo = conteudo:gsub('"' .. campo .. '"%s*:%s*{%s*}', '"' .. campo .. '":[]')
    end
    return conteudo
end

-- Grava num arquivo ao lado e troca no fim, para uma bateria que acaba no meio não estragar a
-- memória que já existia.
function Memoria.gravar(caminho, m)
    local problema = Memoria.problema(m)
    if problema then
        return nil, problema
    end
    local ok, conteudo = pcall(require("json").encode, m)
    if not ok then
        return nil, "json"
    end
    conteudo = Memoria.listasVazias(conteudo)
    local util = require("util")
    util.makePath(caminho:match("^(.*)/[^/]*$"))
    local provisorio = caminho .. ".novo"
    local arquivo, erro = io.open(provisorio, "wb")
    if not arquivo then
        return nil, erro
    end
    local gravou, erro_gravar = arquivo:write(conteudo)
    if gravou then
        require("ffi/util").fsyncOpenedFile(arquivo)
    end
    local fechou, erro_fechar = arquivo:close()
    if not gravou or not fechou then
        os.remove(provisorio)
        return nil, erro_gravar or erro_fechar
    end
    local trocou, erro_trocar = os.rename(provisorio, caminho)
    if not trocou then
        os.remove(provisorio)
        return nil, erro_trocar
    end
    return true
end

function Memoria.porId(m, id)
    for _, p in ipairs(m.personagens) do
        if p.id == id then
            return p
        end
    end
end

local function temNome(p, nome)
    local chave = Semia.chave(nome)
    if Semia.chave(p.nome) == chave then
        return true
    end
    for _, a in ipairs(p.apelidos) do
        if Semia.chave(a.apelido) == chave then
            return true
        end
    end
    return false
end

local function texto(valor)
    return type(valor) == "string" and valor or ""
end

local function lista(valor)
    local limpa = {}
    for _, v in ipairs(type(valor) == "table" and valor or {}) do
        if type(v) == "string" and v ~= "" then
            table.insert(limpa, v)
        end
    end
    return limpa
end

-- Acrescenta à memória o bloco gerado: `bloco` vem de fuxico/blocos.lua e `resposta`, da IA. Só
-- aceita o bloco seguinte ao último, e não muda nada se recusar.
function Memoria.incorporar(m, bloco, resposta, checagem)
    local n = #m.blocos + 1
    if bloco.bloco ~= n then
        return nil, "bloco " .. tostring(bloco.bloco) .. " no lugar do " .. n
    end
    if type(resposta) ~= "table" or texto(resposta.resumo_ate_aqui) == "" then
        return nil, "resposta"
    end
    local novos = resposta.personagens_novos_ou_atualizados
    novos = type(novos) == "table" and novos or {}
    for _, p in ipairs(novos) do
        if type(p) ~= "table" or texto(p.id) == "" then
            return nil, "personagem sem id"
        end
        if not Memoria.porId(m, p.id) and texto(p.nome) == "" then
            return nil, "personagem novo sem nome: " .. p.id
        end
    end

    for _, p in ipairs(novos) do
        local existente = Memoria.porId(m, p.id)
        if not existente then
            existente = {
                id = p.id,
                nome = p.nome,
                tipo = Memoria.tipo(p),
                desde_bloco = n,
                apelidos = {},
                fichas = {},
            }
            table.insert(m.personagens, existente)
        end
        -- O nome fica como foi na primeira vez: trocar mostraria o novo nome nos blocos de antes.
        local nomes = lista(p.apelidos_novos)
        if texto(p.nome) ~= "" then
            table.insert(nomes, p.nome)
        end
        for _, apelido in ipairs(nomes) do
            if not temNome(existente, apelido) then
                table.insert(existente.apelidos, { apelido = apelido, desde_bloco = n })
            end
        end
        local ficha = texto(p.quem_e_ate_aqui)
        local ultima = existente.fichas[#existente.fichas]
        if ficha ~= "" and not (ultima and ultima.quem_e_ate_aqui == ficha) then
            table.insert(existente.fichas, { bloco = n, quem_e_ate_aqui = ficha })
        end
    end

    local presentes = {}
    for _, id in ipairs(lista(resposta.presentes)) do
        if Memoria.porId(m, id) then
            table.insert(presentes, id)
        end
    end
    table.insert(m.blocos, {
        bloco = n,
        inicio = { fragmento = bloco.inicio.fragmento, palavra = bloco.inicio.palavra },
        fim = { fragmento = bloco.fim.fragmento, palavra = bloco.fim.palavra },
        capitulos = { bloco.capitulos[1], bloco.capitulos[2] },
        resumo_ate_aqui = resposta.resumo_ate_aqui,
        resumo_do_bloco = texto(resposta.resumo_do_bloco),
        fios_soltos = lista(resposta.fios_soltos),
        presentes = presentes,
        checagem = checagem or { spoiler_nome = 0, limites = 0, refeito = false },
    })
    return true
end

-- Último bloco já lido (0 se nenhum). A posição é o topo da página, então na última página do
-- livro o fim do último bloco ainda está mais abaixo: `na_ultima_pagina` dá o livro por lido.
function Memoria.blocoLido(m, posicao, na_ultima_pagina)
    if posicao and na_ultima_pagina then
        return #m.blocos
    end
    return Posicao.ultimoBlocoLido(m.blocos, posicao)
end

-- O que se sabe de um personagem até o bloco n, ou nil se ele ainda não apareceu.
function Memoria.personagemAte(p, n)
    if p.desde_bloco > n then
        return nil
    end
    local visto = {
        id = p.id,
        nome = p.nome,
        tipo = Memoria.tipo(p),
        desde_bloco = p.desde_bloco,
        apelidos = {},
        fichas = {},
    }
    for _, a in ipairs(p.apelidos) do
        if a.desde_bloco <= n then
            table.insert(visto.apelidos, a.apelido)
        end
    end
    for _, f in ipairs(p.fichas) do
        if f.bloco <= n then
            table.insert(visto.fichas, { bloco = f.bloco, quem_e_ate_aqui = f.quem_e_ate_aqui })
        end
    end
    visto.ficha = visto.fichas[#visto.fichas]
    visto.mostrado = Memoria.nomeMostrado(p, n)
    visto.curto = Memoria.nomeCurto(p, n)
    -- As outras formas conhecidas, para o "também: …".
    visto.outros = {}
    if visto.mostrado ~= p.nome then
        table.insert(visto.outros, p.nome)
    end
    for _, apelido in ipairs(visto.apelidos) do
        if apelido ~= visto.mostrado then
            table.insert(visto.outros, apelido)
        end
    end
    return visto
end

local function comMaiuscula(nome)
    return Semia.ehMaiuscula(Semia.primeiroCaractere(nome))
end

-- O nome procurado é uma parte de `nome`? ("Peeta" em "Peeta Mellark".) Só para nomes próprios:
-- "Katniss" não acha "mãe de Katniss".
local function ehParte(chave, nome)
    return comMaiuscula(nome) and (" " .. Semia.chave(nome) .. " "):find(" " .. chave .. " ", 1, true) ~= nil
end

-- Quem tem esse nome ou apelido até o bloco n. Pode ser mais de um; quem tem o nome vem antes de
-- quem só tem o apelido. Se ninguém tem, vale uma parte do nome de uma pessoa ou animal, porque a
-- IA nem sempre lista o primeiro nome como apelido.
function Memoria.procurar(m, nome, n)
    local chave = Semia.chave(nome)
    local pelo_nome, pelo_apelido, pela_parte = {}, {}, {}
    -- Palavra comum ou de ligação não serve de parte ("Tributos", "de").
    local aceita_parte = comMaiuscula(Semia.limpar(nome)) and Semia.contarCaracteres(chave) > 2
        and not Semia.ehComum(nome)
    if chave == "" then
        return pelo_nome
    end
    for _, p in ipairs(m.personagens) do
        local visto = Memoria.personagemAte(p, n)
        if visto then
            if Semia.chave(visto.nome) == chave then
                table.insert(pelo_nome, visto)
            else
                local exato, parte = false, ehParte(chave, visto.nome)
                for _, apelido in ipairs(visto.apelidos) do
                    exato = exato or Semia.chave(apelido) == chave
                    parte = parte or ehParte(chave, apelido)
                end
                if exato then
                    table.insert(pelo_apelido, visto)
                elseif parte and aceita_parte and visto.tipo ~= "lugar" then
                    table.insert(pela_parte, visto)
                end
            end
        end
    end
    for _, visto in ipairs(pelo_apelido) do
        table.insert(pelo_nome, visto)
    end
    return #pelo_nome > 0 and pelo_nome or pela_parte
end

local function feitoDe(apelido, nome)
    local palavras = {}
    for palavra in nome:gmatch("%S+") do
        palavras[palavra] = true
    end
    for palavra in apelido:gmatch("%S+") do
        if not palavras[palavra] then
            return false
        end
    end
    return apelido ~= ""
end

-- Nome para mostrar até o bloco n. Quem entrou na história sem nome ("garota de doze anos") passa
-- a ser mostrado pelo nome próprio mais recente ("Rue") quando o leitor já o conhece.
function Memoria.nomeMostrado(p, n)
    local mostrado = p.nome
    if not comMaiuscula(p.nome) then
        for _, a in ipairs(p.apelidos) do
            if a.desde_bloco <= n and comMaiuscula(a.apelido) and not feitoDe(a.apelido, p.nome) then
                mostrado = a.apelido
            end
        end
    end
    return mostrado
end

-- Forma curta de chamar alguém até o bloco n: o apelido mais curto feito de palavras do nome
-- ("Haymitch" para "Haymitch Abernathy"), ou o próprio nome.
function Memoria.nomeCurto(p, n)
    local nome = Memoria.nomeMostrado(p, n)
    local curto = nome
    for _, a in ipairs(p.apelidos) do
        if a.desde_bloco <= n and #a.apelido < #curto and feitoDe(a.apelido, nome) then
            curto = a.apelido
        end
    end
    return curto
end

-- Histórico da ficha: a última versão de cada capítulo. `fichas` em ordem, cada uma com `capitulo`.
function Memoria.resumirHistorico(fichas)
    local resumo = {}
    for _, ficha in ipairs(fichas) do
        local ultima = resumo[#resumo]
        if ultima and ficha.capitulo ~= "" and ultima.capitulo == ficha.capitulo then
            resumo[#resumo] = ficha
        else
            table.insert(resumo, ficha)
        end
    end
    return resumo
end

-- Pessoas e animais que mais dividem blocos com este, até o bloco n: só os nomes.
function Memoria.apareceMaisCom(m, id, n, quantos)
    local contagem, ordem = {}, {}
    for i = 1, math.min(n, #m.blocos) do
        local presentes = lista(m.blocos[i].presentes)
        local esta = false
        for _, outro in ipairs(presentes) do
            esta = esta or outro == id
        end
        for _, outro in ipairs(esta and presentes or {}) do
            local p = outro ~= id and Memoria.porId(m, outro)
            if p and Memoria.tipo(p) ~= "lugar" then
                if not contagem[outro] then
                    table.insert(ordem, { id = outro, nome = Memoria.nomeCurto(p, n), posicao = #ordem })
                end
                contagem[outro] = (contagem[outro] or 0) + 1
            end
        end
    end
    table.sort(ordem, function(a, b)
        if contagem[a.id] == contagem[b.id] then
            return a.posicao < b.posicao
        end
        return contagem[a.id] > contagem[b.id]
    end)
    local nomes = {}
    for i = 1, math.min(quantos or 3, #ordem) do
        nomes[i] = ordem[i].nome
    end
    return nomes
end

-- Caminho de um memoria.json feito no PC e copiado ao lado do livro.
function Memoria.caminhoAoLado(livro)
    return (livro:gsub("%.[^./]*$", "")) .. ".memoria.json"
end

-- A memória de um livro. Se há uma feita no PC ao lado dele, ela vai para a pasta .sdr, a menos
-- que a de lá tenha mais blocos. `confere(memoria)` diz se a memória é do livro aberto.
function Memoria.doLivro(livro, confere)
    local caminho, ao_lado = Memoria.caminho(livro), Memoria.caminhoAoLado(livro)
    local function lerDele(onde)
        local m, motivo = Memoria.ler(onde)
        if m and not confere(m) then
            return nil, "outro_livro"
        end
        return m, motivo
    end
    local atual, motivo = lerDele(caminho)
    local nova, motivo_nova = lerDele(ao_lado)
    if motivo == "nao_existe" then
        motivo = motivo_nova
    end
    if nova and (not atual or #nova.blocos >= #atual.blocos) then
        if Memoria.gravar(caminho, nova) then
            os.remove(ao_lado)
        end
        return nova
    end
    return atual, motivo
end

-- Pessoas, animais e lugares do bloco n, na ordem da memória.
function Memoria.presentes(m, n)
    local vistos = {}
    local bloco = m.blocos[n]
    for _, id in ipairs(bloco and lista(bloco.presentes) or {}) do
        local p = Memoria.porId(m, id)
        local visto = p and Memoria.personagemAte(p, n)
        if visto then
            table.insert(vistos, visto)
        end
    end
    return vistos
end

-- Formas de chamar alguém que servem para achá-lo numa página.
local function formas(visto)
    local lista_formas = { visto.nome, visto.curto }
    for _, apelido in ipairs(visto.apelidos) do
        table.insert(lista_formas, apelido)
    end
    -- A IA nem sempre lista o primeiro nome como apelido.
    local primeira = visto.nome:match("^(%S+)%s")
    if primeira and visto.tipo ~= "lugar" and comMaiuscula(primeira) and Semia.contarCaracteres(primeira) > 2
            and not Semia.ehComum(primeira) then
        table.insert(lista_formas, primeira)
    end
    return lista_formas
end

-- Quem aparece num texto (a página aberta), até o bloco n, na ordem em que aparece. Nome próprio
-- tem de vir com maiúscula; descrição ("minha mãe") vale também no começo da frase.
function Memoria.naPagina(m, n, texto_da_pagina)
    local exato = Citados.emPalavras(texto_da_pagina)
    local minusculo = Citados.emPalavras(Semia.minusculo(texto_da_pagina))
    local achados = {}
    for _, p in ipairs(m.personagens) do
        local visto = Memoria.personagemAte(p, n)
        local onde
        for _, forma in ipairs(visto and formas(visto) or {}) do
            local i
            if comMaiuscula(forma) then
                i = exato:find(Citados.emPalavras(forma), 1, true)
            else
                i = minusculo:find(Citados.emPalavras(Semia.minusculo(forma)), 1, true)
            end
            if i and (not onde or i < onde) then
                onde = i
            end
        end
        if onde then
            table.insert(achados, { onde = onde, visto = visto })
        end
    end
    table.sort(achados, function(a, b) return a.onde < b.onde end)
    local vistos = {}
    for i, a in ipairs(achados) do
        vistos[i] = a.visto
    end
    return vistos
end

-- O "Quem tá na cena?" com memória: na página, também no trecho, lugares e nomes sem ficha.
-- `nomes` são os nomes próprios da página, achados sem memória.
function Memoria.cena(m, n, texto_da_pagina, nomes)
    local cena = { na_pagina = {}, no_trecho = {}, onde = {}, sem_ficha = {} }
    local ja = {}
    for _, visto in ipairs(Memoria.naPagina(m, n, texto_da_pagina)) do
        ja[visto.id] = true
        table.insert(visto.tipo == "lugar" and cena.onde or cena.na_pagina, visto)
    end
    for _, visto in ipairs(Memoria.presentes(m, n)) do
        if not ja[visto.id] then
            ja[visto.id] = true
            table.insert(visto.tipo == "lugar" and cena.onde or cena.no_trecho, visto)
        end
    end
    for _, nome in ipairs(nomes or {}) do
        if #Memoria.procurar(m, nome.nome, n) == 0 then
            table.insert(cena.sem_ficha, nome)
        end
    end
    return cena
end

-- O que o "O que rolou?" mostra para quem leu até o bloco n, ou nil se não leu nenhum.
function Memoria.oQueRolou(m, n)
    local bloco = m.blocos[n]
    if not bloco then
        return nil
    end
    local rolou = {
        ate_aqui = texto(bloco.resumo_ate_aqui),
        fios = lista(bloco.fios_soltos),
        trechos = {},
        pessoas = {},
        lugares = {},
    }
    for i = math.max(1, n - 1), n do
        local resumo = texto(m.blocos[i].resumo_do_bloco)
        if resumo ~= "" then
            local capitulos = m.blocos[i].capitulos
            table.insert(rolou.trechos, { capitulo = capitulos and texto(capitulos[2]) or "", texto = resumo })
        end
    end
    for _, visto in ipairs(Memoria.presentes(m, n)) do
        table.insert(visto.tipo == "lugar" and rolou.lugares or rolou.pessoas, visto)
    end
    return rolou
end

return Memoria
