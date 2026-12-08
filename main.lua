local Dispatcher = require("dispatcher")
local Event = require("ui/event")
local N_ = require("fuxico/traducao").ngettext
local InfoMessage = require("ui/widget/infomessage")
local T = require("ffi/util").template
local Trapper = require("ui/trapper")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local util = require("util")
local _ = require("fuxico/traducao")

local AvisoTopo = require("fuxico/componentes/aviso_topo")
local BotaoVoltar = require("fuxico/componentes/botao_voltar")
local Citados = require("fuxico/citados")
local Configuracoes = require("fuxico/configuracoes")
local Impressao = require("fuxico/impressao")
local MaisLida = require("fuxico/mais_lida")
local Marcador = require("fuxico/componentes/marcador")
local GavetaCena = require("fuxico/telas/gaveta_cena")
local GavetaQuemE = require("fuxico/telas/gaveta_quem_e")
local IntegracaoZen = require("fuxico/integracao_zen")
local Memoria = require("fuxico/memoria")
local Menu = require("fuxico/menu")
local PareiAqui = require("fuxico/parei_aqui")
local Parada = require("fuxico/parada")
local Posicao = require("fuxico/posicao")
local Semia = require("fuxico/semia")
local Textos = require("fuxico/componentes/textos")
local TelaMencoes = require("fuxico/telas/tela_mencoes")
local TelaOQueRolou = require("fuxico/telas/tela_o_que_rolou")

-- Quantos nomes guardar já buscados neste livro. Buscar de novo o mesmo nome é na hora.
local NOMES_GUARDADOS = 5
-- Sem memória, só avisa de livro parado a partir desta página.
local PAGINAS_PARA_AVISAR = 15

local Fuxico = WidgetContainer:extend{
    name = "fuxico",
    is_doc_only = true,
}

function Fuxico:init()
    self.buscas = {}
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
    if self.ui.highlight then
        self.ui.highlight:addToHighlightDialog("13_fuxico_quem_e", function(destaque)
            return self:_botaoQuemE(destaque)
        end)
    end
    if self.ui.dictionary and self.ui.dictionary.addToDictButtons then
        self.ui.dictionary:addToDictButtons(self:_botaoDicionario())
        self.ui.dictionary:addToDictButtons(self:_botaoPareiAquiDicionario())
    end
    if self.ui.highlight then
        self.ui.highlight:addToHighlightDialog("14_fuxico_parei_aqui", function(destaque)
            return self:_botaoPareiAqui(destaque)
        end)
    end
    if self.ui.view and self.ui.registerTouchZones then
        self.botao_voltar = BotaoVoltar:new{ ui = self.ui }
        self.aviso_topo = AvisoTopo:new{ ui = self.ui }
        self.marcador = Marcador:new{ ui = self.ui }
        self.botao_mais_lida = BotaoVoltar:new{
            ui = self.ui,
            id = "fuxico_botao_mais_lida",
            rotulo = _("Back to the furthest page read"),
            lado = "esquerda",
            ao_fechar = function() self:_aceitarPaginaAtual() end,
        }
    end
    -- O Zen OS pode carregar depois do Fuxico; onReaderReady tenta de novo.
    IntegracaoZen.aplicar()
end

function Fuxico:onDispatcherRegisterActions()
    Dispatcher:registerAction("fuxico_o_que_rolou",
        { category = "none", event = "FuxicoOQueRolou", title = _("Fuxico: what happened?"), reader = true })
    Dispatcher:registerAction("fuxico_quem_ta_na_cena",
        { category = "none", event = "FuxicoQuemTaNaCena", title = _("Fuxico: who's in the scene?"), reader = true })
    Dispatcher:registerAction("fuxico_ir_parada",
        { category = "none", event = "FuxicoIrParada", title = _("Fuxico: go to where I stopped"), reader = true })
    Dispatcher:registerAction("fuxico_mais_lida",
        { category = "none", event = "FuxicoMaisLida", title = _("Fuxico: go to the furthest page read"), reader = true })
end

function Fuxico:onReaderReady()
    IntegracaoZen.aplicar()
    self.memoria = nil
    if self:_disponivel() then
        local documento = self.ui.document
        local memoria, motivo = Memoria.doLivro(documento.file, function(m)
            return Impressao.confere(documento, m.livro)
        end)
        self.memoria = memoria
        if not memoria and motivo == "outro_livro" then
            UIManager:show(InfoMessage:new{
                text = _("The memory saved for this book belongs to another edition, so Fuxico won't use it."),
                timeout = 6,
            })
        end
        if motivo and motivo ~= "nao_existe" then
            logger.warn("Fuxico: memória recusada:", motivo)
        end
        self.ultima_leitura = self:_ultimaLeituraGuardada()
        self.pagina_vista = self.ui:getCurrentPage()
        self:_avisarParada()
        self:_carregarMaisLida()
        self:_carregarPareiAqui()
    end
