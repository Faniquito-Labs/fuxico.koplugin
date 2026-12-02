local Button = require("ui/widget/button")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextWidget = require("ui/widget/textwidget")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Screen = Device.screen
local T = require("ffi/util").template
local _ = require("fuxico/traducao")

local CartaoIA = require("fuxico/componentes/cartao_ia")
local Estilo = require("fuxico/componentes/estilo")
local Textos = require("fuxico/componentes/textos")

-- Tela "O que rolou?": a história até o último bloco lido. `rolou` vem de Memoria.oQueRolou, mais
-- titulo_livro, capitulo e percentual. Se não couber numa página, passa com ‹ e ›.
local TelaOQueRolou = InputContainer:extend{
    rolou = nil,
    ao_personagem = nil,
    ao_comeco_do_capitulo = nil,
    pagina = 1,
}

function TelaOQueRolou:init()
    self.largura = Screen:getWidth()
    self.altura = Screen:getHeight()
    self.interno = self.largura - 2 * Estilo.margem
    self.dimen = Geom:new{ x = 0, y = 0, w = self.largura, h = self.altura }
    self.ges_events = {
        Arrastar = { GestureRange:new{ ges = "swipe", range = self.dimen } },
        -- Sem isto, o toque no vazio passaria para o livro embaixo.
        Tocar = { GestureRange:new{ ges = "tap", range = self.dimen } },
    }
    if Device:hasKeys() then
        self.key_events = {
            Fechar = { { Device.input.group.Back } },
            PaginaSeguinte = { { Device.input.group.PgFwd } },
            PaginaAnterior = { { Device.input.group.PgBack } },
        }
    end
    self.inicios = { 1 }
    self:_montar()
end

function TelaOQueRolou:_cabecalho()
    local partes = {}
    if self.rolou.titulo_livro and self.rolou.titulo_livro ~= "" then
        table.insert(partes, self.rolou.titulo_livro)
    end
    if self.rolou.capitulo and self.rolou.capitulo ~= "" then
        table.insert(partes, Textos.capituloCurto(self.rolou.capitulo))
    end
    table.insert(partes, self.rolou.percentual .. "%")
    return TitleBar:new{
        width = self.largura,
        fullscreen = true,
        with_bottom_line = true,
        title = _("What happened?"),
        subtitle = table.concat(partes, " · "),
        close_callback = function() self:fechar() end,
        show_parent = self,
    }
end

function TelaOQueRolou:_rotulo(texto)
    return TextWidget:new{
        text = texto,
        face = Estilo.pequeno(),
        fgcolor = Estilo.cinza_escuro,
        bold = true,
        max_width = self.interno,
    }
end

function TelaOQueRolou:_pilula(pessoa)
    return Button:new{
        text = pessoa.mostrado,
        radius = Estilo.raio_pilula,
        bordersize = Estilo.borda_forte,
        text_font_bold = false,
        text_font_size = 18,
        padding_h = Estilo.espaco * 2,
        max_width = self.interno,
        show_parent = self,
        callback = function() self.ao_personagem(pessoa.nome) end,
    }
end

-- Pílulas em linhas, quebrando quando não cabem na largura.
function TelaOQueRolou:_pilulas(pessoas)
    local linhas = VerticalGroup:new{ align = "left" }
    local linha, ocupado = HorizontalGroup:new{}, 0
    for _i, pessoa in ipairs(pessoas) do
        local pilula = self:_pilula(pessoa)
        local largura = pilula:getSize().w
        if ocupado > 0 and ocupado + Estilo.espaco + largura > self.interno then
            table.insert(linhas, linha)
            table.insert(linhas, VerticalSpan:new{ width = Estilo.espaco })
            linha, ocupado = HorizontalGroup:new{}, 0
        end
        if ocupado > 0 then
            table.insert(linha, HorizontalSpan:new{ width = Estilo.espaco })
            ocupado = ocupado + Estilo.espaco
        end
        table.insert(linha, pilula)
        ocupado = ocupado + largura
    end
    table.insert(linhas, linha)
    return linhas
end

function TelaOQueRolou:_comRotulo(texto, conteudo)
    return VerticalGroup:new{
        align = "left",
        self:_rotulo(texto),
        VerticalSpan:new{ width = Estilo.espaco_pequeno },
        conteudo,
    }
end

function TelaOQueRolou:_cartao(titulo, texto, notas)
    return CartaoIA:new{ largura = self.interno, titulo = titulo, texto = texto, notas = notas }
end

function TelaOQueRolou:_botoes()
    local largura = math.floor((self.interno - Estilo.espaco) / 2)
    local function botao(texto, ao_tocar)
        return Button:new{
            text = texto,
            width = largura,
            radius = Estilo.raio_pilula,
            bordersize = Estilo.borda_forte,
            text_font_bold = false,
            show_parent = self,
            callback = function()
                self:fechar()
                ao_tocar()
            end,
        }
    end
    local grupo = HorizontalGroup:new{}
    if self.ao_comeco_do_capitulo then
        table.insert(grupo, botao(_("Start of the chapter"), self.ao_comeco_do_capitulo))
        table.insert(grupo, HorizontalSpan:new{ width = Estilo.espaco })
    end
    table.insert(grupo, botao(_("Keep reading"), function() end))
    return grupo
end

