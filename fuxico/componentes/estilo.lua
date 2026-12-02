local Blitbuffer = require("ffi/blitbuffer")
local Font = require("ui/font")
local Screen = require("device").screen
local Size = require("ui/size")

local Estilo = {
    preto = Blitbuffer.COLOR_BLACK,
    branco = Blitbuffer.COLOR_WHITE,
    cinza = Blitbuffer.COLOR_GRAY,
    cinza_escuro = Blitbuffer.COLOR_DARK_GRAY,
    borda_forte = Size.border.thick,
    borda_fina = Size.border.default,
    raio_cartao = Screen:scaleBySize(10),
    raio_gaveta = Screen:scaleBySize(16),
    raio_pilula = Screen:scaleBySize(14),
    espaco = Screen:scaleBySize(8),
    espaco_pequeno = Screen:scaleBySize(4),
    margem = Screen:scaleBySize(14),
}

local RESERVA = "NotoSerif-Regular.ttf"
local faces = {}
local fonte_achada, indice_achado

-- Arquivo da fonte de leitura padrão do KOReader (a que a pessoa escolheu para os livros). As telas
-- do Fuxico usam a mesma letra. Sem conseguir achar, vale a Noto Serif.
local function acharFonte()
    if fonte_achada then
        return
    end
    fonte_achada = RESERVA
    local nome = G_reader_settings and G_reader_settings:readSetting("cre_font")
    if not nome then
        return
    end
    local ok, arquivo, indice = pcall(function()
        local cre = require("document/credocument"):engineInit()
        return cre.getFontFaceFilenameAndFaceIndex(nome)
    end)
    local base = ok and type(arquivo) == "string" and arquivo:match("([^/]+)$")
    -- O KOReader procura o arquivo com um padrão do Lua: só nomes sem caracteres especiais.
    if base and base:match("^[%w%-_%. ]+$") then
        fonte_achada, indice_achado = base, indice
    end
end

local function face(tamanho)
    if not faces[tamanho] then
        acharFonte()
        faces[tamanho] = Font:getFace(fonte_achada, tamanho, indice_achado) or Font:getFace(RESERVA, tamanho)
            or Font:getFace("cfont", tamanho)
    end
    return faces[tamanho]
end

-- Nome da fonte, para os botões do KOReader, que pedem o nome e não a fonte pronta.
function Estilo.fonteDeBotao()
    local pronta = face(20)
    -- Um botão não sabe escolher a fonte dentro de um arquivo com várias.
    return indice_achado and indice_achado ~= 0 and "cfont" or pronta.realname
end

function Estilo.titulo()
    return face(26)
end

function Estilo.titulo_grande()
    return face(32)
end

function Estilo.texto()
    return face(18)
end

-- Para o que se lê com calma.
function Estilo.leitura()
    return face(22)
end

function Estilo.pequeno()
    return face(16)
end

function Estilo.trecho()
    return face(18)
end

return Estilo
