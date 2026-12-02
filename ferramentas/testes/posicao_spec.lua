local Posicao = require("fuxico/posicao")

local falhas = {}
local function confere(descricao, obtido, esperado)
    if obtido ~= esperado then
        table.insert(falhas, string.format("%s: esperado %s, veio %s", descricao, tostring(esperado), tostring(obtido)))
    end
end

confere("conta vazio", Posicao.contarPalavras(""), 0)
confere("conta nil", Posicao.contarPalavras(nil), 0)
confere("conta com quebras", Posicao.contarPalavras("\n Uma noite\ndestas,  vindo\tda cidade "), 6)
confere("conta acentos inteiros", Posicao.contarPalavras("à coração Ângela às"), 4)
confere("espaço que não quebra separa", Posicao.contarPalavras("D.\194\160Glória"), 2)
confere("espaço fino separa", Posicao.contarPalavras("a\226\128\137b"), 2)
confere("hífen opcional não separa", Posicao.contarPalavras("cora\194\173ção"), 1)
confere("largura zero não separa", Posicao.contarPalavras("a\226\128\139b"), 1)
confere("travessão solto conta", Posicao.contarPalavras("\226\128\148 Sim"), 2)

confere("fragmento com número", Posicao.fragmento("/body/DocFragment[12]/body/p[3]/text().16"), 12)
confere("fragmento único", Posicao.fragmento("/body/DocFragment/body/p[3]/text().16"), 1)
confere("fragmento só a raiz", Posicao.fragmento("/body/DocFragment[2].0"), 2)
confere("sem fragmento", Posicao.fragmento("/FictionBook/body/p[1].0"), nil)
confere("outro nome parecido", Posicao.fragmento("/body/DocFragments/body"), nil)
confere("xpointer nil", Posicao.fragmento(nil), nil)

local pedido
local documento = {
    existe = true,
    ordem = 1,
    texto = "um dois três",
    isXPointerInDocument = function(self) return self.existe end,
    compareXPointers = function(self) return self.ordem end,
    getTextFromXPointers = function(self, a, b)
        pedido = a .. " " .. b
        return self.texto
    end,
    getXPointer = function() return "/body/DocFragment[4]/body/p[2]/text().0" end,
}
local p = Posicao.atual(documento)
confere("posição: fragmento", p.fragmento, 4)
confere("posição: palavra", p.palavra, 3)
confere("posição: pede do início do fragmento", pedido,
    "/body/DocFragment[4]/body.0 /body/DocFragment[4]/body/p[2]/text().0")
documento.ordem = -1
confere("antes do corpo é palavra 0", Posicao.atual(documento).palavra, 0)
documento.ordem = 1
documento.texto = nil
confere("sem texto, sem posição", Posicao.atual(documento), nil)
documento.existe = false
confere("início que não existe, sem posição", Posicao.atual(documento), nil)

local function pos(f, w) return { fragmento = f, palavra = w } end
confere("comparar fragmento", Posicao.comparar(pos(2, 900), pos(3, 0)), -1)
confere("comparar palavra", Posicao.comparar(pos(3, 2), pos(3, 1)), 1)
confere("comparar igual", Posicao.comparar(pos(3, 1), pos(3, 1)), 0)

local blocos = { { fim = pos(2, 800) }, { fim = pos(4, 100) }, { fim = pos(4, 1500) } }
confere("nenhum bloco lido", Posicao.ultimoBlocoLido(blocos, pos(2, 799)), 0)
confere("no fim exato do bloco", Posicao.ultimoBlocoLido(blocos, pos(2, 800)), 1)
confere("no meio do bloco vale o anterior", Posicao.ultimoBlocoLido(blocos, pos(4, 1499)), 2)
confere("todos lidos", Posicao.ultimoBlocoLido(blocos, pos(9, 0)), 3)
confere("posição desconhecida não libera bloco", Posicao.ultimoBlocoLido(blocos, nil), 0)

return falhas