end

-- Quando foi a última leitura deste livro. Na primeira vez com o Fuxico, vale a data do arquivo de
-- dados que o KOReader grava ao fechar o livro.
function Fuxico:_ultimaLeituraGuardada()
    local guardada = self.ui.doc_settings:readSetting("fuxico_ultima_leitura")
    if guardada then
        return guardada
    end
    local dados = require("docsettings"):findSidecarFile(self.ui.document.file)
    return dados and lfs.attributes(dados, "modification") or nil
end

-- Só conta como leitura virar de página: abrir o livro e fechar não apaga a parada.
function Fuxico:onPageUpdate(pagina)
    if self.pagina_vista and pagina ~= self.pagina_vista then
        self:_acompanharLeitura(self.pagina_vista, pagina)
        self.pagina_vista = pagina
        self.ultima_leitura = os.time()
    end
end

function Fuxico:onSaveSettings()
    if self.referencia_xp then
        self.ui.doc_settings:saveSetting("fuxico_mais_lida", self.referencia_xp)
    end
    if self.ultima_leitura then
        self.ui.doc_settings:saveSetting("fuxico_ultima_leitura", self.ultima_leitura)
    end
end

-- O livro pode ficar aberto por dias com o aparelho dormindo.
function Fuxico:onResume()
    UIManager:scheduleIn(1, function()
        if self.ui.document then
            self:_avisarParada()
        end
    end)
end

-- Livro parado há dias: avisa ou, se faz muito tempo, abre o "O que rolou?". Uma vez por parada.
function Fuxico:_avisarParada()
    if not self.aviso_topo or self.parada_avisada == self.ultima_leitura then
        return
    end
    local com_memoria = self:_blocoLido() > 0
    -- Sem memória, nas primeiras páginas não há o que lembrar.
    if not com_memoria and self.ui:getCurrentPage() < PAGINAS_PARA_AVISAR then
        return
    end
    local dias = Parada.dias(self.ultima_leitura, os.time())
    local fazer = Parada.oQueFazer(dias, Configuracoes:ler("aviso_parada_dias"))
    if not fazer then
        return
    end
    self.parada_avisada = self.ultima_leitura
    -- Sem memória a tela é simples demais para abrir sozinha.
    if fazer == "abrir" and com_memoria then
        self:oQueRolou()
        return
    end
    self.aviso_topo:mostrar(T(N_("It's been 1 day. What happened?", "It's been %1 days. What happened?", dias), dias),
        _("See"), function() self:oQueRolou() end)
end

function Fuxico:onCloseDocument()
    self.buscas = {}
    self.memoria = nil
    if self.botao_voltar then
        self.botao_voltar:esconder()
    end
    if self.aviso_topo then
        self.aviso_topo:esconder()
    end
    if self.botao_mais_lida then
        self.botao_mais_lida:esconder()
    end
    if self.marcador then
        self.marcador:limpar()
    end
end

function Fuxico:addToMainMenu(menu_items)
    menu_items.fuxico = Menu.itens(self)
end

-- "Parei de ler aqui": guarda a palavra e a destaca até a pessoa ir para a próxima tela.
function Fuxico:_botaoPareiAqui(destaque)
    return {
        text = _("I stopped reading here"),
        show_in_highlight_dialog_func = function()
            return destaque.selected_text ~= nil and self.marcador ~= nil and self:_disponivel()
        end,
        callback = function()
            local selecao = destaque.selected_text
            destaque:onClose()
            self:pareiAqui(selecao.pos0, selecao.pos1)
        end,
    }
end

function Fuxico:_botaoPareiAquiDicionario()
    return {
        id = "fuxico_parei_aqui",
        text = _("I stopped reading here"),
        conditional = true,
        show_func = function(janela)
            local selecao = janela.highlight and janela.highlight.selected_text
            return not janela.is_wiki and selecao ~= nil and selecao.pos0 ~= nil
                and self.marcador ~= nil and self:_disponivel()
        end,
        callback = function(janela)
            local selecao = janela.highlight.selected_text
            janela:onClose()
            self:pareiAqui(selecao.pos0, selecao.pos1)
        end,
    }
