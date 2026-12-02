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
-- titulo_livro, capitulo e percentual. Tudo em tópicos. A história inteira fica atrás de um botão,
-- para a primeira página ter só o que ajuda a retomar. Se não couber, passa com ‹ e ›.
local TOPICOS_POR_CARTAO = 3

local TelaOQueRolou = InputContainer:extend{
    rolou = nil,
    ao_personagem = nil,
    ao_comeco_do_capitulo = nil,
    pagina = 1,
    historia = false, -- mostrando a história inteira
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
        title = self.historia and _("The story so far") or _("What happened?"),
        subtitle = table.concat(partes, " · "),
        close_callback = function() self:onFechar() end,
        show_parent = self,
    }
end

function TelaOQueRolou:_rotulo(texto)
    return TextWidget:new{
        text = texto,
        face = Estilo.texto(),
        bold = true,
        max_width = self.interno,
    }
end

function TelaOQueRolou:_pilula(pessoa)
    return Button:new{
        text = pessoa.curto,
        radius = Estilo.raio_pilula,
        bordersize = Estilo.borda_forte,
        text_font_bold = false,
        text_font_size = 20,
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

function TelaOQueRolou:_cartao(titulo, topicos, notas)
    return CartaoIA:new{ largura = self.interno, titulo = titulo, topicos = topicos, notas = notas }
end

-- Botões sempre à vista, no pé da tela, em qualquer página.
function TelaOQueRolou:_barra()
    local botoes = {}
    if self.historia then
        table.insert(botoes, { _("Back"), function() self:_mudarPara(false) end })
    else
        table.insert(botoes, { _("Read the story so far"), function() self:_mudarPara(true) end })
        if self.ao_comeco_do_capitulo then
            table.insert(botoes, { _("Start of the chapter"), function()
                self:fechar()
                self.ao_comeco_do_capitulo()
            end })
        end
    end
    local largura = math.floor((self.interno - (#botoes - 1) * Estilo.espaco) / #botoes)
    local grupo = HorizontalGroup:new{}
    for i, botao in ipairs(botoes) do
        if i > 1 then
            table.insert(grupo, HorizontalSpan:new{ width = Estilo.espaco })
        end
        table.insert(grupo, Button:new{
            text = botao[1],
            width = largura,
            radius = Estilo.raio_pilula,
            bordersize = Estilo.borda_forte,
            text_font_bold = false,
            show_parent = self,
            callback = botao[2],
        })
    end
    return grupo
end

-- Troca entre a tela principal e a história inteira.
function TelaOQueRolou:_mudarPara(historia)
    self.historia = historia
    self.pagina = 1
    self.inicios = { 1 }
    self:_remontar()
end

-- Cada seção é uma função que monta o widget, para montar só as da página.
function TelaOQueRolou:_secoes()
    if self.historia then
        return self:_secoesDaHistoria()
    end
    local r = self.rolou
    local secoes = {}
    -- Só o último trecho: o resto está na história inteira.
    local trecho = r.trechos[#r.trechos]
    if trecho then
        table.insert(secoes, function()
            local onde = Textos.capituloCurto(trecho.capitulo)
            return self:_cartao(onde ~= "" and T(_("Recently · %1"), onde) or _("Recently"), Textos.topicos(trecho.texto),
                self:_ateOnde())
        end)
    end
    if #r.fios > 0 then
        table.insert(secoes, function() return self:_cartao(_("Loose threads"), r.fios) end)
    end
    if #r.pessoas > 0 then
        table.insert(secoes, function() return self:_comRotulo(_("Who's in the scene?"), self:_pilulas(r.pessoas)) end)
    end
    if #r.lugares > 0 then
        table.insert(secoes, function() return self:_comRotulo(_("Where"), self:_pilulas(r.lugares)) end)
    end
    return secoes
end

function TelaOQueRolou:_ateOnde()
    local ate = self.rolou.memoria_ate
    return ate and ate ~= "" and { T(_("The memory goes up to: %1"), Textos.capituloCurto(ate)) } or nil
end

-- A história em cartões de poucos tópicos, para caberem inteiros na página.
function TelaOQueRolou:_secoesDaHistoria()
    local topicos = Textos.topicos(self.rolou.ate_aqui)
    local secoes = {}
    for inicio = 1, #topicos, TOPICOS_POR_CARTAO do
        local fim = math.min(inicio + TOPICOS_POR_CARTAO - 1, #topicos)
        table.insert(secoes, function()
            local parte = {}
            for i = inicio, fim do
                table.insert(parte, topicos[i])
            end
            return self:_cartao(nil, parte, fim == #topicos and self:_ateOnde() or nil)
        end)
    end
    return secoes
end

function TelaOQueRolou:_montar()
    local cabecalho = self:_cabecalho()
    local rodape_altura = Screen:scaleBySize(48)
    local barra = self:_barra()
    local barra_altura = barra:getSize().h
    local livre = self.altura - cabecalho:getSize().h - rodape_altura - barra_altura - 2 * Estilo.espaco
    local secoes = self:_secoes()
    local corpo = VerticalGroup:new{ align = "left", VerticalSpan:new{ width = Estilo.espaco } }
    local ocupado = 0
    local inicio = self.inicios[self.pagina]
    local ultima = inicio - 1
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
    barra.overlap_offset = { Estilo.margem, self.altura - rodape_altura - barra_altura }
    table.insert(partes, barra)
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

-- Na história inteira, fechar volta para a tela principal.
function TelaOQueRolou:onFechar()
    if self.historia then
        self:_mudarPara(false)
    else
        self:fechar()
    end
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
        return self:onFechar()
    end
    return true
end

return TelaOQueRolou
