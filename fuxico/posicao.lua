-- Converte a posição do KOReader (xpointer) para (fragmento, palavra), que não muda com fonte
-- e margem. A contagem tem de ser igual à de ferramentas/memoria/posicao.py.
local Posicao = {}

-- Espaços de mais de um byte que separam palavras, além dos do ASCII. Espaço de largura zero
-- (U+200B) e hífen opcional (U+00AD) não separam.
local ESPACOS = {
    "\194\160",               -- U+00A0, espaço que não quebra
    "\226\128[\128-\138]",    -- U+2000 a U+200A
    "\226\128[\168\169\175]", -- U+2028, U+2029 e U+202F
    "\226\129\159",           -- U+205F
    "\227\128\128",           -- U+3000
}

function Posicao.contarPalavras(texto)
    texto = texto or ""
    for _, espaco in ipairs(ESPACOS) do
        texto = texto:gsub(espaco, " ")
    end
    -- Lista explícita em vez de %S, que depende do idioma do sistema.
    local _, quantas = texto:gsub("[^ \t\n\r\v\f]+", "")
    return quantas
end

-- Número do DocFragment de um xpointer, ou nil se o livro não tem fragmentos (FB2, TXT…).
-- Quando o livro só tem um, o KOReader escreve "DocFragment" sem número.
function Posicao.fragmento(xp)
    if type(xp) ~= "string" then
        return nil
    end
    local resto = xp:match("^/body/DocFragment(.*)$")
    if not resto then
        return nil
    end
    local numero = resto:match("^%[(%d+)%]")
    if numero then
        return tonumber(numero)
    end
    if resto == "" or resto:match("^[/%.]") then
        return 1
    end
    return nil
end

-- Posição de um xpointer, ou nil se não der para saber. Quem chama trata nil como
-- "não mostrar memória": mostrar o bloco errado seria spoiler.
function Posicao.de(documento, xp)
    local fragmento = Posicao.fragmento(xp)
    if not fragmento then
        return nil
    end
    local raiz = xp:match("^/body/DocFragment%[%d+%]") or "/body/DocFragment"
    local inicio = raiz .. "/body.0"
    if not documento:isXPointerInDocument(inicio) then
        return nil
    end
    local ordem = documento:compareXPointers(inicio, xp)
    if not ordem then
        return nil
    end
    if ordem <= 0 then
        return { fragmento = fragmento, palavra = 0 }
    end
    local texto = documento:getTextFromXPointers(inicio, xp)
    if not texto then
        return nil
    end
    return { fragmento = fragmento, palavra = Posicao.contarPalavras(texto) }
end

function Posicao.atual(documento)
    return Posicao.de(documento, documento:getXPointer())
end

-- -1 se a vem antes de b, 0 se são iguais e 1 se a vem depois.
function Posicao.comparar(a, b)
    if a.fragmento ~= b.fragmento then
        return a.fragmento < b.fragmento and -1 or 1
    end
    if a.palavra ~= b.palavra then
        return a.palavra < b.palavra and -1 or 1
    end
    return 0
end

-- Índice do último bloco cujo fim já ficou para trás, ou 0 se nenhum.
function Posicao.ultimoBlocoLido(blocos, posicao)
    local ultimo = 0
    if not posicao then
        return ultimo
    end
    for i, bloco in ipairs(blocos) do
        if Posicao.comparar(bloco.fim, posicao) > 0 then
            break
        end
        ultimo = i
    end
    return ultimo
end

return Posicao