end

function Fuxico:pareiAqui(pos0, pos1)
    if not self.marcador or not pos0 then
        return
    end
    pos1 = pos1 or pos0
    self.marcador:definir(pos0, pos1)
    self.ui.doc_settings:saveSetting("fuxico_parei_aqui", { pos0 = pos0, pos1 = pos1 })
    UIManager:show(InfoMessage:new{
        text = _("Marked. This word will be highlighted when you come back."),
        timeout = 3,
    })
end

-- Página da palavra marcada, ou nil se não houver marca ou ela não servir mais neste livro.
function Fuxico:_paginaDaMarca()
    local pos0 = self.marcador and self.marcador.pos0
    if not pos0 then
        return nil
    end
    local documento = self.ui.document
    local ok, pagina = pcall(documento.getPageFromXPointer, documento, pos0)
    return ok and pagina or nil
end

function Fuxico:_esquecerMarca()
    self.marcador:limpar()
    self.ui.doc_settings:delSetting("fuxico_parei_aqui")
end

function Fuxico:_carregarPareiAqui()
    local salva = self.marcador and self.ui.doc_settings:readSetting("fuxico_parei_aqui")
    if not salva or not salva.pos0 then
        return
    end
    self.marcador:definir(salva.pos0, salva.pos1)
    local pagina = self:_paginaDaMarca()
    if not pagina then
        self:_esquecerMarca()
        return
    end
    if PareiAqui.situacao(pagina, self.ui:getCurrentPage()) == "fora" and self.aviso_topo then
        self.aviso_topo:mostrar(T(_("You stopped on page %1."), pagina), _("Go"), function() self:irParada() end)
    end
end

function Fuxico:irParada()
    local pos0 = self.marcador and self.marcador.pos0
    if not pos0 then
        UIManager:show(InfoMessage:new{ text = _("You haven't marked where you stopped in this book.") })
        return
    end
    if self.aviso_topo then
        self.aviso_topo:esconder()
    end
    self.ui.link:addCurrentLocationToStack()
    self.ui.rolling:onGotoXPointer(pos0, pos0)
end

function Fuxico:onFuxicoIrParada()
    self:irParada()
    return true
end

-- Página mais lida: a mais avançada que a pessoa de fato leu, guardada como posição no texto
-- (para sobreviver a mudar a fonte). Pular para longe dela oferece um botão para voltar.
function Fuxico:_carregarMaisLida()
    self.total_paginas = self.ui.document:getPageCount()
    self.referencia_xp = self.ui.doc_settings:readSetting("fuxico_mais_lida") or self.ui.document:getXPointer()
end

function Fuxico:_paginaDaReferencia()
    local xp = self.referencia_xp
    if not xp then
        return nil
    end
    local documento = self.ui.document
    local ok, pagina = pcall(documento.getPageFromXPointer, documento, xp)
    return ok and pagina or nil
end

function Fuxico:_acompanharLeitura(anterior, pagina)
    local documento = self.ui.document
    local total = documento:getPageCount()
    -- Mudou a fonte ou a margem: os números das páginas não são mais os mesmos, então não é pulo.
    if total ~= self.total_paginas then
        self.total_paginas = total
        return
    end
    local referencia = self:_paginaDaReferencia()
    local nova, acao = MaisLida.avaliar(referencia, anterior, pagina)
    if nova ~= referencia then
        self.referencia_xp = documento:getXPointer()
    end
    if self.botao_mais_lida then
        if acao == "voltar" and Configuracoes:ler("mostrar_botao_mais_lida") then
            self.botao_mais_lida:mostrar(nil, function() self:irMaisLida() end)
        elseif self.botao_mais_lida:visivel() and MaisLida.chegou(self:_paginaDaReferencia(), pagina) then
            self.botao_mais_lida:esconder()
        end
    end
    if PareiAqui.deveLimpar(self:_paginaDaMarca(), pagina) then
        self:_esquecerMarca()
    end
end

-- O ✕ do botão: a página de agora passa a ser a de referência.
function Fuxico:_aceitarPaginaAtual()
    self.referencia_xp = self.ui.document:getXPointer()
end

function Fuxico:irMaisLida()
    if not self.referencia_xp then
        return
    end
    if self.botao_mais_lida then
        self.botao_mais_lida:esconder()
    end
    self.ui.link:addCurrentLocationToStack()
    self.ui.rolling:onGotoXPointer(self.referencia_xp, self.referencia_xp)
