local BottomContainer = require("ui/widget/container/bottomcontainer")
local Button = require("ui/widget/button")
local ButtonTable = require("ui/widget/buttontable")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LineWidget = require("ui/widget/linewidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextViewer = require("ui/widget/textviewer")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Screen = Device.screen
local T = require("ffi/util").template
local _ = require("fuxico/traducao")
local N_ = _.ngettext

local Cartao = require("fuxico/componentes/cartao")
local CartaoIA = require("fuxico/componentes/cartao_ia")
local Configuracoes = require("fuxico/configuracoes")
local Estilo = require("fuxico/componentes/estilo")
local LinhaDoTempo = require("fuxico/componentes/linha_do_tempo")
local Semia = require("fuxico/semia")

local GavetaQuemE = InputContainer:extend{
    resultado = nil,
    forcar = false,
    ao_ir = nil,
    ao_ver_todas = nil,
    ao_procurar = nil,
    ao_dicionario = nil,
    ao_buscar = nil,
    ao_mostrar_mesmo_assim = nil,
}

local function rotulo(texto, largura)
    return TextWidget:new{
        text = texto,
        face = Estilo.pequeno(),
        fgcolor = Estilo.cinza_escuro,
        bold = true,
        max_width = largura,
    }
end

local function linhaPequena(texto, largura)
    return TextBoxWidget:new{
        text = texto,
        face = Estilo.pequeno(),
        fgcolor = Estilo.cinza_escuro,
        width = largura,
    }
end

local function espaco(altura)
    return VerticalSpan:new{ width = altura or Estilo.espaco }
end

-- "Capítulo 4" fica como está; um título que é só número vira "cap. 4".
local function capituloCurto(titulo)
    local numero = titulo:match("^%s*([%dIVXLC]+)%.?%s*$")
    return numero and T(_("ch. %1"), numero) or titulo
end

function GavetaQuemE.distancia(paginas)
    if paginas <= 0 then
        return _("on this page")
    end
    return T(N_("1 page ago", "%1 pages ago", paginas), paginas)
end

function GavetaQuemE.ondeEsta(resultado, mencao)
    local capitulo = Semia.capitulo(resultado, mencao)
    if capitulo ~= "" then
        return capituloCurto(capitulo)
    end
    return T(_("page %1"), mencao.pagina)
end

function GavetaQuemE:init()
    self.largura_tela = Screen:getWidth()
    self.altura_tela = Screen:getHeight()
    local largura = self.largura_tela
    local interno = largura - 2 * (Estilo.borda_forte + Estilo.margem)

    local conteudo = VerticalGroup:new{ align = "left" }
    table.insert(conteudo, CenterContainer:new{
        dimen = Geom:new{ w = interno, h = Screen:scaleBySize(12) },
        LineWidget:new{ dimen = Geom:new{ w = Screen:scaleBySize(36), h = Screen:scaleBySize(4) } },
    })
    self.fichas = self.resultado.fichas or {}
    table.insert(conteudo, self:_titulo(interno))

    local so_nomes = Configuracoes:ler("so_nomes_proprios")
    if so_nomes and not self.forcar and not self.resultado.parece_nome then
        self:_montarNaoPareceNome(conteudo, interno)
    else
        if #self.fichas > 0 then
            self:_montarFichas(conteudo, interno)
        end
        if self.resultado.sem_busca then
            self:_montarProcurar(conteudo, interno)
        else
            self:_montarMencoes(conteudo, interno)
        end
    end

    self.gaveta = FrameContainer:new{
        bordersize = Estilo.borda_forte,
        radius = Estilo.raio_gaveta,
        padding = Estilo.margem,
        margin = 0,
        background = Estilo.branco,
        conteudo,
    }
    self[1] = BottomContainer:new{
        dimen = Geom:new{ x = 0, y = 0, w = self.largura_tela, h = self.altura_tela },
        self.gaveta,
    }

    local tela_inteira = Geom:new{ x = 0, y = 0, w = self.largura_tela, h = self.altura_tela }
    self.ges_events = {
        TocarFora = { GestureRange:new{ ges = "tap", range = tela_inteira } },
        SegurarFora = { GestureRange:new{ ges = "hold", range = tela_inteira } },
        Arrastar = { GestureRange:new{ ges = "swipe", range = tela_inteira } },
    }
    if Device:hasKeys() then
        self.key_events = { Fechar = { { Device.input.group.Back } } }
    end
end

local function nomeDoTipo(tipo)
    if tipo == "lugar" then
        return _("place")
    elseif tipo == "animal" then
        return _("animal")
    end
    return _("person")
end

-- O nome tocado ou, com uma ficha só, o nome dela com o tipo ao lado.
function GavetaQuemE:_titulo(interno)
    local ficha = #self.fichas == 1 and self.fichas[1]
    local nome = ficha and ficha.nome or self.resultado.nome
    if not ficha then
        return TextWidget:new{ text = nome, face = Estilo.titulo(), bold = true, max_width = interno }
    end
    local tipo = TextWidget:new{ text = nomeDoTipo(ficha.tipo), face = Estilo.pequeno(), fgcolor = Estilo.cinza_escuro }
    return HorizontalGroup:new{
        TextWidget:new{
            text = (nome:gsub("^%l", string.upper)),
            face = Estilo.titulo(),
            bold = true,
            max_width = interno - Estilo.espaco - tipo:getSize().w,
        },
        HorizontalSpan:new{ width = Estilo.espaco },
        tipo,
    }
end

-- Um cartão por personagem com esse nome; quase sempre um só.
function GavetaQuemE:_montarFichas(conteudo, interno)
    for i, f in ipairs(self.fichas) do
        local titulo = _("Who it is, so far")
        if #self.fichas > 1 then
            titulo = f.nome .. " · " .. nomeDoTipo(f.tipo)
        end
        if #f.apelidos > 0 and #self.fichas == 1 then
            table.insert(conteudo, linhaPequena(T(_("also: %1"), table.concat(f.apelidos, ", ")), interno))
        end
        local notas, quando = {}, {}
        if f.atualizada_em ~= "" then
            table.insert(quando, T(_("updated: %1"), capituloCurto(f.atualizada_em)))
        end
        if f.primeira_vez_em ~= "" then
            table.insert(quando, T(_("first seen: %1"), capituloCurto(f.primeira_vez_em)))
        end
        if #quando > 0 then
            table.insert(notas, table.concat(quando, " · "))
        end
        if #f.mais_com > 0 then
            table.insert(notas, T(_("appears most with: %1"), table.concat(f.mais_com, ", ")))
        end
        table.insert(conteudo, espaco())
        table.insert(conteudo, CartaoIA:new{
            largura = interno,
            titulo = titulo,
            texto = f.ficha.quem_e_ate_aqui,
            notas = notas,
        })
        if #f.fichas > 1 and #self.fichas == 1 then
            table.insert(conteudo, espaco(Estilo.espaco_pequeno))
            table.insert(conteudo, self:_botao(T(_("How this changed (%1)"), #f.fichas), interno, function()
                self:_mostrarHistorico(f)
            end))
        end
        if i == 3 then
            break
        end
    end
end

function GavetaQuemE:_mostrarHistorico(f)
    local partes = {}
    for i = #f.fichas, 1, -1 do
        local ficha = f.fichas[i]
        local onde = ficha.capitulo ~= "" and capituloCurto(ficha.capitulo) .. "\n" or ""
        table.insert(partes, onde .. ficha.quem_e_ate_aqui)
    end
    local historico
    historico = TextViewer:new{
        title = f.nome,
        text = table.concat(partes, "\n\n"),
        justified = false,
        add_default_buttons = false,
        buttons_table = { { { text = _("Close"), id = "close", callback = function()
            UIManager:close(historico)
        end } } },
    }
    UIManager:show(historico)
end

function GavetaQuemE:_botao(texto, interno, ao_tocar)
    return Button:new{
        text = texto,
        width = interno,
        radius = Estilo.raio_pilula,
        bordersize = Estilo.borda_forte,
        text_font_bold = false,
        show_parent = self,
        callback = ao_tocar,
    }
end

-- Com ficha e sem busca feita, procurar no livro é opcional: leva alguns segundos.
function GavetaQuemE:_montarProcurar(conteudo, interno)
    table.insert(conteudo, espaco())
    table.insert(conteudo, self:_botao(_("Look for mentions in the book"), interno, function()
        self:fechar()
        self.ao_procurar()
    end))
end

function GavetaQuemE:_montarNaoPareceNome(conteudo, interno)
    table.insert(conteudo, espaco())
    table.insert(conteudo, TextBoxWidget:new{
        text = _("Doesn't look like a name"),
        face = Estilo.texto(),
        bold = true,
        width = interno,
    })
    table.insert(conteudo, espaco(Estilo.espaco_pequeno))
    local motivo = self.resultado.pela_lista
        and _("This word only appears at the start of sentences in this book, and it's a common word, so it's probably not a name.")
        or _("In the middle of sentences, this word usually appears in lowercase, so it's probably not a name.")
    table.insert(conteudo, linhaPequena(motivo, interno))
    table.insert(conteudo, espaco())
    table.insert(conteudo, ButtonTable:new{
        width = interno,
        show_parent = self,
        buttons = {
            {
                { text = _("Dictionary"), callback = function() self:fechar(); self.ao_dicionario() end },
                { text = _("Search"), callback = function() self:fechar(); self.ao_buscar() end },
            },
            {
                { text = _("Show anyway"), callback = function() self:fechar(); self.ao_mostrar_mesmo_assim() end },
            },
        },
    })
end

function GavetaQuemE:_montarMencoes(conteudo, interno)
    local r = self.resultado
    local partes = { T(N_("1 mention", "%1 mentions", r.total), r.total) }
    if r.primeira and Semia.capitulo(r, r.primeira) ~= "" then
        table.insert(partes, T(_("since %1"), capituloCurto(Semia.capitulo(r, r.primeira))))
    end
    if r.pagina_atual then
        table.insert(partes, T(_("up to page %1"), r.pagina_atual))
    end
    if #self.fichas > 0 then
        table.insert(conteudo, espaco())
    end
    table.insert(conteudo, linhaPequena(table.concat(partes, " · "), interno))

    local anterior = r.anterior
    local sumico = anterior and r.atual and r.pagina_atual and (r.pagina_atual - anterior.pagina)
    if sumico and sumico >= Configuracoes:ler("aviso_sumico_paginas") then
        table.insert(conteudo, espaco())
        table.insert(conteudo, FrameContainer:new{
            bordersize = 0,
            radius = Estilo.raio_cartao,
            padding = Estilo.espaco,
            background = Estilo.preto,
            TextBoxWidget:new{
                text = T(_("Missing for %1 pages. Last time: %2."), sumico, GavetaQuemE.ondeEsta(r, anterior)),
                face = Estilo.texto(),
                fgcolor = Estilo.branco,
                bgcolor = Estilo.preto,
                width = interno - 2 * Estilo.espaco,
            },
        })
    end

    if Configuracoes:ler("mostrar_miniatura") and r.total > 0 then
        local posicoes = {}
        for __, m in ipairs(r.mencoes) do
            table.insert(posicoes, Semia.posicao(r, m.pagina))
        end
        table.insert(conteudo, espaco())
        table.insert(conteudo, LinhaDoTempo:new{
            largura = interno,
            posicoes = posicoes,
            atual = Semia.posicao(r, r.pagina_atual),
        })
    end

    table.insert(conteudo, espaco())
    if anterior then
        table.insert(conteudo, rotulo(_("Before this one, the last time"), interno))
        table.insert(conteudo, espaco(Estilo.espaco_pequeno))
        table.insert(conteudo, self:_cartao(anterior, interno, true,
            GavetaQuemE.distancia((r.pagina_atual or anterior.pagina) - anterior.pagina)))
    else
        table.insert(conteudo, linhaPequena(_("This is the first mention."), interno))
    end

    -- Com ficha, a primeira aparição fica só na tela completa.
    if #self.fichas == 0 and r.primeira and r.primeira ~= anterior and r.primeira ~= r.mencoes[r.atual or 0] then
        table.insert(conteudo, espaco())
        table.insert(conteudo, rotulo(_("First appearance"), interno))
        table.insert(conteudo, espaco(Estilo.espaco_pequeno))
        table.insert(conteudo, self:_cartao(r.primeira, interno, false, T(_("page %1"), r.primeira.pagina)))
    end

    if r.total > 1 then
        table.insert(conteudo, espaco())
        table.insert(conteudo, self:_botao(T(N_("See the mention", "See all %1 mentions", r.total), r.total), interno, function()
            self:fechar()
            self.ao_ver_todas()
        end))
    end
end

function GavetaQuemE:_cartao(mencao, interno, forte, direita)
    return Cartao:new{
        largura = interno,
        antes = mencao.antes,
        nome = mencao.trecho,
        depois = mencao.depois,
        rodape_esquerda = Semia.capitulo(self.resultado, mencao) ~= "" and capituloCurto(mencao.capitulo) or nil,
        rodape_direita = direita,
        forte = forte,
        ao_tocar = function()
            self:fechar()
            self.ao_ir(mencao)
        end,
    }
end

function GavetaQuemE:_areaGaveta()
    return self[1]:contentRange()
end

function GavetaQuemE:onShow()
    UIManager:setDirty(self, function()
        return "ui", self:_areaGaveta()
    end)
end

function GavetaQuemE:onCloseWidget()
    local area = self:_areaGaveta()
    UIManager:setDirty(nil, function()
        return "flashui", area
    end)
end

function GavetaQuemE:fechar()
    UIManager:close(self)
end

function GavetaQuemE:onTocarFora(arg, ges)
    if ges.pos:notIntersectWith(self:_areaGaveta()) then
        self:fechar()
    end
    return true
end

function GavetaQuemE:onSegurarFora()
    return true
end

function GavetaQuemE:onArrastar(arg, ges)
    if ges.direction == "south" then
        self:fechar()
    end
    return true
end

function GavetaQuemE:onFechar()
    self:fechar()
    return true
end

return GavetaQuemE
