local Geom = require("ui/geometry")
local Screen = require("device").screen
local TextBoxWidget = require("ui/widget/textboxwidget")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Estilo = require("fuxico/componentes/estilo")

--[[
Tópicos presos num fio: uma linha vertical com um nó em cada um.

- fio comum: linha cheia e nós cheios. O último nó é um anel, "você está aqui" (`aqui`).
- fio solto (`solto`): linha tracejada e nós vazados, para o que está em aberto.

`vem` e `segue` levam a linha até a borda de cima ou de baixo, para o fio atravessar páginas.
]]
local Fio = WidgetContainer:extend{
    largura = nil,
    topicos = nil,
    solto = false,
    aqui = false,
    vem = false,
    segue = false,
    entre = Screen:scaleBySize(10),
}

local RECUO = Screen:scaleBySize(28)
local CENTRO = Screen:scaleBySize(9)
local RAIO = Screen:scaleBySize(5)
local LINHA = Screen:scaleBySize(2)
local TRACO = Screen:scaleBySize(5)

function Fio:init()
    self.alturas, self.caixas = {}, {}
    local altura = 0
    for i, topico in ipairs(self.topicos) do
        local caixa = TextBoxWidget:new{
            text = topico,
            face = Estilo.leitura(),
            width = self.largura - RECUO,
        }
        self.caixas[i] = caixa
        self.alturas[i] = caixa:getSize().h
        altura = altura + self.alturas[i] + ((i < #self.topicos or self.segue) and self.entre or 0)
    end
    self.dimen = Geom:new{ w = self.largura, h = altura }
end

function Fio:getSize()
    return self.dimen
end

function Fio:free()
    for _, caixa in ipairs(self.caixas) do
        caixa:free()
    end
end

function Fio:_linha(bb, x, de, ate)
    if ate <= de then
        return
    end
    if not self.solto then
        bb:paintRect(x, de, LINHA, ate - de, Estilo.preto)
        return
    end
    local y = de
    while y < ate do
        bb:paintRect(x, y, LINHA, math.min(TRACO, ate - y), Estilo.preto)
        y = y + 2 * TRACO
    end
end

function Fio:_no(bb, cx, cy, vazado, raio)
    bb:paintCircle(cx, cy, raio, Estilo.preto)
    if vazado then
        bb:paintCircle(cx, cy, raio - LINHA, Estilo.branco)
    end
end

function Fio:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    if #self.caixas == 0 then
        return
    end
    local cx = x + CENTRO
    local meia_linha = math.floor((self.caixas[1].line_height_px or Screen:scaleBySize(28)) / 2)
    local nos = {}
    local topo = y
    for i, caixa in ipairs(self.caixas) do
        caixa:paintTo(bb, x + RECUO, topo)
        nos[i] = topo + meia_linha
        topo = topo + self.alturas[i] + self.entre
    end
    local de = self.vem and y or nos[1]
    local ate = self.segue and y + self.dimen.h or nos[#nos]
    -- O fio solto passa um pouco do último nó, como uma ponta pendurada.
    if self.solto then
        ate = math.max(ate, y + self.dimen.h)
    end
    self:_linha(bb, cx - math.floor(LINHA / 2), de, ate)
    for i, cy in ipairs(nos) do
        local ultimo = self.aqui and i == #nos
        self:_no(bb, cx, cy, self.solto or ultimo, ultimo and RAIO + LINHA or RAIO)
    end
end

return Fio