end

function Fuxico:onFuxicoMaisLida()
    self:irMaisLida()
    return true
end

function Fuxico:_disponivel()
    return self.ui.rolling ~= nil and self.ui.document ~= nil
end

-- Último bloco da memória já lido por inteiro, pelo topo da página atual.
function Fuxico:_blocoLido()
    if not self.memoria then
        return 0
    end
    local documento = self.ui.document
    local na_ultima = self.ui:getCurrentPage() >= documento:getPageCount()
    return Memoria.blocoLido(self.memoria, Posicao.atual(documento), na_ultima)
end

-- O que a memória sabe de quem tem esse nome, até onde a pessoa leu. Vazio sem memória.
function Fuxico:_fichas(texto)
    local fichas = {}
    local n = self:_blocoLido()
    if n == 0 then
        return fichas
    end
    local blocos = self.memoria.blocos
    for _, visto in ipairs(Memoria.procurar(self.memoria, texto, n)) do
        if visto.ficha then
            visto.atualizada_em = blocos[visto.ficha.bloco].capitulos[2]
            visto.primeira_vez_em = blocos[visto.desde_bloco].capitulos[1]
            visto.mais_com = Memoria.apareceMaisCom(self.memoria, visto.id, n)
            for _, ficha in ipairs(visto.fichas) do
                ficha.capitulo = blocos[ficha.bloco].capitulos[2]
            end
            visto.fichas = Memoria.resumirHistorico(visto.fichas)
            table.insert(fichas, visto)
        end
    end
    return fichas
end

function Fuxico:_botaoQuemE(destaque)
    return {
        text = _("Who is this?"),
        show_in_highlight_dialog_func = function()
            return destaque.selected_text ~= nil and self:_mostrarBotao(destaque.selected_text.text)
        end,
        callback = function()
            local texto = util.cleanupSelectedText(destaque.selected_text.text)
            local corte = destaque.selected_text.pos0
            destaque:onClose()
            self:quemE(texto, corte)
        end,
    }
end

function Fuxico:_mostrarBotao(texto)
    if not self:_disponivel() or not texto or texto == "" then
        return false
    end
    if not Configuracoes:ler("so_nomes_proprios") then
        return true
    end
    -- Com memória, vale também quem não tem nome próprio ("o padeiro").
    return Semia.pareceNome(texto) or #self:_fichas(texto) > 0
end

function Fuxico:_botaoDicionario()
    return {
        id = "fuxico_quem_e",
        text = _("Who is this?"),
        conditional = true,
        show_func = function(janela)
            return not janela.is_wiki and self:_mostrarBotao(janela.word)
        end,
        callback = function(janela)
            local texto = util.cleanupSelectedText(janela.word)
            local selecao = janela.highlight and janela.highlight.selected_text
            local corte = selecao and selecao.pos0 or self.ui.document:getXPointer()
            janela:onClose()
            self:quemE(texto, corte)
        end,
    }
end

-- Busca guardada: a lista de resultados do livro inteiro para esse nome, ou nil.
function Fuxico:_buscaGuardada(chave)
    for i, busca in ipairs(self.buscas) do
        if busca.chave == chave then
            table.remove(self.buscas, i)
            table.insert(self.buscas, 1, busca)
            return busca.resultados
        end
    end
end

function Fuxico:_guardarBusca(chave, resultados)
    table.insert(self.buscas, 1, { chave = chave, resultados = resultados })
    while #self.buscas > NOMES_GUARDADOS do
        table.remove(self.buscas)
    end
end

