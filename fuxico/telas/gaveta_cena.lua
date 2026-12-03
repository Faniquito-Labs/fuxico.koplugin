local BottomContainer = require("ui/widget/container/bottomcontainer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local LineWidget = require("ui/widget/linewidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local Screen = Device.screen
local _ = require("fuxico/traducao")

local Estilo = require("fuxico/componentes/estilo")
local LinhaTocavel = require("fuxico/componentes/linha_tocavel")
local Pilulas = require("fuxico/componentes/pilulas")
local Secao = require("fuxico/componentes/secao")
local Textos = require("fuxico/componentes/textos")

-- Barrinha proporcional, para os nomes mais citados.
local Barra = Widget:extend{ largura = nil, parte = 0 }

function Barra:getSize()
    return Geom:new{ w = self.largura, h = Screen:scaleBySize(8) }
end

function Barra:paintTo(bb, x, y)
    local altura = Screen:scaleBySize(8)
    local cheio = math.max(altura, math.floor(self.largura * self.parte))
    bb:paintRoundedRect(x, y, cheio, altura, Estilo.preto, math.floor(altura / 2))
end

--[[
Gaveta "Quem tá na cena?". `cena`:
- subtitulo
- na_pagina: { personagem visto }, com ficha
- no_trecho, onde: { personagem visto }, viram pílulas
- sem_ficha: { nome }, nomes da página que a memória não conhece
- nomes: { nome } da página e citados: { nome, vezes } do capítulo (sem memória)
]]
local GavetaCena = InputContainer:extend{
    cena = nil,
    ao_personagem = nil,
}

function GavetaCena:init()
    self.largura_tela, self.altura_tela = Screen:getWidth(), Screen:getHeight()
    self.interno = self.largura_tela - 2 * (Estilo.borda_forte + Estilo.margem)
    self.gaveta = FrameContainer:new{
        bordersize = Estilo.borda_forte,
        radius = Estilo.raio_gaveta,
        padding = Estilo.margem,
        margin = 0,
        background = Estilo.branco,
        self:_conteudo(),
    }
    local tela = Geom:new{ x = 0, y = 0, w = self.largura_tela, h = self.altura_tela }
    self[1] = BottomContainer:new{ dimen = tela:copy(), self.gaveta }
    self.ges_events = {
        TocarFora = { GestureRange:new{ ges = "tap", range = tela } },
        SegurarFora = { GestureRange:new{ ges = "hold", range = tela } },
        Arrastar = { GestureRange:new{ ges = "swipe", range = tela } },
    }
    if Device:hasKeys() then
        self.key_events = { Fechar = { { Device.input.group.Back } } }
    end
end

function GavetaCena:_tocar(nome)
    return function()
        self:fechar()
        self.ao_personagem(nome)
    end
end

function GavetaCena:_secao(titulo, ia, conteudo)
    return VerticalGroup:new{
        align = "left",
        VerticalSpan:new{ width = Estilo.espaco * 2 },
        Secao:new{ largura = self.interno, texto = titulo, ia = ia },
        VerticalSpan:new{ width = Estilo.espaco },
        conteudo,
    }
end

function GavetaCena:_pilulas(itens)
    return Pilulas(itens, self.interno, self)
end

-- Nome e o começo da ficha. Tocar abre a ficha inteira.
function GavetaCena:_pessoa(visto)
    local conteudo = VerticalGroup:new{
        align = "left",
        TextWidget:new{
            text = visto.mostrado,
            face = Estilo.texto(),
            bold = true,
            max_width = self.interno,
        },
    }
    local frase = visto.ficha and Textos.topicos(visto.ficha.quem_e_ate_aqui)[1]
    if frase then
        table.insert(conteudo, TextBoxWidget:new{ text = frase, face = Estilo.texto(), width = self.interno })
    end
    table.insert(conteudo, VerticalSpan:new{ width = Estilo.espaco })
    return LinhaTocavel:new{ ao_tocar = self:_tocar(visto.nome), conteudo }
end

function GavetaCena:_citado(citado, maior)
    local coluna = math.floor(self.interno * 0.4)
    local numero = TextWidget:new{ text = tostring(citado.vezes), face = Estilo.texto() }
    local coluna_numero = Screen:scaleBySize(48)
    local nome = TextWidget:new{ text = citado.nome, face = Estilo.texto(), max_width = coluna - Estilo.espaco }
    local barra = Barra:new{
        largura = self.interno - coluna - coluna_numero,
        parte = citado.vezes / maior,
    }
    return LinhaTocavel:new{
        ao_tocar = self:_tocar(citado.nome),
        FrameContainer:new{
            bordersize = 0,
            padding = 0,
            padding_top = Estilo.espaco_pequeno,
            padding_bottom = Estilo.espaco_pequeno,
            HorizontalGroup:new{
                align = "center",
                nome,
                HorizontalSpan:new{ width = coluna - nome:getSize().w },
                numero,
                HorizontalSpan:new{ width = coluna_numero - numero:getSize().w },
                barra,
            },
        },
    }
end

local function itensDe(pessoas, tocar)
    local itens = {}
    for _, p in ipairs(pessoas) do
        table.insert(itens, { texto = p.curto or p.nome or p, ao_tocar = tocar(p.nome or p) })
    end
    return itens
end

function GavetaCena:_conteudo()
    local c = self.cena
    local conteudo = VerticalGroup:new{
        align = "left",
        CenterContainer:new{
            dimen = Geom:new{ w = self.interno, h = Screen:scaleBySize(12) },
            LineWidget:new{ dimen = Geom:new{ w = Screen:scaleBySize(36), h = Screen:scaleBySize(4) } },
        },
        TextWidget:new{ text = _("Who's in the scene?"), face = Estilo.titulo(), bold = true, max_width = self.interno },
        TextWidget:new{ text = c.subtitulo, face = Estilo.pequeno(), fgcolor = Estilo.cinza_escuro, max_width = self.interno },
    }
    local function tocar(nome) return self:_tocar(nome) end

    if not c.sem_memoria then
        -- As outras seções são baixas: as pessoas da página ficam com até metade da tela, e quem não
        -- couber vira pílula.
        local limite = math.floor(self.altura_tela * 0.5)
        local linhas, no_trecho = VerticalGroup:new{ align = "left" }, {}
        local altura = 0
        for i, visto in ipairs(c.na_pagina) do
            local linha = self:_pessoa(visto)
            altura = altura + linha:getSize().h
            if i == 1 or altura <= limite then
                table.insert(linhas, linha)
            else
                table.insert(no_trecho, visto)
            end
        end
        for _i, visto in ipairs(c.no_trecho) do
            table.insert(no_trecho, visto)
        end
        if #c.na_pagina > 0 then
            table.insert(conteudo, self:_secao(_("On this page"), true, linhas))
        end
        if #no_trecho > 0 then
            table.insert(conteudo, self:_secao(_("Also around here"), true, self:_pilulas(itensDe(no_trecho, tocar))))
        end
        if #c.sem_ficha > 0 then
            table.insert(conteudo, self:_secao(_("Not known yet"), false, self:_pilulas(itensDe(c.sem_ficha, tocar))))
        end
        if #c.onde > 0 then
            table.insert(conteudo, self:_secao(_("Where"), true, self:_pilulas(itensDe(c.onde, tocar))))
        end
        return conteudo
    end

    if #c.nomes > 0 then
        table.insert(conteudo, self:_secao(_("On this page"), false, self:_pilulas(itensDe(c.nomes, tocar))))
    end
    if #c.citados > 0 then
        local linhas = VerticalGroup:new{ align = "left" }
        for _i, citado in ipairs(c.citados) do
            table.insert(linhas, self:_citado(citado, c.citados[1].vezes))
        end
        table.insert(conteudo, self:_secao(_("Most mentioned in this chapter"), false, linhas))
    end
    return conteudo
end

function GavetaCena:_areaGaveta()
    return self[1]:contentRange()
end

function GavetaCena:onShow()
    UIManager:setDirty(self, function()
        return "ui", self:_areaGaveta()
    end)
end

function GavetaCena:onCloseWidget()
    local area = self:_areaGaveta()
    UIManager:setDirty(nil, function()
        return "flashui", area
    end)
end

function GavetaCena:fechar()
    UIManager:close(self)
end

function GavetaCena:onTocarFora(arg, ges)
    if ges.pos:notIntersectWith(self:_areaGaveta()) then
        self:fechar()
    end
    return true
end

function GavetaCena:onSegurarFora()
    return true
end

function GavetaCena:onArrastar(arg, ges)
    if ges.direction == "south" then
        self:fechar()
    end
    return true
end

function GavetaCena:onFechar()
    self:fechar()
    return true
end

return GavetaCena
