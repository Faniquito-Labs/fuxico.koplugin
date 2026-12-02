local Geom = require("ui/geometry")
local Screen = require("device").screen
local Widget = require("ui/widget/widget")
local Estilo = require("fuxico/componentes/estilo")

--[[
Miniatura da linha do tempo: o livro de ponta a ponta, o cursor onde você está, e as menções
antes dele. As menções viram barras de densidade: a linha é dividida em colunas finas, e a
altura de cada barra mostra quantas menções caem ali, comparada com a coluna mais cheia.
Com poucas menções, cada uma vira um tracinho; com milhares, dá para ver onde o nome
aparece mais em vez de uma faixa preta contínua.
]]

local LinhaDoTempo = Widget:extend{
    largura = nil,
    altura = Screen:scaleBySize(16),
    posicoes = nil,
    atual = 0,
}

function LinhaDoTempo:init()
    self.dimen = Geom:new{ w = self.largura, h = self.altura }
end

function LinhaDoTempo:getSize()
    return self.dimen
end

-- Conta as menções por coluna. Devolve a lista de contagens e a maior delas.
function LinhaDoTempo.colunas(posicoes, n_colunas, limite)
    local contagem = {}
    local maior = 0
    for _, posicao in ipairs(posicoes or {}) do
        if posicao <= limite then
            local i = math.min(n_colunas, math.floor(posicao * n_colunas) + 1)
            contagem[i] = (contagem[i] or 0) + 1
            if contagem[i] > maior then
                maior = contagem[i]
            end
        end
    end
    return contagem, maior
end

function LinhaDoTempo:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local w, h = self.largura, self.altura
    local meio = y + math.floor(h / 2)
    local espessura = Screen:scaleBySize(4)
    local marca_w = Screen:scaleBySize(3)
    local passo = marca_w + Screen:scaleBySize(2)
    local cursor_w = Screen:scaleBySize(9)
    local util_w = w - cursor_w
    local x_atual = x + math.floor(self.atual * util_w)

    bb:paintRect(x, meio - math.floor(espessura / 2), x_atual - x, espessura, Estilo.cinza)

    local traco = Screen:scaleBySize(4)
    local cx = x_atual + cursor_w
    while cx < x + w do
        bb:paintRect(cx, meio - 1, math.min(traco, x + w - cx), Screen:scaleBySize(2), Estilo.cinza)
        cx = cx + traco * 2
    end

    local n_colunas = math.max(1, math.floor(util_w / passo))
    local contagem, maior = LinhaDoTempo.colunas(self.posicoes, n_colunas, self.atual)
    local alta = math.floor(h * 0.85)
    local baixa = math.floor(h * 0.3)
    for i = 1, n_colunas do
        local n = contagem[i]
        if n then
            local mx = x + (i - 1) * passo
            if mx + marca_w < x_atual then
                -- Raiz quadrada para uma coluna com 1 menção não sumir perto de uma com 100.
                local altura = baixa + math.floor((alta - baixa) * math.sqrt(n / maior))
                bb:paintRect(mx, meio - math.floor(altura / 2), marca_w, altura, Estilo.preto)
            end
        end
    end

    bb:paintRect(x_atual, y, cursor_w, h, Estilo.preto)
    local miolo = Screen:scaleBySize(2)
    bb:paintRect(x_atual + miolo, y + miolo, cursor_w - 2 * miolo, h - 2 * miolo, Estilo.branco)
end

return LinhaDoTempo