-- Com memória, a ficha aparece na hora, e a busca no livro só roda se pedirem (`procurar`).
function Fuxico:quemE(texto, corte, forcar, procurar)
    if self.botao_voltar then
        self.botao_voltar:esconder()
    end
    local fichas = self:_fichas(texto)
    Trapper:wrap(function()
        local documento = self.ui.document
        local chave = Semia.chave(texto)
        local resultados = self:_buscaGuardada(chave)
        if not resultados and #fichas > 0 and not procurar then
            self:_mostrarGaveta({ nome = Semia.limpar(texto), sem_busca = true, fichas = fichas }, texto, corte, true)
            return
        end
        if not resultados then
            -- Cartão no meio da tela, como os avisos do KOReader. Tocar nele cancela a busca.
            local aviso = InfoMessage:new{
                text = T(_("Looking for mentions of “%1”…\n\nTap to cancel."), texto),
                show_icon = false,
                alignment = "center",
            }
            UIManager:show(aviso)
            UIManager:forceRePaint()
            local completo
            completo, resultados = Trapper:dismissableRunInSubprocess(function()
                return Semia.buscarNoLivro(documento, texto)
            end, aviso)
            if not completo then
                return
            end
            -- O Trapper não fecha um aviso que não é dele. Tira o callback de cancelar antes
            -- de fechar, senão fechar o aviso tentaria cancelar uma busca que já acabou.
            aviso.dismiss_callback = nil
            UIManager:close(aviso)
            self:_guardarBusca(chave, resultados or {})
        end
        local resultado = Semia.montar(self:_contexto(), texto, resultados, corte)
        resultado.fichas = fichas
        forcar = forcar or #fichas > 0
        if resultado.total == 0 then
            UIManager:show(InfoMessage:new{ text = _("No mentions found up to this point.") })
            return
        end
        if Configuracoes:ler("abrir_tela_completa") and #fichas == 0 and (resultado.parece_nome or forcar or not Configuracoes:ler("so_nomes_proprios")) then
            self:_mostrarTela(resultado)
        else
            self:_mostrarGaveta(resultado, texto, corte, forcar)
        end
    end)
end

function Fuxico:_contexto()
    local documento = self.ui.document
    local toc = self.ui.toc
    return {
        comparar = function(a, b) return documento:compareXPointers(a, b) end,
        pagina = function(xp) return documento:getPageFromXPointer(xp) end,
        capitulo = function(xp) return toc and toc:getTocTitleByPage(xp) or "" end,
        pagina_atual = self.ui:getCurrentPage(),
        total_paginas = documento:getPageCount(),
    }
end

function Fuxico:_mostrarGaveta(resultado, texto, corte, forcar)
    UIManager:show(GavetaQuemE:new{
        resultado = resultado,
        forcar = forcar,
        ao_ir = function(mencao)
            self:_irPara(mencao, resultado, function()
                self:_mostrarGaveta(resultado, texto, corte, forcar)
            end)
        end,
        ao_ver_todas = function() self:_mostrarTela(resultado) end,
        ao_procurar = function() self:quemE(texto, corte, forcar, true) end,
        ao_dicionario = function() self.ui.dictionary:onLookupWord(texto) end,
        ao_buscar = function() self.ui.search:onShowFulltextSearchInput(texto) end,
        ao_mostrar_mesmo_assim = function() self:_mostrarGaveta(resultado, texto, corte, true) end,
    })
end

function Fuxico:_mostrarTela(resultado, ordem, pagina)
    UIManager:show(TelaMencoes:new{
        resultado = resultado,
        ordem = ordem,
        pagina_inicial = pagina,
        ao_ir = function(mencao, onde)
            self:_irPara(mencao, resultado, function()
                self:_mostrarTela(resultado, onde.ordem, onde.pagina)
            end)
        end,
    })
end

-- Pula para a menção e deixa o botão "‹ Menções de X" para voltar à lista de onde veio.
function Fuxico:_irPara(mencao, resultado, reabrir)
    self:_fecharRolou()
    self.ui.link:addCurrentLocationToStack()
    self.ui.rolling:onGotoXPointer(mencao.xp, mencao.xp)
    if self.botao_voltar then
        self.botao_voltar:mostrar(resultado.nome, reabrir)
    end
end

-- Texto do começo de uma página até uma posição, ou "" se não houver.
function Fuxico:_textoEntre(pagina, ate)
    local documento = self.ui.document
    local inicio = documento:getPageXPointer(math.max(1, pagina))
    local ordem = inicio and ate and documento:compareXPointers(inicio, ate)
    return ordem == 1 and documento:getTextFromXPointers(inicio, ate) or ""
end

-- Páginas em que começam o capítulo atual e o anterior. Sem sumário, 15 e 30 páginas atrás.
function Fuxico:_paginasDeCapitulo(pagina)
    local toc = self.ui.toc
    local capitulo = toc and (toc:isChapterStart(pagina) and pagina or toc:getPreviousChapter(pagina))
    if not capitulo then
        return math.max(1, pagina - 15), math.max(1, pagina - 30)
    end
    return capitulo, toc:getPreviousChapter(capitulo) or capitulo
end

function Fuxico:onFuxicoQuemTaNaCena()
    self:quemTaNaCena()
    return true
end