-- Cada seção é uma função que monta o widget, para montar só as da página.
function TelaOQueRolou:_secoes()
    local r = self.rolou
    local secoes = {
        function()
            local notas
            if r.memoria_ate and r.memoria_ate ~= "" then
                notas = { T(_("The memory goes up to: %1"), Textos.capituloCurto(r.memoria_ate)) }
            end
            return self:_cartao(_("The story so far"), r.ate_aqui, notas)
        end,
    }
    if #r.fios > 0 then
        table.insert(secoes, function()
            return self:_cartao(_("Loose threads"), "• " .. table.concat(r.fios, "\n• "))
        end)
    end
    for _i, trecho in ipairs(r.trechos) do
        table.insert(secoes, function()
            local onde = Textos.capituloCurto(trecho.capitulo)
            return self:_cartao(onde ~= "" and T(_("Recently · %1"), onde) or _("Recently"), trecho.texto)
        end)
    end
    if #r.pessoas > 0 then
        table.insert(secoes, function() return self:_comRotulo(_("Who's in the scene?"), self:_pilulas(r.pessoas)) end)
    end
    if #r.lugares > 0 then
        table.insert(secoes, function() return self:_comRotulo(_("Where"), self:_pilulas(r.lugares)) end)
    end
    table.insert(secoes, function() return self:_botoes() end)
    return secoes
end

function TelaOQueRolou:_montar()
    local cabecalho = self:_cabecalho()
    local rodape_altura = Screen:scaleBySize(48)
    local livre = self.altura - cabecalho:getSize().h - rodape_altura - Estilo.espaco
    local secoes = self:_secoes()
    local corpo = VerticalGroup:new{ align = "left", VerticalSpan:new{ width = Estilo.espaco } }
    local ocupado = 0
    local inicio = self.inicios[self.pagina]
    local ultima = inicio
    for i = inicio, #secoes do
        local secao = secoes[i]()
        local altura = secao:getSize().h + Estilo.espaco
        if ocupado + altura > livre and i > inicio then
            secao:free()
            break
        end
        table.insert(corpo, secao)
        table.insert(corpo, VerticalSpan:new{ width = Estilo.espaco })
        ocupado = ocupado + altura
        ultima = i
    end
    self.inicios[self.pagina + 1] = ultima < #secoes and ultima + 1 or nil

    local partes = OverlapGroup:new{
        dimen = Geom:new{ w = self.largura, h = self.altura },
        allow_mirroring = false,
        VerticalGroup:new{
            align = "left",
            cabecalho,
            FrameContainer:new{
                bordersize = 0,
                padding = 0,
                padding_left = Estilo.margem,
                padding_right = Estilo.margem,
                corpo,
            },
        },
    }
    if self.pagina > 1 or self.inicios[self.pagina + 1] then
        table.insert(partes, self:_rodape(rodape_altura))
    end
    self[1] = FrameContainer:new{
        width = self.largura,
        height = self.altura,
        bordersize = 0,
        padding = 0,
        background = Estilo.branco,
        partes,
    }
end

function TelaOQueRolou:_rodape(altura)
    local largura_botao = Screen:scaleBySize(80)
    local respiro = HorizontalSpan:new{ width = Estilo.espaco * 2 }
    local grupo = HorizontalGroup:new{
        Button:new{
            text = "‹",
            width = largura_botao,
            bordersize = 0,
            enabled = self.pagina > 1,
            show_parent = self,
            callback = function() self:onPaginaAnterior() end,
        },
        respiro,
        TextWidget:new{ text = tostring(self.pagina), face = Estilo.texto() },
        respiro,
        Button:new{
            text = "›",
            width = largura_botao,
            bordersize = 0,
            enabled = self.inicios[self.pagina + 1] ~= nil,
            show_parent = self,
            callback = function() self:onPaginaSeguinte() end,
        },
    }
    local tamanho = grupo:getSize()
    grupo.overlap_offset = {
        math.floor((self.largura - tamanho.w) / 2),
        self.altura - altura + math.floor((altura - tamanho.h) / 2),
    }
    return grupo
end

-- Trocar de página pisca uma vez a tela (flashui) para não deixar fantasma no e-ink.
function TelaOQueRolou:_remontar()
    self[1]:free()
    self:_montar()
    UIManager:setDirty(self, "flashui")
end

function TelaOQueRolou:onShow()
    UIManager:setDirty(self, "full")
end

function TelaOQueRolou:onCloseWidget()
    UIManager:setDirty(nil, "full")
end

function TelaOQueRolou:fechar()
    UIManager:close(self)
end

function TelaOQueRolou:onFechar()
    self:fechar()
    return true
end

function TelaOQueRolou:onTocar()
    return true
end

function TelaOQueRolou:onPaginaSeguinte()
    if self.inicios[self.pagina + 1] then
        self.pagina = self.pagina + 1
        self:_remontar()
    end
    return true
end

function TelaOQueRolou:onPaginaAnterior()
    if self.pagina > 1 then
        self.pagina = self.pagina - 1
        self:_remontar()
    end
    return true
end

function TelaOQueRolou:onArrastar(arg, ges)
    if ges.direction == "west" then
        return self:onPaginaSeguinte()
    elseif ges.direction == "east" then
        return self:onPaginaAnterior()
    elseif ges.direction == "south" then
        self:fechar()
    end
    return true
end

return TelaOQueRolou
