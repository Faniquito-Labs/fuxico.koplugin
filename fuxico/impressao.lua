-- Impressões do livro: um resumo curto do começo de cada fragmento. Dizem se uma memória é mesmo
-- do arquivo aberto, sem guardar o texto (veja docs/formato-memoria.md).
local Blocos = require("fuxico/blocos")
local Checagem = require("fuxico/checagem")

local Impressao = {
    PALAVRAS = 50,
    -- Quantas conferir ao abrir o livro. Todas demoraria demais no Kindle.
    AMOSTRA = 5,
}

local function sha1(texto)
    return require("ffi/sha2").sha1(texto)
end

-- Impressão de um texto, ou nil se ele tem menos de 50 palavras.
function Impressao.doTexto(texto)
    -- 50 palavras cabem com folga em 4 KB; normalizar o fragmento inteiro seria desperdício.
    local palavras = {}
    for palavra in Checagem.normalizar((texto or ""):sub(1, 4096):gsub("[\192-\255][\128-\191]*$", "")):gmatch("%S+") do
        table.insert(palavras, palavra)
        if #palavras == Impressao.PALAVRAS then
            return sha1(table.concat(palavras, " ")):sub(1, 8)
        end
    end
end

-- Campos `impressoes`, `chave` e `fragmentos` do livro, a partir dos textos dos fragmentos.
function Impressao.doLivro(textos)
    local impressoes, hashes = {}, {}
    for n, texto in ipairs(textos) do
        local hash = Impressao.doTexto(texto)
        if hash then
            table.insert(impressoes, { fragmento = n, hash = hash })
            table.insert(hashes, hash)
        end
    end
    return {
        impressoes = impressoes,
        chave = sha1(table.concat(hashes, "|")):sub(1, 16),
        fragmentos = #textos,
    }
end

-- A memória é deste documento? Confere o número de fragmentos e uma amostra das impressões. Sem
-- impressões não dá para saber, e aí é não: mostrar o bloco errado seria spoiler.
function Impressao.confere(documento, livro)
    if type(livro) ~= "table" or type(livro.impressoes) ~= "table" or #livro.impressoes == 0
            or type(livro.fragmentos) ~= "number" then
        return false
    end
    if not Blocos.temFragmento(documento, livro.fragmentos)
            or Blocos.temFragmento(documento, livro.fragmentos + 1) then
        return false
    end
    local quantas = math.min(Impressao.AMOSTRA, #livro.impressoes)
    for i = 1, quantas do
        local n = quantas == 1 and 1 or 1 + math.floor((i - 1) * (#livro.impressoes - 1) / (quantas - 1))
        local impressao = livro.impressoes[n]
        if type(impressao) ~= "table" or type(impressao.fragmento) ~= "number"
                or Impressao.doTexto(Blocos.textoDoFragmento(documento, impressao.fragmento)) ~= impressao.hash then
            return false
        end
    end
    return true
end

return Impressao