-- Abre o "Quem tá na cena?" da página aberta.
function Fuxico:quemTaNaCena()
    if not self:_disponivel() then
        return
    end
    local documento = self.ui.document
    local pagina = self.ui:getCurrentPage()
    -- Vai até o fim da página aberta, que já está à vista. Na última página, até o topo dela.
    local fim = pagina < documento:getPageCount() and documento:getPageXPointer(pagina + 1) or documento:getXPointer()
    local texto = documento:compareXPointers(documento:getXPointer(), fim) == 1
        and documento:getTextFromXPointers(documento:getXPointer(), fim) or ""
    local capitulo, anterior = self:_paginasDeCapitulo(pagina)
    local nomes = Citados.presentes(texto, Citados.nomes(self:_textoEntre(anterior, fim), 60))
    local n = self:_blocoLido()
    local cena
    if n > 0 then
        cena = Memoria.cena(self.memoria, n, texto, nomes)
    else
        cena = { sem_memoria = true, nomes = nomes, citados = Citados.nomes(self:_textoEntre(capitulo, fim), 6) }
    end
    local toc = self.ui.toc
    local partes = { T(_("up to page %1"), pagina) }
    local titulo = Textos.capituloCurto(toc and toc:getTocTitleByPage(pagina) or "")
    if titulo ~= "" then
        table.insert(partes, 1, titulo)
    end
    cena.subtitulo = table.concat(partes, " · ")
    if #nomes == 0 and n == 0 and #cena.citados == 0 then
        UIManager:show(InfoMessage:new{ text = _("No names found on this page or in this chapter so far.") })
        return
    end
    UIManager:show(GavetaCena:new{
        cena = cena,
        ao_personagem = function(nome)
            self:quemE(nome, fim, true)
        end,
    })
end

-- Sem memória (ou antes do primeiro bloco): o trecho logo antes da página e os nomes mais citados
-- do capítulo anterior até aqui. Tudo sai do próprio livro.
function Fuxico:_rolouSemMemoria()
    local documento = self.ui.document
    local pagina = self.ui:getCurrentPage()
    if pagina <= 1 then
        return nil
    end
    local aqui = documento:getXPointer()
    local trecho = Citados.trecho(self:_textoEntre(pagina - 2, aqui))
    if trecho == "" then
        return nil
    end
    local _capitulo, anterior = self:_paginasDeCapitulo(pagina)
    return {
        sem_memoria = true,
        trecho = trecho,
        citados = Citados.nomes(self:_textoEntre(anterior, aqui)),
    }
end

function Fuxico:_fecharRolou()
    if self.tela_rolou then
        UIManager:close(self.tela_rolou)
        self.tela_rolou = nil
    end
end

function Fuxico:onFuxicoOQueRolou()
    self:oQueRolou()
    return true
end

-- Abre o "O que rolou?" até o último bloco lido.
function Fuxico:oQueRolou()
    if self.aviso_topo then
        self.aviso_topo:esconder()
    end
    local n = self:_blocoLido()
    local rolou = self.memoria and Memoria.oQueRolou(self.memoria, n)
    if not rolou and self:_disponivel() then
        rolou = self:_rolouSemMemoria()
    end
    if not rolou then
        UIManager:show(InfoMessage:new{
            text = _("You're still in the first pages. Come back after reading a bit more."),
        })
        return
    end
    local toc = self.ui.toc
    local pagina = self.ui:getCurrentPage()
    rolou.titulo_livro = self.ui.doc_props and self.ui.doc_props.display_title or (self.memoria and self.memoria.livro.titulo)
    rolou.capitulo = toc and toc:getTocTitleByPage(pagina) or ""
    rolou.percentual = math.floor(pagina * 100 / math.max(1, self.ui.document:getPageCount()))
    -- Memória feita pela metade: avisa que a história contada para antes de onde a pessoa está.
    if not rolou.sem_memoria and n == #self.memoria.blocos and pagina < self.ui.document:getPageCount() then
        rolou.memoria_ate = self.memoria.blocos[n].capitulos[2]
    end
    local comeco = toc and not toc:isChapterStart(pagina) and toc:getPreviousChapter(pagina)
    self:_fecharRolou()
    self.tela_rolou = TelaOQueRolou:new{
        rolou = rolou,
        ao_personagem = function(nome)
            self:quemE(nome, self.ui.document:getXPointer(), true)
        end,
        ao_comeco_do_capitulo = comeco and function()
            self.ui.link:addCurrentLocationToStack()
            self.ui:handleEvent(Event:new("GotoPage", comeco))
        end or nil,
    }
    UIManager:show(self.tela_rolou)
end

return Fuxico
