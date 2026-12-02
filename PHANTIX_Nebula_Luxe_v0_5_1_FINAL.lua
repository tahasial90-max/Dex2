--[[
    PHANTIX — Nebula Luxe
    Version: 0.5.1 FINAL (Nebula Luxe + SAB_DB v2)

    Oberfläche (unverändert) plus Riddle-Engine:
      1) Lokale Datenbank SAB_DB wird zuerst durchsucht.
      2) Nur ohne vollständigen lokalen Treffer und nur bei eingeschaltetem
         "AI Fallback" wird der Cloudflare-Worker gefragt.
      3) Optional: "Riddle Listener" liest Global-Announcements mit.
    Antworten erscheinen nur im Feld LAST CODE. Es wird nichts automatisch
    eingetippt, abgeschickt oder eingelöst.

    Token (nie im Code veröffentlichen): vor dem Start in der Executor-Umgebung setzen
        getgenv().PHANTIX_AUTH_TOKEN = "HIER_DEINEN_NEUEN_TOKEN_EINTRAGEN"
    oder alternativ AI_CONFIG.AuthToken unten eintragen.

    Start: Script ausführen.
    Minimieren: kompakte PHANTIX-Leiste mit AN/AUS-Demo-Schalter; + stellt wieder her.
    Mobile: großer, verschiebbarer P-Button; Antippen blendet das Menü ein/aus.
    Beenden: Schließen (×) oder PHANTIX_Stop() in der Laufzeitumgebung.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
if not player then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end
local playerGui = player:WaitForChild("PlayerGui")

-- Optionaler Cleanup-Namespace. getgenv wird nur für den Stop-Handler verwendet.
local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.PHANTIX_Stop) == "function" then
    pcall(env.PHANTIX_Stop)
end

-- ── Konfiguration ────────────────────────────────────────────────────────
local UI_NAME = "PHANTIX_Nebula_Luxe"
local FONT_SCALE = 1.15
local WIN_W, WIN_H = 360, 520
local MIN_H = 56
local GALAXY_ASSET_ID = "rbxassetid://90923178598005"
local PHANTIX_VERSION = "0.5.1"

-- Cloudflare-Worker (POST, Header X-Auth-Token, Body {"question":"..."}).
-- AuthToken hier NICHT veröffentlichen. Besser vor dem Start getgenv().PHANTIX_AUTH_TOKEN setzen.
local AI_CONFIG = {
    WorkerUrl = "https://broad-term-eb1f.taahasial90.workers.dev",
    AuthToken = "",
    TimeoutSeconds = 28,   -- der Worker bricht Gemini nach 25 s ab
    MaxAttempts = 2,       -- 1 Wiederholung, nur bei vorübergehenden Fehlern
    CooldownSeconds = 2.5, -- Mindestabstand zwischen zwei Cloudflare-Anfragen
}

-- ── Theme: Nebula Luxe ───────────────────────────────────────────────────
local Theme = {
    -- Tiefes Galaxy-Schwarz, damit die Neonfarben sichtbar leuchten.
    BgDeep = Color3.fromRGB(7, 6, 25),
    BgDeepEnd = Color3.fromRGB(4, 22, 39),
    BgMid = Color3.fromRGB(22, 9, 53),
    PanelGlass = Color3.fromRGB(22, 20, 58),
    CardGlass = Color3.fromRGB(34, 29, 82),
    InputBg = Color3.fromRGB(9, 18, 38),
    Hover = Color3.fromRGB(55, 37, 112),
    Purple = Color3.fromRGB(168, 85, 247),
    PurpleLight = Color3.fromRGB(202, 145, 255),
    PurpleDim = Color3.fromRGB(112, 65, 210),
    Emerald = Color3.fromRGB(0, 225, 158),
    EmeraldDim = Color3.fromRGB(0, 170, 132),
    Cyan = Color3.fromRGB(42, 211, 255),
    Blue = Color3.fromRGB(64, 125, 255),
    Magenta = Color3.fromRGB(239, 72, 190),
    Text = Color3.fromRGB(249, 247, 255),
    Dim = Color3.fromRGB(180, 190, 220),
    Red = Color3.fromRGB(255, 78, 105),
    Warn = Color3.fromRGB(255, 211, 105),
    Stroke = Color3.fromRGB(91, 211, 255),
}

-- ── Allgemeine Hilfsfunktionen ───────────────────────────────────────────
local function new(className, props, parent)
    local object = Instance.new(className)
    for property, value in pairs(props or {}) do
        object[property] = value
    end
    if parent then object.Parent = parent end
    return object
end

local function corner(object, radius)
    local item = Instance.new("UICorner")
    item.CornerRadius = UDim.new(0, radius or 8)
    item.Parent = object
    return item
end

local function stroke(object, color, thickness, transparency)
    local item = Instance.new("UIStroke")
    item.Color = color or Theme.Stroke
    item.Thickness = thickness or 1
    item.Transparency = transparency or 0
    item.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    item.Parent = object
    return item
end

local function tween(object, properties, duration)
    local item = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    )
    item:Play()
    return item
end

local function fontSize(size)
    return math.floor((size or 11) * FONT_SCALE + 0.5)
end

local function makeLabel(parent, text, size, color, font, alignment)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextSize = fontSize(size),
        TextColor3 = color or Theme.Text,
        Font = font or Enum.Font.GothamMedium,
        TextXAlignment = alignment or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end

-- Activated deckt Maus und Touch ab. Mehrfachbindungen werden vermieden.
local function bindClick(button, callback)
    button.Activated:Connect(callback)
end

local function applyGlass(frame, baseColor, transparency)
    local amount = transparency or 0.3
    frame.BackgroundColor3 = baseColor
    frame.BackgroundTransparency = amount

    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.5, amount),
        NumberSequenceKeypoint.new(1, math.min(amount + 0.15, 0.9)),
    })
    gradient.Parent = frame

    local rim = new("Frame", {
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 0, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.65,
        BorderSizePixel = 0,
        ZIndex = frame.ZIndex + 1,
    }, frame)

    local rimGradient = Instance.new("UIGradient")
    rimGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1, 1),
    })
    rimGradient.Parent = rim
end

local function escapeRichText(value)
    local text = tostring(value or "")
    text = text:gsub("&", "&amp;")
    text = text:gsub("<", "&lt;")
    text = text:gsub(">", "&gt;")
    text = text:gsub('"', "&quot;")
    text = text:gsub("'", "&apos;")
    return text
end

-- ── P-Emblem: Neon-Look aus UI-Elementen (kein Roblox-Bild nötig) ─────────
-- Buchstabe mit Metall-Verlauf und grüner Neon-Kante.
local function stylePLetter(label)
    label.TextColor3 = Color3.fromRGB(255, 255, 255) -- Farbe kommt vom Verlauf

    local fill = Instance.new("UIGradient")
    fill.Rotation = 90
    fill.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 240, 255)),
        ColorSequenceKeypoint.new(0.45, Theme.PurpleLight),
        ColorSequenceKeypoint.new(1, Theme.PurpleDim),
    })
    fill.Parent = label

    local edge = Instance.new("UIStroke")
    edge.Color = Theme.Emerald
    edge.Thickness = 1.5
    edge.Transparency = 0.1
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
    edge.Parent = label
end

-- Großes Emblem für einen runden Button: Orbit-Ring, P und Krone aus drei Steinen.
-- Alle Teile sind rein optisch (keine Eingabe), der Button behält Klick und Drag.
local function buildPEmblem(button, baseZ)
    local orbit = new("Frame", {
        Name = "Orbit",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.58),
        Size = UDim2.fromScale(0.84, 0.36),
        Rotation = -28,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = baseZ + 1,
    }, button)
    corner(orbit, 100)
    local orbitStroke = stroke(orbit, Theme.Emerald, 1.6, 0.12)
    local orbitGradient = Instance.new("UIGradient")
    orbitGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Emerald),
        ColorSequenceKeypoint.new(0.5, Theme.Cyan),
        ColorSequenceKeypoint.new(1, Theme.PurpleLight),
    })
    orbitGradient.Parent = orbitStroke

    local letter = makeLabel(button, "P", 25, Theme.Text, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
    letter.Name = "PLetter"
    letter.AnchorPoint = Vector2.new(0.5, 0.5)
    letter.Position = UDim2.fromScale(0.5, 0.6)
    letter.Size = UDim2.fromScale(1, 1)
    letter.ZIndex = baseZ + 2
    stylePLetter(letter)

    -- Krone: Band plus drei Steine (Quadrate, um 45° gedreht)
    local band = new("Frame", {
        Name = "CrownBand",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.27),
        Size = UDim2.fromScale(0.4, 0.05),
        BackgroundColor3 = Theme.PurpleLight,
        BorderSizePixel = 0,
        ZIndex = baseZ + 3,
    }, button)
    corner(band, 3)

    local gems = {
        { 0.34, 0.19, 0.13 },
        { 0.50, 0.14, 0.18 },
        { 0.66, 0.19, 0.13 },
    }
    for _, gem in ipairs(gems) do
        local stone = new("Frame", {
            Name = "CrownGem",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(gem[1], gem[2]),
            Size = UDim2.fromScale(gem[3], gem[3]),
            Rotation = 45,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            ZIndex = baseZ + 3,
        }, button)
        stroke(stone, Theme.Emerald, 1, 0.2)
        local stoneGradient = Instance.new("UIGradient")
        stoneGradient.Rotation = 90
        stoneGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 240, 255)),
            ColorSequenceKeypoint.new(1, Theme.Purple),
        })
        stoneGradient.Parent = stone
    end
end

-- ── ScreenGui und Skalierung ─────────────────────────────────────────────
local GUI = new("ScreenGui", {
    Name = UI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local Master = new("Frame", {
    Name = "Master",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 1, 0),
}, GUI)

local GlobalScale = new("UIScale", {
    Name = "GlobalScale",
    Scale = 1,
}, Master)

local connections = {}
local viewportConnection

local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function untrack(connection)
    if not connection then return end
    for index = #connections, 1, -1 do
        if connections[index] == connection then
            table.remove(connections, index)
            break
        end
    end
    pcall(function() connection:Disconnect() end)
end

local function recalculateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end

    local height = camera.ViewportSize.Y
    local scale
    if UserInputService.TouchEnabled then
        scale = math.clamp(height / 1000, 0.62, 0.88)
    else
        scale = math.clamp(height / 800, 0.70, 1.05)
    end

    GlobalScale.Scale = scale
    Master.Size = UDim2.new(1 / scale, 0, 1 / scale, 0)
end

local function setupCamera()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(recalculateScale)
    end
    recalculateScale()
end

track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(setupCamera))
task.spawn(setupCamera)

-- ── Hauptfenster ─────────────────────────────────────────────────────────
local Window = new("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(WIN_W, WIN_H),
    Position = UDim2.new(1, -(WIN_W + 24), 0, 60),
    BackgroundColor3 = Theme.BgDeep,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
    ClipsDescendants = true,
    ZIndex = 2,
}, Master)
corner(Window, 18)

local WindowStroke = stroke(Window, Theme.Cyan, 2, 0.04)
local windowStrokeGradient = Instance.new("UIGradient")
windowStrokeGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Cyan),
    ColorSequenceKeypoint.new(0.34, Theme.PurpleLight),
    ColorSequenceKeypoint.new(0.68, Theme.Magenta),
    ColorSequenceKeypoint.new(1, Theme.Emerald),
})
windowStrokeGradient.Parent = WindowStroke

-- ── Prozeduraler Nebula-Hintergrund ──────────────────────────────────────
local Background = new("Frame", {
    Name = "BgGradient",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Theme.BgDeep,
    BorderSizePixel = 0,
    ZIndex = 2,
}, Window)
corner(Background, 18)

local backgroundGradient = Instance.new("UIGradient")
backgroundGradient.Rotation = 135
backgroundGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.BgMid),
    ColorSequenceKeypoint.new(0.45, Theme.BgDeep),
    ColorSequenceKeypoint.new(1, Theme.BgDeepEnd),
})
backgroundGradient.Parent = Background

local NebulaPurple = new("Frame", {
    Name = "NebulaPurple",
    Size = UDim2.new(0.9, 0, 0.7, 0),
    Position = UDim2.new(-0.25, 0, -0.15, 0),
    BackgroundColor3 = Theme.Purple,
    BackgroundTransparency = 0.82,
    BorderSizePixel = 0,
    ZIndex = 4,
}, Window)
corner(NebulaPurple, 200)

local purpleGradient = Instance.new("UIGradient")
purpleGradient.Rotation = 90
purpleGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.6),
    NumberSequenceKeypoint.new(0.5, 0.85),
    NumberSequenceKeypoint.new(1, 1),
})
purpleGradient.Parent = NebulaPurple

local NebulaEmerald = new("Frame", {
    Name = "NebulaEmerald",
    Size = UDim2.new(0.8, 0, 0.55, 0),
    Position = UDim2.new(0.45, 0, 0.6, 0),
    BackgroundColor3 = Theme.Emerald,
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    ZIndex = 4,
}, Window)
corner(NebulaEmerald, 200)

local emeraldGradient = Instance.new("UIGradient")
emeraldGradient.Rotation = 90
emeraldGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0.88),
    NumberSequenceKeypoint.new(1, 0.65),
})
emeraldGradient.Parent = NebulaEmerald

local NebulaCyan = new("Frame", {
    Name = "NebulaCyan",
    Size = UDim2.new(0.72, 0, 0.48, 0),
    Position = UDim2.new(0.42, 0, -0.08, 0),
    BackgroundColor3 = Theme.Cyan,
    BackgroundTransparency = 0.82,
    BorderSizePixel = 0,
    ZIndex = 4,
}, Window)
corner(NebulaCyan, 200)
local cyanGradient = Instance.new("UIGradient")
cyanGradient.Rotation = 35
cyanGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.55),
    NumberSequenceKeypoint.new(0.55, 0.88),
    NumberSequenceKeypoint.new(1, 1),
})
cyanGradient.Parent = NebulaCyan

local NebulaMagenta = new("Frame", {
    Name = "NebulaMagenta",
    Size = UDim2.new(0.7, 0, 0.42, 0),
    Position = UDim2.new(-0.16, 0, 0.62, 0),
    BackgroundColor3 = Theme.Magenta,
    BackgroundTransparency = 0.86,
    BorderSizePixel = 0,
    ZIndex = 4,
}, Window)
corner(NebulaMagenta, 200)
local magentaGradient = Instance.new("UIGradient")
magentaGradient.Rotation = 125
magentaGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.62),
    NumberSequenceKeypoint.new(0.5, 0.9),
    NumberSequenceKeypoint.new(1, 1),
})
magentaGradient.Parent = NebulaMagenta

local GalaxyImage -- wird unten vom Lader geprüft (loadBackgroundImage)
if GALAXY_ASSET_ID ~= "" then
    GalaxyImage = new("ImageLabel", {
        Name = "GalaxyImage",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Image = GALAXY_ASSET_ID,
        ImageTransparency = 0.10,
        ScaleType = Enum.ScaleType.Crop,
        ZIndex = 3,
    }, Window)
    corner(GalaxyImage, 18)
end

local ReadabilityOverlay = new("Frame", {
    Name = "ReadabilityOverlay",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Theme.BgDeep,
    BackgroundTransparency = 0.70,
    BorderSizePixel = 0,
    ZIndex = 5,
}, Window)
corner(ReadabilityOverlay, 18)

-- ── Header: bleibt beim Minimieren sichtbar ──────────────────────────────
local MIN_HEADER_HEIGHT = MIN_H
local Header = new("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, MIN_HEADER_HEIGHT),
    BackgroundTransparency = 1,
    Active = true,
    ZIndex = 10,
}, Window)

local LiveDot = new("Frame", {
    Size = UDim2.fromOffset(6, 6),
    Position = UDim2.fromOffset(16, 20),
    BackgroundColor3 = Theme.Emerald,
    BorderSizePixel = 0,
    ZIndex = 11,
}, Header)
corner(LiveDot, 3)

local Brand = makeLabel(Header, "PHANTIX", 16, Theme.Text, Enum.Font.FredokaOne)
local brandEdge = Instance.new("UIStroke")
brandEdge.Color = Theme.Cyan
brandEdge.Thickness = 0.65
brandEdge.Transparency = 0.28
brandEdge.Parent = Brand
local brandGradient = Instance.new("UIGradient")
brandGradient.Rotation = 0
brandGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 255, 250)),
    ColorSequenceKeypoint.new(0.48, Theme.Emerald),
    ColorSequenceKeypoint.new(1, Theme.PurpleLight),
})
brandGradient.Parent = Brand
Brand.Size = UDim2.new(1, -142, 0, 22)
Brand.Position = UDim2.fromOffset(26, 10)
Brand.ZIndex = 11

local Subtitle = makeLabel(Header, "Nebula Luxe  •  Test 1", 9, Theme.Dim)
Subtitle.Size = UDim2.new(1, -142, 0, 14)
Subtitle.Position = UDim2.fromOffset(26, 32)
Subtitle.ZIndex = 11

-- ── Titel-Logo (Bild) mit Glow. Der Text-Titel bleibt Fallback, bis das Bild wirklich geladen ist ──
local TITLE_ASSET_ID = "rbxassetid://135042165329357"
local TITLE_GLOW_SCALE = 1.11
local TITLE_GLOW_TRANSPARENCY = 0.75

Brand.Name = "BrandText" -- damit im Header nur ein Element "Brand" existiert (das Logo-Bild)

-- Glow liegt hinter dem Logo (kleinerer ZIndex), zeigt dasselbe Bild etwas größer und transparent.
local BrandGlow = new("ImageLabel", {
    Name = "BrandGlow",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = "",
    ImageTransparency = 1,
    ScaleType = Enum.ScaleType.Fit,
    ZIndex = 12,
}, Header)
-- 0.99: praktisch unsichtbar, wird aber geladen und gerendert (sichtbar erst nach erfolgreicher Prüfung)
local BrandLogo = new("ImageLabel", {
    Name = "Brand",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = "",
    ImageTransparency = 0.99,
    ScaleType = Enum.ScaleType.Fit,
    ZIndex = 13,
}, Header)
local titleActive = false

local function roundInt(value)
    return math.floor(value + 0.5)
end

-- Logo und Glow werden immer gemeinsam und proportional platziert (Glow mittig hinter dem Logo).
local function placeTitle(x, y, width, height)
    BrandLogo.Position = UDim2.fromOffset(x, y)
    BrandLogo.Size = UDim2.fromOffset(width, height)
    local glowWidth = roundInt(width * TITLE_GLOW_SCALE)
    local glowHeight = roundInt(height * TITLE_GLOW_SCALE)
    BrandGlow.Position = UDim2.fromOffset(
        roundInt(x + (width - glowWidth) / 2),
        roundInt(y + (height - glowHeight) / 2)
    )
    BrandGlow.Size = UDim2.fromOffset(glowWidth, glowHeight)
end

local function applyTitleLayout(isMinimised)
    if isMinimised then
        placeTitle(26, 15, 94, 26)
    else
        placeTitle(24, 2, 140, 38)
    end
end
applyTitleLayout(false)

local function makeHeaderButton(text, xOffset)
    local button = new("TextButton", {
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, xOffset, 0, 12),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        TextSize = fontSize(13),
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        ZIndex = 11,
    }, Header)
    corner(button, 6)
    stroke(button, Theme.PurpleLight, 1, 0.4)
    return button
end

local MinBtn = makeHeaderButton("–", -78)
local CloseBtn = makeHeaderButton("×", -42)

local CompactPower = new("TextButton", {
    Name = "CompactPower",
    Size = UDim2.fromOffset(54, 30),
    Position = UDim2.new(1, -142, 0, 13),
    BackgroundColor3 = Theme.Emerald,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "AN",
    TextSize = fontSize(11),
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBlack,
    Visible = false,
    ZIndex = 12,
}, Header)
corner(CompactPower, 9)
stroke(CompactPower, Theme.Emerald, 1.5, 0.12)
local compactPowerOn = false
local function setCompactPower(state)
    compactPowerOn = state
    CompactPower.Text = state and "AN" or "AUS"
    CompactPower.BackgroundColor3 = state and Theme.Emerald or Theme.CardGlass
    CompactPower.TextColor3 = Theme.Text
end
bindClick(CompactPower, function()
    setCompactPower(not compactPowerOn)
end)

new("Frame", {
    Size = UDim2.new(1, -32, 0, 1),
    Position = UDim2.new(0, 16, 0, MIN_HEADER_HEIGHT - 1),
    BackgroundColor3 = Theme.PurpleLight,
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
    ZIndex = 10,
}, Window)

-- ── ContentGroup: nur Body + BottomBar werden ausgeblendet ────────────────
local ContentGroup = new("CanvasGroup", {
    Name = "Content",
    Size = UDim2.new(1, 0, 1, -MIN_H),
    Position = UDim2.fromOffset(0, MIN_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    GroupTransparency = 0,
    ZIndex = 5,
}, Window)

local Body = new("Frame", {
    Name = "Body",
    Size = UDim2.new(1, -24, 1, -68),
    Position = UDim2.fromOffset(12, 8),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, ContentGroup)

local TabBar = new("Frame", {
    Name = "TabBar",
    Size = UDim2.new(1, 0, 0, 32),
    BackgroundColor3 = Theme.PanelGlass,
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
    ZIndex = 5,
}, Body)
corner(TabBar, 10)
stroke(TabBar, Theme.Cyan, 1.25, 0.22)

local function makeTabButton(text, xScale)
    local button = new("TextButton", {
        Size = UDim2.new(1 / 3, -4, 1, -4),
        Position = UDim2.new(xScale, 2, 0, 2),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        TextSize = fontSize(10),
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        ZIndex = 6,
    }, TabBar)
    corner(button, 7)
    return button
end

local DashboardTabBtn = makeTabButton("Dashboard", 0)
local SettingsTabBtn = makeTabButton("Settings", 1 / 3)
local ConsoleTabBtn = makeTabButton("Console", 2 / 3)

local TabContentRoot = new("Frame", {
    Name = "TabContentRoot",
    Size = UDim2.new(1, 0, 1, -40),
    Position = UDim2.fromOffset(0, 40),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, Body)

local function makeTabContent(name, visible, scrollable)
    local className = scrollable and "ScrollingFrame" or "Frame"
    local properties = {
        Name = name,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = visible,
        ZIndex = 5,
    }
    if scrollable then
        properties.Active = true
        properties.ClipsDescendants = true
        properties.ScrollingDirection = Enum.ScrollingDirection.Y
        properties.ScrollBarThickness = 3
        properties.ScrollBarImageColor3 = Theme.PurpleLight
        properties.CanvasSize = UDim2.new(0, 0, 0, 0)
        properties.AutomaticCanvasSize = Enum.AutomaticSize.Y
    end
    local frame = new(className, properties, TabContentRoot)

    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, frame)
    return frame
end

local DashboardContent = makeTabContent("Dashboard", true)
local SettingsContent = makeTabContent("Settings", false, true)
local ConsoleContent = makeTabContent("Console", false)

local function setActiveTab(activeName)
    local tabs = {
        Dashboard = { DashboardContent, DashboardTabBtn },
        Settings = { SettingsContent, SettingsTabBtn },
        Console = { ConsoleContent, ConsoleTabBtn },
    }

    for name, pair in pairs(tabs) do
        local selected = name == activeName
        pair[1].Visible = selected
        tween(pair[2], {
            BackgroundColor3 = selected and Theme.PurpleDim or Theme.CardGlass,
            BackgroundTransparency = selected and 0.08 or 0.35,
        }, 0.12)
    end
end

bindClick(DashboardTabBtn, function() setActiveTab("Dashboard") end)
bindClick(SettingsTabBtn, function() setActiveTab("Settings") end)
bindClick(ConsoleTabBtn, function() setActiveTab("Console") end)
setActiveTab("Dashboard") -- Startzustand: Dashboard-Tab ist als aktiv markiert

-- ── Console und Log-System ───────────────────────────────────────────────
local logLines = {}
local MAX_LOG = 120
local ConsoleText
local Console

-- CanvasPosition wird von Roblox auf den gültigen Bereich begrenzt. Ein großer Wert
-- scrollt daher ans Ende, ohne AbsoluteSize (enthält UIScale) mit lokalen Einheiten zu mischen.
local function scrollConsoleToBottom()
    task.defer(function()
        RunService.Heartbeat:Wait()
        if Console and Console.Parent then
            Console.CanvasPosition = Vector2.new(0, 1000000)
        end
    end)
end

local function logLine(message, color)
    local safeMessage = escapeRichText(message)
    local chosenColor = color or Theme.Text
    local colorTag = string.format(
        "rgb(%d,%d,%d)",
        math.floor(chosenColor.R * 255),
        math.floor(chosenColor.G * 255),
        math.floor(chosenColor.B * 255)
    )

    table.insert(logLines, '<font color="' .. colorTag .. '">' .. safeMessage .. "</font>")
    if #logLines > MAX_LOG then
        table.remove(logLines, 1)
    end

    if ConsoleText then
        ConsoleText.Text = table.concat(logLines, "\n")
        scrollConsoleToBottom()
    end
end

-- ── PHANTIX Riddle Engine ─────────────────────────────────────────────────
-- Lokale SAB_DB v2 (aus SAB_DB_Updated_v2.lua) plus Normalisierung,
-- Die Datenbank ist hier eingebettet; die separate DB-Datei ist zusätzlich als vollständiges Modul enthalten.
-- Mehrfach-Rätsel-Zerlegung und Auswertung der Worker-Antwort. Reine Lua-Funktionen,
-- keine GUI-Zugriffe, kein Netzwerk, kein Eingreifen ins Spiel.
local PHANTIX_ENGINE = (function()
    local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
    local function upperClean(s)
        return (tostring(s or ""):upper():gsub("%s+", ""):gsub("[%?%.%,!\"'`\n\r]", ""))
    end

    -- SAB KNOWLEDGE BASE (Lua: bei doppelten Schlüsseln gewinnt der letzte Eintrag)
local SAB_DB = {
    -- =====================================================================
    -- OWNER IDENTITY
    -- =====================================================================
    ["real name"]                                  = "SAMMY",
    ["sammy real name"]                            = "SAMMY",
    ["sammys real name"]                           = "SAMMY",
    ["my real name"]                               = "SAMMY",
    ["creator real name"]                          = "SAMMY",
    ["owner real name"]                            = "SAMMY",
    ["creator name"]                               = "SAMMY",
    ["who created sab"]                            = "SAMMY",
    ["who made sab"]                               = "SAMMY",
    ["who made steal a brainrot"]                  = "SAMMY",
    ["who is the owner"]                           = "SAMMY",
    ["who owns sab"]                               = "SAMMY",
    ["owner"]                                      = "SAMMY",
    ["creator"]                                    = "SAMMY",
    ["name"]                                       = "SAMMY",
    ["my name"]                                    = "SAMMY",
    ["sammy name"]                                 = "SAMMY",
    ["sammys name"]                                = "SAMMY",
    ["game owner"]                                 = "SAMMY",
    ["developer"]                                  = "SAMMY",
    ["dev"]                                        = "SAMMY",
    ["made by"]                                    = "SAMMY",
    ["created by"]                                 = "SAMMY",
    ["made this game"]                             = "SAMMY",
    ["real name of sammy"]                         = "SAMMY",
    ["2nd name"]                                   = "BRAKTA",
    ["2nd name of sammy"]                          = "BRAKTA",
    ["2nd name of sammys"]                         = "BRAKTA",
    ["roblox username"]                            = "SPYDERSAMMY",
    ["my roblox username"]                         = "SPYDERSAMMY",
    ["sammy username"]                             = "SPYDERSAMMY",
    ["sammy roblox name"]                          = "SPYDERSAMMY",
    ["roblox name"]                                = "SPYDERSAMMY",
    ["username"]                                   = "SPYDERSAMMY",
    ["my username"]                                = "SPYDERSAMMY",
    ["roblox"]                                     = "SPYDERSAMMY",
    ["channel"]                                    = "SPYDERSAMMY",
    ["handle"]                                     = "SPYDERSAMMY",
    ["avatar"]                                     = "LEGOASTRONAUT",
    ["body skin color"]                            = "YELLOW",

    -- =====================================================================
    -- AGE & BIRTH
    -- =====================================================================
    ["how old am i"]                               = "24",
    ["how old is sammy"]                           = "24",
    ["my age"]                                     = "24",
    ["sammy age"]                                  = "24",
    ["age"]                                        = "24",
    ["birth year"]                                 = "2002",
    ["year born"]                                  = "2002",
    ["year i was born"]                            = "2002",
    ["born year"]                                  = "2002",
    ["birth day"]                                  = "24",
    ["day i was born"]                             = "FRIDAY",
    ["day born"]                                   = "FRIDAY",
    ["born on"]                                    = "FRIDAY",
    ["birthday"]                                   = "FEBRUARY24",
    ["birthday month"]                             = "FEBRUARY",
    ["birth month"]                                = "FEBRUARY",
    ["month born"]                                 = "FEBRUARY",
    ["month i was born"]                           = "FEBRUARY",
    ["born month"]                                 = "FEBRUARY",
    ["where was i born"]                           = "ALGERIA",
    ["where was i born at"]                        = "ALGERIA",
    ["birthplace"]                                 = "ALGERIA",
    ["where i was born"]                           = "ALGERIA",

    -- =====================================================================
    -- LOCATION
    -- =====================================================================
    ["where am i from"]                            = "BRAZIL",
    ["where is sammy from"]                        = "BRAZIL",
    ["my country"]                                 = "BRAZIL",
    ["sammy country"]                              = "BRAZIL",
    ["country"]                                    = "BRAZIL",
    ["where do i live"]                            = "BRAZIL",
    ["where does sammy live"]                      = "BRAZIL",
    ["sammy location"]                             = "BRAZIL",
    ["location"]                                   = "BRAZIL",
    ["from"]                                       = "BRAZIL",
    ["birth country"]                              = "BRAZIL",
    ["born in"]                                    = "BRAZIL",
    ["lives in"]                                   = "BRAZIL",
    ["comes from"]                                 = "BRAZIL",
    ["nationality"]                                = "BRAZILIAN",
    ["sammy nationality"]                          = "BRAZILIAN",
    ["my nationality"]                             = "BRAZILIAN",
    ["state"]                                      = "SAOPAULO",
    ["my state"]                                   = "SAOPAULO",
    ["sammy state"]                                = "SAOPAULO",
    ["city"]                                       = "SAOPAULO",
    ["my city"]                                    = "SAOPAULO",
    ["sammy city"]                                 = "SAOPAULO",
    ["america"]                                    = "USA",

    -- =====================================================================
    -- FAVOURITES & SOCIALS
    -- =====================================================================
    ["favorite color"]                             = "BLUE",
    ["my color"]                                   = "BLUE",
    ["sammy color"]                                = "BLUE",
    ["color"]                                      = "BLUE",
    ["favorite color is blue"]                     = "BLUE",
    ["color is blue"]                              = "BLUE",
    ["favorite sport"]                             = "FOOTBALL",
    ["sport"]                                      = "FOOTBALL",
    ["my sport"]                                   = "FOOTBALL",
    ["football"]                                   = "FOOTBALL",
    ["favorite football player"]                   = "RONALDO",
    ["my favorite football player"]                = "RONALDO",
    ["football player"]                            = "RONALDO",
    ["favorite player"]                            = "RONALDO",
    ["player"]                                     = "RONALDO",
    ["ronaldo"]                                    = "RONALDO",
    ["favorite food"]                              = "PIZZA",
    ["my food"]                                    = "PIZZA",
    ["food"]                                       = "PIZZA",
    ["favorite meal"]                              = "PIZZA",
    ["favorite dish"]                              = "PIZZA",
    ["favorite animal"]                            = "SPIDER",
    ["my animal"]                                  = "SPIDER",
    ["my pet"]                                     = "SPIDER",
    ["pet name"]                                   = "SPIDER",
    ["sammy pet name"]                             = "SPIDER",
    ["pet"]                                        = "SPIDER",
    ["animal"]                                     = "SPIDER",
    ["favorite game"]                              = "ROBLOX",
    ["game"]                                       = "ROBLOX",
    ["am i competitive at"]                        = "VALORANT",
    ["artist"]                                     = "DRAKE",
    ["favorite number"]                            = "SEVEN",
    ["lucky number"]                               = "SEVEN",
    ["number"]                                     = "SEVEN",
    ["always put code"]                            = "67",
    ["always put codes"]                           = "67",
    ["67"]                                         = "67",
    ["76"]                                         = "76",
    ["111"]                                        = "111",
    ["222"]                                        = "222",
    ["333"]                                        = "333",
    ["444"]                                        = "444",
    ["555"]                                        = "555",
    ["666"]                                        = "666",
    ["777"]                                        = "777",
    ["888"]                                        = "888",
    ["999"]                                        = "999",
    ["social media"]                               = "YOUTUBE",
    ["youtube channel"]                            = "SPYDERSAMMY",
    ["my youtube"]                                 = "SPYDERSAMMY",
    ["sammy youtube"]                              = "SPYDERSAMMY",
    ["youtube"]                                    = "SPYDERSAMMY",
    ["discord"]                                    = "ACE",
    ["discord server"]                             = "ACE",
    ["sammy discord"]                              = "SPYDERSAMMY",
    ["twitter"]                                    = "SPYDERSAMMY",
    ["sammy twitter"]                              = "SPYDERSAMMY",
    ["x account"]                                  = "SPYDERSAMMY",
    ["tiktok"]                                     = "SPYDERSAMMY",
    ["sammy tiktok"]                               = "SPYDERSAMMY",
    ["instagram"]                                  = "SPYDERSAMMY",

    -- =====================================================================
    -- RELEASE INFO & HISTORY
    -- =====================================================================
    ["began making games"]                         = "2013",
    ["began making games in roblox"]               = "2013",
    ["began making games on roblox"]               = "2013",
    ["2013"]                                       = "2013",
    ["2013 release year"]                          = "2013",
    ["2013 year"]                                  = "2013",
    ["game created on"]                            = "FRIDAY",
    ["created on"]                                 = "FRIDAY",
    ["what day was the game created"]              = "FRIDAY",
    ["what day was sab created"]                   = "FRIDAY",
    ["game creation day"]                          = "FRIDAY",
    ["release month"]                              = "MAY",
    ["release year"]                               = "2025",
    ["year sab was created"]                       = "2025",
    ["what year was sab created"]                  = "2025",
    ["what year was the game created"]             = "2025",
    ["year the game was created"]                  = "2025",
    ["year sab was made"]                          = "2025",
    ["month sab was made"]                         = "MAY",
    ["month the game was made"]                    = "MAY",
    ["month sab was released"]                     = "MAY",
    ["what month was sab made"]                    = "MAY",
    ["what month was sab released"]                = "MAY",
    ["sab release month"]                          = "MAY",
    ["day sab was made"]                           = "FRIDAY",
    ["day sab was released"]                       = "FRIDAY",
    ["what day was sab made"]                      = "FRIDAY",
    ["what day was sab released"]                  = "FRIDAY",
    ["sab release day"]                            = "FRIDAY",
    ["game made on"]                               = "FRIDAY",
    ["sab made on"]                                = "FRIDAY",
    ["day game released"]                          = "FRIDAY",
    ["day sab released"]                           = "FRIDAY",
    ["release day"]                                = "FRIDAY",
    ["day released"]                               = "FRIDAY",
    ["what day was it released"]                   = "FRIDAY",
    ["what day was it created"]                    = "FRIDAY",
    ["year the game was made"]                     = "2025",
    ["year made"]                                  = "2025",
    ["year created"]                               = "2025",
    ["what year was sab made"]                     = "2025",
    ["year of sab"]                                = "2025",
    ["sab creation year"]                          = "2025",
    ["creation year"]                              = "2025",
    ["when was sab made"]                          = "MAY162025",
    ["when made"]                                  = "MAY162025",
    ["date made"]                                  = "MAY162025",
    ["when was sab created"]                       = "MAY162025",
    ["release date"]                               = "MAY162025",
    ["when was sab released"]                      = "MAY162025",
    ["when was the game released"]                 = "MAY162025",
    ["game release date"]                          = "MAY162025",
    ["game release"]                               = "MAY162025",
    ["sab release"]                                = "MAY162025",
    ["game released"]                              = "MAY162025",
    ["sab released"]                               = "MAY162025",
    ["when created"]                               = "MAY162025",
    ["when released"]                              = "MAY162025",
    ["date released"]                              = "MAY162025",
    ["date created"]                               = "MAY162025",

    -- =====================================================================
    -- REPEATS & PRE-BAKED COMBOS (RESTORED)
    -- =====================================================================
    ["my name twice"]                              = "SAMMYSAMMY",
    ["my name 2 times"]                            = "SAMMYSAMMY",
    ["my name 3 times"]                            = "SAMMYSAMMYSAMMY",
    ["name twice"]                                 = "SAMMYSAMMY",
    ["owner twice"]                                = "SAMMYSAMMY",
    ["creator twice"]                              = "SAMMYSAMMY",
    ["my age twice"]                               = "2424",
    ["my age 2 times"]                             = "2424",
    ["my age 3 times"]                             = "242424",
    ["favorite color twice"]                       = "BLUEBLUE",
    ["favorite color 2 times"]                     = "BLUEBLUE",
    ["favorite color 3 times"]                     = "BLUEBLUEBLUE",
    ["favorite color three times"]                 = "BLUEBLUEBLUE",
    ["favorite color 5 times"]                     = "BLUEBLUEBLUEBLUEBLUE",
    ["my favorite color twice"]                    = "BLUEBLUE",
    ["my favorite color 2 times"]                  = "BLUEBLUE",
    ["my favorite color 3 times"]                  = "BLUEBLUEBLUE",
    ["favorite sport twice"]                       = "FOOTBALLFOOTBALL",
    ["favorite food twice"]                        = "PIZZAPIZZA",
    ["favorite color favorite sport"]              = "BLUEFOOTBALL",
    ["favorite color favorite animal"]             = "BLUESPIDER",
    ["favorite color favorite food"]               = "BLUEPIZZA",
    ["favorite color favorite player"]             = "BLUERONALDO",
    ["favorite color creator"]                     = "BLUESAMMY",
    ["favorite color owner"]                       = "BLUESAMMY",
    ["favorite color username"]                    = "BLUESPYDERSAMMY",
    ["favorite sport favorite player"]             = "FOOTBALLRONALDO",
    ["favorite sport favorite animal"]             = "FOOTBALLSPIDER",
    ["name favorite food"]                         = "SAMMYPIZZA",
    ["name favorite color"]                        = "SAMMYBLUE",

    -- =====================================================================
    -- INDEX & REINDEX SYSTEM (NEW)
    -- =====================================================================
    ["index"]                                      = "557",
    ["reindex"]                                    = "557",
    ["index count"]                                = "557",
    ["reindex count"]                              = "557",
    ["how many in index"]                          = "557",
    ["how many brainrots in index"]                = "557",
    ["indexable brainrots"]                        = "557",
    ["total indexable"]                            = "557",
    ["total index"]                                = "557",
    ["unindexable brainrots"]                      = "14",
    ["index reward"]                               = "BASESKIN",
    ["reindex reward"]                             = "BASESKIN",
    ["index percentage"]                           = "75",
    ["index percent"]                              = "75",
    ["percent for base skin"]                      = "75",
    ["percentage for base skin"]                   = "75",
    ["how much index for base"]                    = "75",
    ["how many index categories"]                  = "16",
    ["index categories"]                           = "16",
    ["base skin"]                                  = "1OF1",
    ["base skin admin"]                            = "1OF1",
    ["base skin today"]                            = "1OF1",
    ["rarest base skin"]                           = "BUNNYBASKET",
    ["base in today update"]                       = "EMPEROR",
    ["base in todays update"]                      = "EMPEROR",

    -- =====================================================================
    -- GEARS & TOOLS (NEW - POINT 1)
    -- =====================================================================
    ["1st gear"]                                   = "BAT",
    ["first gear"]                                 = "BAT",
    ["default gear"]                               = "BAT",
    ["starter gear"]                               = "BAT",
    ["1st item"]                                   = "BAT",
    ["baseball bat"]                               = "BAT",
    ["bat"]                                        = "BAT",
    ["total gears"]                                = "40",
    ["how many gears"]                             = "40",
    ["shop gears"]                                 = "40",
    ["rarest gear"]                                = "RAINBOWHAMMER",
    ["2nd rarest gear"]                            = "CANDYSENTRY",
    ["best flying gear"]                           = "SANTASSLEIGH",
    ["grief shield cost"]                          = "10B",
    ["grief shield price"]                         = "10B",
    ["bee gear"]                                   = "FLYINGBEE",

    -- =====================================================================
    -- LUCKY BLOCKS & CONTENTS (NEW - POINT 2)
    -- =====================================================================
    ["total lucky blocks"]                         = "15",
    ["how many lucky blocks"]                      = "15",
    ["1st lucky block"]                            = "JULY2025",
    ["1st lucky block day"]                        = "12",
    ["1st lucky block month"]                      = "JULY",
    ["1st lucky block year"]                       = "2025",
    ["brainrot god lucky block"]                   = "JULY2025",
    ["mythic lucky block cost"]                    = "2.5M",
    ["mythic lucky block robux"]                   = "175",
    ["best mythic lucky block brainrot"]           = "BANANITOBANDITO",
    ["brainrot god lucky block cost"]              = "15M",
    ["brainrot god lucky block robux"]             = "599",
    ["best brainrot god lucky block brainrot"]     = "POPPOPSAHUR",
    ["secret lucky block cost"]                    = "750M",
    ["secret lucky block robux"]                   = "2399",
    ["best secret lucky block brainrot"]           = "LASECRETCOMBINASION",
    ["admin lucky block cost"]                     = "100M",
    ["taco lucky block cost"]                      = "50M",
    ["los lucky blocks cost"]                      = "250M",
    ["spooky lucky block cost"]                    = "350M",
    ["los taco blocks cost"]                       = "300M",
    ["best bee block"]                             = "ORCHIDOX",
    ["best bee lucky block brainrot"]              = "ORCHIDOX",
    ["bee lucky block best brainrot"]              = "ORCHIDOX",

    -- =====================================================================
    -- RITUALS & COMBINATIONS (NEW - POINT 3)
    -- =====================================================================
    ["latest ritual"]                              = "KEYMANRITUAL",
    ["new ritual"]                                 = "KEYMANRITUAL",
    ["new ritual brainrot"]                        = "LOSKEYMEN",
    ["ritual brainrot"]                            = "LOSKEYMEN",
    ["brainrot for money ritual"]                  = "MONEYMONEYPUGGY",
    ["brainrot needed for money ritual"]           = "MONEYMONEYPUGGY",
    ["brainrot from money ritual"]                 = "LOSPUGGIES",
    ["brainrot reward ritual"]                     = "LOSPUGGIES",

    -- =====================================================================
    -- REBIRTHS & REWARDS (NEW - POINT 4)
    -- =====================================================================
    ["max rebirth"]                                = "19",
    ["maximum rebirth"]                            = "19",
    ["how many rebirths"]                          = "19",
    ["total rebirths"]                             = "19",
    ["rebirth 12 cash"]                            = "7T",
    ["rebirth 12 multiplier"]                      = "11X",
    ["rebirth 12 brainrot"]                        = "TRENOSTRUZZOTURBO3000",

    -- =====================================================================
    -- TRAITS
    -- =====================================================================
    ["first trait"]                                = "LIGHTNING",
    ["1st trait"]                                  = "LIGHTNING",
    ["first trait created"]                        = "LIGHTNING",
    ["1st trait created"]                          = "LIGHTNING",
    ["first trait added"]                          = "BUBBLEGUM",
    ["trait added first"]                          = "BUBBLEGUM",
    ["trait first added"]                          = "BUBBLEGUM",
    ["what trait"]                                 = "LIGHTNING",
    ["trait"]                                      = "LIGHTNING",
    ["trait you get when struck by lightning"]     = "MATEO",
    ["struck by lightning"]                        = "MATEO",
    ["lightning trait"]                            = "MATEO",
    ["trait from lightning"]                       = "MATEO",
    ["trait when struck by lightning"]             = "MATEO",
    ["lightning strike trait"]                     = "MATEO",
    ["get struck by lightning"]                    = "MATEO",
    ["lightning gives"]                            = "MATEO",
    ["struck by lightning trait"]                  = "MATEO",
    ["lightning"]                                  = "MATEO",
    ["mateo"]                                      = "MATEO",
    ["10b"]                                        = "10B",
    ["10b trait"]                                  = "10B",
    ["10 billion trait"]                           = "10B",
    ["10 billion visits trait"]                    = "10B",
    ["10b trait date"]                             = "JUNE2025",
    ["10b trait month"]                            = "JUNE",
    ["10b trait year"]                             = "2025",
    ["1 year trait"]                               = "1YEAR",
    ["1 year event trait"]                         = "1YEAR",
    ["anniversary trait"]                          = "1YEAR",
    ["1year"]                                      = "1YEAR",
    ["anniversary"]                                = "ANNIVERSARY",
    ["2026 trait"]                                 = "2026",
    ["26 trait"]                                   = "2026",
    ["2026"]                                       = "2026",
    ["26"]                                         = "26",
    ["4th of july trait"]                          = "FIREWORK",
    ["4th of july trait date"]                     = "JULY2025",
    ["4th of july trait day"]                      = "4",
    ["4th of july trait month"]                    = "JULY",
    ["4th of july trait year"]                     = "2025",
    ["asteroid trait"]                             = "COMETSTRUCK",
    ["asteroid trait date"]                        = "JUNE2025",
    ["asteroid trait day"]                         = "28",
    ["asteroid trait month"]                       = "JUNE",
    ["asteroid trait year"]                        = "2025",
    ["admin abuse trait"]                          = "SLEEPY",
    ["admin abuse war trait"]                      = "SLEEPY",
    ["taco trait multiplier"]                      = "3X",
    ["blue egg trait"]                             = "BLUEEGG",
    ["blueegg"]                                    = "BLUEEGG",
    ["blueballoon"]                                = "BLUEBALLOON",
    ["bombardiro"]                                 = "BOMBARDIRO",
    ["bombardiro trait"]                           = "BOMBARDIRO",

    -- =====================================================================
    -- MUTATIONS & MULTIPLIERS (16 TOTAL / ECLIPSE & HACKER)
    -- =====================================================================
    ["first mutation"]                             = "BLOODROT",
    ["1st mutation"]                               = "BLOODROT",
    ["second mutation"]                            = "CANDY",
    ["2nd mutation"]                               = "CANDY",
    ["third mutation"]                             = "LAVA",
    ["3rd mutation"]                               = "LAVA",
    ["fourth mutation"]                            = "GALAXY",
    ["4th mutation"]                               = "GALAXY",
    ["fifth mutation"]                             = "YINYANG",
    ["5th mutation"]                               = "YINYANG",
    ["sixth mutation"]                             = "RADIOACTIVE",
    ["6th mutation"]                               = "RADIOACTIVE",
    ["seventh mutation"]                           = "CURSED",
    ["7th mutation"]                               = "CURSED",
    ["eighth mutation"]                            = "DIVINE",
    ["8th mutation"]                               = "DIVINE",
    ["ninth mutation"]                             = "CYBER",
    ["9th mutation"]                               = "CYBER",
    ["tenth mutation"]                             = "PHANTOM",
    ["10th mutation"]                              = "PHANTOM",
    ["eleventh mutation"]                          = "CRYSTAL",
    ["11th mutation"]                              = "CRYSTAL",
    ["twelfth mutation"]                           = "ECLIPSE",
    ["12th mutation"]                              = "ECLIPSE",
    ["thirteenth mutation"]                        = "HACKER",
    ["13th mutation"]                              = "HACKER",
    ["mutation 1"]                                 = "BLOODROT",
    ["mutation number 1"]                          = "BLOODROT",
    ["mutation 2"]                                 = "CANDY",
    ["mutation number 2"]                          = "CANDY",
    ["mutation 3"]                                 = "LAVA",
    ["mutation number 3"]                          = "LAVA",
    ["mutation 4"]                                 = "GALAXY",
    ["mutation number 4"]                          = "GALAXY",
    ["mutation 5"]                                 = "YINYANG",
    ["mutation number 5"]                          = "YINYANG",
    ["mutation 6"]                                 = "RADIOACTIVE",
    ["mutation number 6"]                          = "RADIOACTIVE",
    ["mutation 7"]                                 = "CURSED",
    ["mutation number 7"]                          = "CURSED",
    ["mutation 8"]                                 = "DIVINE",
    ["mutation number 8"]                          = "DIVINE",
    ["mutation 9"]                                 = "CYBER",
    ["mutation number 9"]                          = "CYBER",
    ["mutation 10"]                                = "PHANTOM",
    ["mutation number 10"]                         = "PHANTOM",
    ["mutation 11"]                                = "CRYSTAL",
    ["mutation number 11"]                         = "CRYSTAL",
    ["mutation 12"]                                = "ECLIPSE",
    ["mutation number 12"]                         = "ECLIPSE",
    ["mutation 13"]                                = "HACKER",
    ["mutation number 13"]                         = "HACKER",
    ["evil mutation"]                              = "CURSED",
    ["evil"]                                       = "CURSED",
    ["cursed mutation"]                            = "CURSED",
    ["angelic mutation"]                           = "DIVINE",
    ["angelic"]                                    = "DIVINE",
    ["divine mutation"]                            = "DIVINE",
    ["good mutation"]                              = "DIVINE",
    ["best mutation"]                              = "HACKER",
    ["best mutation currently"]                    = "HACKER",
    ["best mutation right now"]                    = "HACKER",
    ["best mutation rn"]                           = "HACKER",
    ["top mutation"]                               = "HACKER",
    ["latest mutation"]                            = "HACKER",
    ["most recent mutation"]                       = "HACKER",
    ["most recent"]                                = "HACKER",
    ["newest mutation"]                            = "HACKER",
    ["last mutation"]                              = "HACKER",
    ["best looking mutation for meowl"]            = "CYBER",
    ["best looking mutation on meowl"]             = "CYBER",
    ["best mutation for meowl visually"]           = "CYBER",
    ["best visual mutation for meowl"]             = "CYBER",
    ["best visual mutation on meowl"]              = "CYBER",
    ["divinecursed"]                               = "DIVINECURSED",
    ["curseddivine"]                               = "CURSEDDIVINE",
    ["green mutation"]                             = "RADIOACTIVE",
    ["turns green"]                                = "RADIOACTIVE",
    ["green"]                                      = "RADIOACTIVE",
    ["purple mutation"]                            = "GALAXY",
    ["turns purple"]                               = "GALAXY",
    ["purple"]                                     = "GALAXY",
    ["black and white mutation"]                   = "YINYANG",
    ["black mutation"]                             = "YINYANG",
    ["turns black"]                                = "YINYANG",
    ["black and white"]                            = "YINYANG",
    ["black"]                                      = "BLACK",
    ["yellow mutation"]                            = "DIVINE",
    ["turns yellow"]                               = "DIVINE",
    ["yellow"]                                     = "DIVINE",
    ["red mutation"]                               = "CURSED",
    ["turns red"]                                  = "CURSED",
    ["red"]                                        = "CURSED",
    ["orange mutation"]                            = "LAVA",
    ["turns orange"]                               = "LAVA",
    ["orange"]                                     = "LAVA",
    ["blue mutation"]                              = "DIAMOND",
    ["blue"]                                       = "BLUE",
    ["pink mutation"]                              = "CANDY",
    ["gold"]                                       = "GOLD",
    ["diamond"]                                    = "DIAMOND",
    ["bloodrot"]                                   = "BLOODROT",
    ["bloodrot mutation"]                          = "BLOODROT",
    ["bloodrot date"]                              = "JUNE2025",
    ["bloodrot day"]                               = "7",
    ["bloodrot month"]                             = "JUNE",
    ["bloodrot year"]                              = "2025",
    ["rainbow"]                                    = "RAINBOW",
    ["candy"]                                      = "CANDY",
    ["lava"]                                       = "LAVA",
    ["galaxy"]                                     = "GALAXY",
    ["yinyang"]                                    = "YINYANG",
    ["radioactive"]                                = "RADIOACTIVE",
    ["cursed"]                                     = "CURSED",
    ["divine"]                                     = "DIVINE",
    ["cyber"]                                      = "CYBER",
    ["phantom"]                                    = "PHANTOM",
    ["crystal"]                                    = "CRYSTAL",
    ["eclipse"]                                    = "ECLIPSE",
    ["hacker"]                                     = "HACKER",
    ["color of gold mutation"]                     = "YELLOW",
    ["color of diamond mutation"]                  = "BLUE",
    ["color of bloodrot mutation"]                 = "RED",
    ["color of rainbow mutation"]                  = "RAINBOW",
    ["color of candy mutation"]                    = "PINK",
    ["color of lava mutation"]                     = "ORANGE",
    ["color of galaxy mutation"]                   = "PURPLE",
    ["color of yinyang mutation"]                  = "BLACK",
    ["color of radioactive mutation"]              = "GREEN",
    ["color of cursed mutation"]                   = "RED",
    ["color of divine mutation"]                   = "YELLOW",
    ["color of cyber mutation"]                    = "BLUE",
    ["color of phantom mutation"]                  = "BLACK",
    ["color of crystal mutation"]                  = "BLUEPURPLE",
    ["color of eclipse mutation"]                  = "BLACKYELLOW",
    ["color of hacker mutation"]                   = "GREEN",
    ["divine color"]                               = "YELLOW",
    ["cursed color"]                               = "RED",
    ["radioactive color"]                          = "GREEN",
    ["galaxy color"]                               = "PURPLE",
    ["yinyang color"]                              = "BLACK",
    ["lava color"]                                 = "ORANGE",
    ["what number is bloodrot"]                    = "1",
    ["what number is candy"]                       = "2",
    ["what number is lava"]                        = "3",
    ["what number is galaxy"]                      = "4",
    ["what number is yinyang"]                     = "5",
    ["what number is radioactive"]                 = "6",
    ["what number is cursed"]                      = "7",
    ["what number is divine"]                      = "8",
    ["what number is cyber"]                       = "9",
    ["what number is phantom"]                     = "10",
    ["what number is crystal"]                     = "11",
    ["what number is eclipse"]                     = "12",
    ["what number is hacker"]                      = "13",
    ["gold multiplier"]                            = "1.25X",
    ["diamond multiplier"]                         = "1.5X",
    ["bloodrot multiplier"]                        = "2X",
    ["candy multiplier"]                           = "4X",
    ["lava multiplier"]                            = "6X",
    ["galaxy multiplier"]                          = "7X",
    ["yinyang multiplier"]                         = "7.5X",
    ["radioactive multiplier"]                     = "8.5X",
    ["cursed multiplier"]                          = "9X",
    ["rainbow multiplier"]                         = "10X",
    ["cyber multiplier"]                           = "11X",
    ["phantom multiplier"]                         = "11.5X",
    ["divine multiplier"]                          = "12X",
    ["crystal multiplier"]                         = "13X",
    ["eclipse multiplier"]                         = "14X",
    ["hacker multiplier"]                          = "15X",

    -- =====================================================================
    -- MACHINES (20 TOTAL / HAUNTED FUSE & BROS MACHINE)
    -- =====================================================================
    ["first machine"]                              = "RAINBOWMACHINE",
    ["1st machine"]                                = "RAINBOWMACHINE",
    ["1st machine added"]                          = "RAINBOWMACHINE",
    ["1st machine date"]                           = "JUNE2025",
    ["1st machine day"]                            = "21",
    ["1st machine month"]                          = "JUNE",
    ["1st machine year"]                           = "2025",
    ["second machine"]                             = "BUBBLEGUMMACHINE",
    ["2nd machine"]                                = "BUBBLEGUMMACHINE",
    ["third machine"]                              = "FUSEMACHINE",
    ["3rd machine"]                                = "FUSEMACHINE",
    ["fourth machine"]                             = "CRAFTMACHINE",
    ["4th machine"]                                = "CRAFTMACHINE",
    ["fifth machine"]                              = "WITCHFUSE",
    ["5th machine"]                                = "WITCHFUSE",
    ["sixth machine"]                              = "BRAINROTDEALER",
    ["6th machine"]                                = "BRAINROTDEALER",
    ["seventh machine"]                            = "BRAINROTTRADER",
    ["7th machine"]                                = "BRAINROTTRADER",
    ["eighth machine"]                             = "SANTASFUSE",
    ["8th machine"]                                = "SANTASFUSE",
    ["ninth machine"]                              = "SANTASSHOP",
    ["9th machine"]                                = "SANTASSHOP",
    ["tenth machine"]                              = "NEWYEARSMACHINE",
    ["10th machine"]                               = "NEWYEARSMACHINE",
    ["eleventh machine"]                           = "DUELSMACHINE",
    ["11th machine"]                               = "DUELSMACHINE",
    ["twelfth machine"]                            = "CUPIDSMACHINE",
    ["12th machine"]                               = "CUPIDSMACHINE",
    ["thirteenth machine"]                         = "TRADEMACHINE",
    ["13th machine"]                               = "TRADEMACHINE",
    ["fourteenth machine"]                         = "DIVINEFUSE",
    ["14th machine"]                               = "DIVINEFUSE",
    ["fifteenth machine"]                          = "EGGINCUBATOR",
    ["15th machine"]                               = "EGGINCUBATOR",
    ["sixteenth machine"]                          = "CYBERCRAFTMACHINE",
    ["16th machine"]                               = "CYBERCRAFTMACHINE",
    ["seventeenth machine"]                        = "SUMMERFUSE",
    ["17th machine"]                               = "SUMMERFUSE",
    ["eighteenth machine"]                         = "LOSTRADERS",
    ["18th machine"]                               = "LOSTRADERS",
    ["nineteenth machine"]                         = "HAUNTEDFUSE",
    ["19th machine"]                               = "HAUNTEDFUSE",
    ["twentieth machine"]                          = "BROSMACHINE",
    ["20th machine"]                               = "BROSMACHINE",
    ["machine 1"]                                  = "RAINBOWMACHINE",
    ["machine number 1"]                           = "RAINBOWMACHINE",
    ["machine 2"]                                  = "BUBBLEGUMMACHINE",
    ["machine number 2"]                           = "BUBBLEGUMMACHINE",
    ["machine 3"]                                  = "FUSEMACHINE",
    ["machine number 3"]                           = "FUSEMACHINE",
    ["machine 4"]                                  = "CRAFTMACHINE",
    ["machine number 4"]                           = "CRAFTMACHINE",
    ["machine 5"]                                  = "WITCHFUSE",
    ["machine number 5"]                           = "WITCHFUSE",
    ["machine 6"]                                  = "BRAINROTDEALER",
    ["machine number 6"]                           = "BRAINROTDEALER",
    ["machine 7"]                                  = "BRAINROTTRADER",
    ["machine number 7"]                           = "BRAINROTTRADER",
    ["machine 8"]                                  = "SANTASFUSE",
    ["machine number 8"]                           = "SANTASFUSE",
    ["machine 9"]                                  = "SANTASSHOP",
    ["machine number 9"]                           = "SANTASSHOP",
    ["machine 10"]                                 = "NEWYEARSMACHINE",
    ["machine number 10"]                          = "NEWYEARSMACHINE",
    ["machine 11"]                                 = "DUELSMACHINE",
    ["machine number 11"]                          = "DUELSMACHINE",
    ["machine 12"]                                 = "CUPIDSMACHINE",
    ["machine number 12"]                          = "CUPIDSMACHINE",
    ["machine 13"]                                 = "TRADEMACHINE",
    ["machine number 13"]                          = "TRADEMACHINE",
    ["machine 14"]                                 = "DIVINEFUSE",
    ["machine number 14"]                          = "DIVINEFUSE",
    ["machine 15"]                                 = "EGGINCUBATOR",
    ["machine number 15"]                          = "EGGINCUBATOR",
    ["machine 16"]                                 = "CYBERCRAFTMACHINE",
    ["machine number 16"]                          = "CYBERCRAFTMACHINE",
    ["machine 17"]                                 = "SUMMERFUSE",
    ["machine number 17"]                          = "SUMMERFUSE",
    ["machine 18"]                                 = "LOSTRADERS",
    ["machine number 18"]                          = "LOSTRADERS",
    ["machine 19"]                                 = "HAUNTEDFUSE",
    ["machine number 19"]                          = "HAUNTEDFUSE",
    ["machine 20"]                                 = "BROSMACHINE",
    ["machine number 20"]                          = "BROSMACHINE",
    ["rainbowmachine"]                             = "RAINBOWMACHINE",
    ["bubblegummachine"]                           = "BUBBLEGUMMACHINE",
    ["fusemachine"]                                = "FUSEMACHINE",
    ["craftmachine"]                               = "CRAFTMACHINE",
    ["witchfuse"]                                  = "WITCHFUSE",
    ["brainrotdealer"]                             = "BRAINROTDEALER",
    ["brainrottrader"]                             = "BRAINROTTRADER",
    ["santasfuse"]                                 = "SANTASFUSE",
    ["santasshop"]                                 = "SANTASSHOP",
    ["newyearsmachine"]                            = "NEWYEARSMACHINE",
    ["duelsmachine"]                               = "DUELSMACHINE",
    ["cupidsmachine"]                              = "CUPIDSMACHINE",
    ["trademachine"]                               = "TRADEMACHINE",
    ["divinefuse"]                                 = "DIVINEFUSE",
    ["eggincubator"]                               = "EGGINCUBATOR",
    ["cybercraftmachine"]                          = "CYBERCRAFTMACHINE",
    ["summerfuse"]                                 = "SUMMERFUSE",
    ["lostraders"]                                 = "LOSTRADERS",
    ["hauntedfuse"]                                = "HAUNTEDFUSE",
    ["brosmachine"]                                = "BROSMACHINE",
    ["newest machine"]                             = "BROSMACHINE",
    ["last machine"]                               = "BROSMACHINE",
    ["latest machine"]                             = "BROSMACHINE",
    ["current machine"]                            = "BROSMACHINE",
    ["active machine"]                             = "BROSMACHINE",
    ["1st fuse"]                                   = "LAFUSEMACHINE",
    ["1st fuse machine"]                           = "LAFUSEMACHINE",
    ["1st fuse date"]                              = "AUGUST2025",
    ["1st fuse day"]                               = "1",
    ["1st fuse month"]                             = "AUGUST",
    ["1st fuse year"]                              = "2025",
    ["2nd fuse"]                                   = "WITCHFUSE",
    ["2nd fuse machine"]                           = "WITCHFUSE",
    ["2nd fuse date"]                              = "OCTOBER2025",
    ["2nd fuse day"]                               = "11",
    ["2nd fuse month"]                             = "OCTOBER",
    ["2nd fuse year"]                              = "2025",
    ["3rd fuse"]                                   = "SANTAFUSE",
    ["3rd fuse machine"]                           = "SANTAFUSE",
    ["3rd fuse date"]                              = "DECEMBER2025",
    ["3rd fuse day"]                               = "6",
    ["3rd fuse month"]                             = "DECEMBER",
    ["3rd fuse year"]                              = "2025",
    ["4th fuse"]                                   = "DIVINEFUSE",
    ["4th fuse machine"]                           = "DIVINEFUSE",
    ["4th fuse date"]                              = "MARCH2026",
    ["4th fuse day"]                               = "7",
    ["4th fuse month"]                             = "MARCH",
    ["4th fuse year"]                              = "2026",
    ["5th fuse"]                                   = "SUMMERFUSE",
    ["5th fuse machine"]                           = "SUMMERFUSE",
    ["5th fuse date"]                              = "MAY2026",
    ["5th fuse day"]                               = "23",
    ["5th fuse month"]                             = "MAY",
    ["5th fuse year"]                              = "2026",
    ["6th fuse"]                                   = "HAUNTEDFUSE",
    ["6th fuse machine"]                           = "HAUNTEDFUSE",
    ["1st craft"]                                  = "SEPTEMBER2025",
    ["1st craft machine"]                          = "SEPTEMBER2025",
    ["1st craft day"]                              = "6",
    ["1st craft month"]                            = "SEPTEMBER",
    ["1st craft year"]                             = "2025",
    ["admin machine"]                              = "NOVEMBER2025",
    ["admin machine day"]                          = "29",
    ["admin machine month"]                        = "NOVEMBER",
    ["admin machine year"]                         = "2025",

    -- =====================================================================
    -- BRAINROTS & TOP INCOME STATS (NEW - POINT 6 & FIXED CONFLICTS)
    -- =====================================================================
    ["og brainrot cannot be obtained"]             = "HEADLESSHORSEMAN",
    ["headless horseman"]                          = "HEADLESSHORSEMAN",
    ["rarest brainrot"]                            = "SPYDERELEPHANT",
    ["rarest"]                                     = "SPYDERELEPHANT",
    ["only 25 exist"]                              = "SPYDERELEPHANT",
    ["unobtainable brainrot"]                      = "HEADLESSHORSEMAN",
    ["unobtainable"]                               = "HEADLESSHORSEMAN",
    ["best brainrot"]                              = "SPYDERELEPHANT",
    ["best brainrot in game"]                      = "SPYDERELEPHANT",
    ["best brainrot in the game"]                  = "SPYDERELEPHANT",
    ["strongest brainrot"]                         = "SPYDERELEPHANT",
    ["highest income brainrot"]                    = "SPYDERELEPHANT",
    ["spyder elephant income"]                     = "1B",
    ["spyder elephant money"]                      = "1B",
    ["bird bros income"]                           = "77.5M",
    ["los keymen income"]                          = "7.75M",
    ["keyman income"]                              = "2.4M",
    ["best brainrot except spyder elephant"]       = "STRAWBERRYELEPHANT",
    ["best brainrot except spyderelephant"]        = "STRAWBERRYELEPHANT",
    ["best brainrot without spyder elephant"]      = "STRAWBERRYELEPHANT",
    ["best brainrot without spyderelephant"]       = "STRAWBERRYELEPHANT",
    ["2nd best"]                                   = "STRAWBERRYELEPHANT",
    ["2nd best brainrot"]                          = "STRAWBERRYELEPHANT",
    ["2nd best brainrot in game"]                  = "STRAWBERRYELEPHANT",
    ["2nd best brainrot in the game"]              = "STRAWBERRYELEPHANT",
    ["first og added"]                             = "STRAWBERRYELEPHANT",
    ["1st og"]                                     = "STRAWBERRYELEPHANT",
    ["1st og brainrot"]                            = "STRAWBERRYELEPHANT",
    ["second og added"]                            = "MEOWL",
    ["2nd og"]                                     = "MEOWL",
    ["2nd og brainrot"]                            = "MEOWL",
    ["third og added"]                             = "SKIBIDITOILET",
    ["3rd og"]                                     = "SKIBIDITOILET",
    ["3rd og brainrot"]                            = "SKIBIDITOILET",
    ["fourth og added"]                            = "HEADLESSHORSEMAN",
    ["4th og"]                                     = "HEADLESSHORSEMAN",
    ["4th og brainrot"]                            = "HEADLESSHORSEMAN",
    ["fifth og added"]                             = "JOHNPORK",
    ["5th og"]                                     = "JOHNPORK",
    ["5th og brainrot"]                            = "JOHNPORK",
    ["sixth og added"]                             = "SPYDERELEPHANT",
    ["6th og"]                                     = "SPYDERELEPHANT",
    ["6th og brainrot"]                            = "SPYDERELEPHANT",
    ["og 1"]                                       = "STRAWBERRYELEPHANT",
    ["og number 1"]                                = "STRAWBERRYELEPHANT",
    ["og 2"]                                       = "MEOWL",
    ["og number 2"]                                = "MEOWL",
    ["og 3"]                                       = "SKIBIDITOILET",
    ["og number 3"]                                = "SKIBIDITOILET",
    ["og 4"]                                       = "HEADLESSHORSEMAN",
    ["og number 4"]                                = "HEADLESSHORSEMAN",
    ["og 5"]                                       = "JOHNPORK",
    ["og number 5"]                                = "JOHNPORK",
    ["og 6"]                                       = "SPYDERELEPHANT",
    ["og number 6"]                                = "SPYDERELEPHANT",
    ["first brainrot added"]                       = "NOOBINIPIZZANINI",
    ["1st brainrot"]                               = "NOOBINIPIZZANINI",
    ["oldest brainrot"]                            = "NOOBINIPIZZANINI",
    ["worst brainrot"]                             = "NOOBINIPIZZANINI",
    ["most common brainrot"]                       = "NOOBINIPIZZANINI",
    ["least rare brainrot"]                        = "NOOBINIPIZZANINI",
    ["weakest brainrot"]                           = "NOOBINIPIZZANINI",
    ["common brainrot"]                            = "NOOBINIPIZZANINI",
    ["most popular brainrot"]                      = "DRAGONCANNELONNI",
    ["1st god"]                                    = "TRALALEROTRALALA",
    ["1st brainrot god"]                           = "TRALALEROTRALALA",
    ["1st secret"]                                 = "LAVACCASATURNOSATURNITA",
    ["1st secret brainrot"]                        = "LAVACCASATURNOSATURNITA",
    ["1st secret in sab"]                          = "LAVACCASATURNOSATURNITA",
    ["1st secret in the game"]                     = "LAVACCASATURNOSATURNITA",
    ["worst secret"]                               = "KARKERKARKURKUR",
    ["secret"]                                     = "KARKERKARKURKUR",
    ["bad secret"]                                 = "KARKERKARKURKUR",

    -- =====================================================================
    -- LATEST UPDATE 77 & ADMIN ABUSE BRAINROTS
    -- =====================================================================
    ["added in todays admin abuse"]                = "BIRDBROS",
    ["added in todays update"]                     = "BIRDBROS",
    ["added today"]                                = "BIRDBROS",
    ["admin abuse brainrot"]                       = "BIRDBROS",
    ["best admin abuse brainrot"]                  = "BIRDBROS",
    ["best brainrot added"]                        = "BIRDBROS",
    ["best brainrot added admin abuse"]            = "BIRDBROS",
    ["best brainrot added in today admin abuse"]   = "BIRDBROS",
    ["best brainrot added in today update"]        = "BIRDBROS",
    ["best brainrot added in todays admin abuse"]  = "BIRDBROS",
    ["best brainrot added in todays update"]       = "BIRDBROS",
    ["best brainrot added today"]                  = "BIRDBROS",
    ["best brainrot admin abuse"]                  = "BIRDBROS",
    ["best brainrot in admin abuse"]               = "BIRDBROS",
    ["best brainrot in today update"]              = "BIRDBROS",
    ["best brainrot in todays admin abuse"]        = "BIRDBROS",
    ["best brainrot in todays update"]             = "BIRDBROS",
    ["best brainrot that was added today"]         = "BIRDBROS",
    ["best brainrot today"]                        = "BIRDBROS",
    ["best brainrot today update"]                 = "BIRDBROS",
    ["best brainrot todays update"]                = "BIRDBROS",
    ["best brainrot we added today"]               = "BIRDBROS",
    ["best new brainrot"]                          = "BIRDBROS",
    ["brainrot added in todays admin abuse"]       = "BIRDBROS",
    ["brainrot added in todays update"]            = "BIRDBROS",
    ["brainrot added today"]                       = "BIRDBROS",
    ["brainrot in todays admin abuse"]             = "BIRDBROS",
    ["brainrot in todays update"]                  = "BIRDBROS",
    ["brainrot that was added today"]              = "BIRDBROS",
    ["latest brainrot"]                            = "BIRDBROS",
    ["newest brainrot"]                            = "BIRDBROS",
    ["red carpet brainrot"]                        = "KEYMAN",

    -- =====================================================================
    -- SPECIFIC BRAINROTS & LTM
    -- =====================================================================
    ["1st bee"]                                    = "BEELOCO",
    ["1st bee brainrot"]                           = "BEELOCO",
    ["bee loco"]                                   = "BEELOCO",
    ["best bee brainrot"]                          = "ORCHIDOX",
    ["best bee shop brainrot"]                     = "ORCHIDOX",
    ["1st snake"]                                  = "HYDRASERPENT",
    ["1st snake brainrot"]                         = "HYDRASERPENT",
    ["3 headed"]                                   = "HYDRASERPENT",
    ["3 headed brainrot"]                          = "HYDRASERPENT",
    ["3 headed snake"]                             = "HYDRASERPENT",
    ["6th mythical"]                               = "HYDRASERPENT",
    ["6th mythical creature"]                      = "HYDRASERPENT",
    ["brother of hydra bunny"]                     = "CERBERUS",
    ["hydra bunny brother"]                        = "CERBERUS",
    ["hydra bunny"]                                = "CERBERUS",
    ["cerberus"]                                   = "CERBERUS",
    ["best brainrot from previous gamemode"]       = "HYDRABUNNY",
    ["best brainrot from previous ltm"]            = "HYDRABUNNY",
    ["best egg"]                                   = "DRAGONEGG",
    ["best egg in game"]                           = "DRAGONEGG",
    ["best egg in ltm"]                            = "DRAGONEGG",
    ["best egg from previous gamemode"]            = "HYDRABUNNYEGG",
    ["best egg from previous ltm"]                 = "HYDRABUNNYEGG",
    ["best fuse brainrot"]                         = "GRIFFIN",
    ["best fuse machine brainrot"]                 = "GRIFFIN",
    ["best new brainrot in ltm"]                   = "DRACULINO",
    ["brainrot from cave island"]                  = "DRACULINO",
    ["brainrot obtained from cave island"]         = "DRACULINO",
    ["1st taco"]                                   = "TIPITOPITACO",
    ["1st taco brainrot"]                          = "TIPITOPITACO",
    ["best taco"]                                  = "LATACOCOMBINASION",
    ["best taco brainrot"]                         = "LATACOCOMBINASION",
    ["1st taco merchant"]                          = "SAMMYNITRUCKINI",
    ["1st best taco merchant"]                     = "SAMMYNITRUCKINI",
    ["best taco merchant"]                         = "SAMMYNITRUCKINI",
    ["best reskin"]                                = "SAMMYNITRUCKINI",
    ["best reskin of sammy"]                       = "SAMMYNITRUCKINI",
    ["2nd taco merchant"]                          = "NACHORILLA",
    ["2nd best taco merchant"]                     = "NACHORILLA",
    ["3rd taco merchant"]                          = "TACOTURBOTACORITO",
    ["3rd best taco merchant"]                     = "TACOTURBOTACORITO",
    ["4th taco merchant"]                          = "BURRITOBAT",
    ["4th best taco merchant"]                     = "BURRITOBAT",
    ["1st brainrot that got removed"]              = "TUNGTUNGSAHUR",
    ["1st removed brainrot"]                       = "TUNGTUNGSAHUR",
    ["brainrot deleted"]                           = "TUNGTUNGSAHUR",
    ["brainrot removed"]                           = "TUNGTUNGSAHUR",
    ["2nd brainrot that got removed"]              = "CROCIDILOPENISINI",
    ["2nd removed brainrot"]                       = "CROCIDILOPENISINI",
    ["2 brainrots removed"]                        = "TUNGTUNGSAHURCROCIDILOPENISINI",
    ["all removed brainrots"]                      = "TUNGTUNGSAHURCROCIDILOPENISINI",
    ["1st brainrot that was reworked"]             = "SAMMYNISPYDERINI",
    ["1st reworked brainrot"]                      = "SAMMYNISPYDERINI",
    ["2nd brainrot that was reworked"]             = "UNCLITOSAMITO",
    ["2nd reworked brainrot"]                      = "UNCLITOSAMITO",
    ["3rd brainrot that was reworked"]             = "GATTATINONYANINO",
    ["3rd reworked brainrot"]                      = "GATTATINONYANINO",
    ["3 brainrots reworked"]                       = "SAMMYNISPYDERINIUNCLITOSAMITOGATTATINONYANINO",
    ["all reworked brainrots"]                     = "SAMMYNISPYDERINIUNCLITOSAMITOGATTATINONYANINO",
    ["1 of 1"]                                     = "1OF1",
    ["1of1"]                                       = "1OF1",
    ["1 of 1 brainrots"]                           = "155",
    ["1 of 1 exist"]                               = "155",
    ["155"]                                        = "155",
    ["57 5"]                                       = "CANDINIFLUFFINI",
    ["95 income"]                                  = "LAFUSEMACHINE",
    ["95m"]                                        = "LAFUSEMACHINE",
    ["95m sec"]                                    = "LAFUSEMACHINE",
    ["aquadragon"]                                 = "DRAGONAQUANINI",
    ["aquanini"]                                   = "DRAGONAQUANINI",
    ["antonio"]                                    = "GREEN",
    ["antonio color"]                              = "GREEN",
    ["arcadragon"]                                 = "RED",
    ["arcadragon color"]                           = "RED",
    ["blue suit of signore carapace"]               = "BLUE",
    ["bombardini tortini"]                         = "BOMBARDINITORTINII",
    ["bombardinitortinii"]                         = "BOMBARDINITORTINII",
    ["aura"]                                       = "AURA",
    ["backrooms"]                                  = "BACKROOMS",

    -- =====================================================================
    -- RARITIES
    -- =====================================================================
    ["highest rarity"]                             = "OG",
    ["rarest rarity"]                              = "OG",
    ["top rarity"]                                 = "OG",
    ["best rarity"]                                = "OG",
    ["6th rarity"]                                 = "OG",
    ["sixth rarity"]                               = "OG",
    ["lowest rarity"]                              = "COMMON",
    ["worst rarity"]                               = "COMMON",
    ["common rarity"]                              = "COMMON",
    ["1st rarity"]                                 = "COMMON",
    ["second rarity"]                              = "UNCOMMON",
    ["2nd rarity"]                                 = "UNCOMMON",
    ["third rarity"]                               = "RARE",
    ["3rd rarity"]                                 = "RARE",
    ["fourth rarity"]                              = "EPIC",
    ["4th rarity"]                                 = "EPIC",
    ["fifth rarity"]                               = "LEGENDARY",
    ["5th rarity"]                                 = "LEGENDARY",
    ["uncommon"]                                   = "UNCOMMON",
    ["rare"]                                       = "RARE",
    ["epic"]                                       = "EPIC",
    ["legendary"]                                  = "LEGENDARY",
    ["og"]                                         = "OG",
    ["common"]                                     = "COMMON",

    -- =====================================================================
    -- TRIVIA & ADMIN ABUSE WAR
    -- =====================================================================
    ["fire represents"]                            = "DRAGON",
    ["fire stands for"]                            = "DRAGON",
    ["fire symbol"]                                = "DRAGON",
    ["fire meaning"]                               = "DRAGON",
    ["fire brainrot"]                              = "DRAGON",
    ["fire"]                                       = "DRAGON",
    ["dragon"]                                     = "DRAGON",
    ["won the world cup"]                          = "SPAIN",
    ["world cup winner"]                           = "SPAIN",
    ["world cup"]                                  = "SPAIN",
    ["won world cup"]                              = "SPAIN",
    ["football world cup"]                         = "SPAIN",
    ["worst game owner"]                           = "SECRETLOKII",
    ["most boring game owner"]                     = "SECRETLOKII",
    ["worst owner"]                                = "SECRETLOKII",
    ["boring owner"]                               = "SECRETLOKII",
    ["most boring owner"]                          = "SECRETLOKII",
    ["better loki"]                                = "JANDEL",
    ["better lokii"]                               = "JANDEL",
    ["better secretlokii"]                         = "JANDEL",
    ["better luckymatg"]                           = "JANDEL",
    ["most boring game on roblox"]                 = "KEYBOARDESCAPE",
    ["boring game"]                                = "KEYBOARDESCAPE",
    ["most boring game"]                           = "KEYBOARDESCAPE",
    ["boring roblox game"]                         = "KEYBOARDESCAPE",
    ["1 speed keyboard escape"]                    = "1SPEEDKEYBOARDESCAPE",
    ["1speedkeyboardescape"]                       = "1SPEEDKEYBOARDESCAPE",
    ["better 1speedkeyboardescape"]                = "GROWAGARDEN",
    ["better than 1 speed keyboard escape"]        = "GROWAGARDEN",
    ["spawned during admin abuse war"]             = "RACOONINIJANDELINI",
    ["admin war brainrot"]                         = "RACOONINIJANDELINI",
    ["spawned in admin war"]                       = "RACOONINIJANDELINI",
    ["who did i fight in the admin abuse war"]     = "JANDEL",
    ["fought in admin abuse war"]                  = "JANDEL",
    ["who did sammy fight"]                        = "JANDEL",
    ["sammy fought"]                               = "JANDEL",
    ["fight in admin war"]                         = "JANDEL",
    ["admin abuse"]                                = "JANDEL",
    ["won the admin abuse war"]                    = "GROWAGARDEN",
    ["admin abuse war"]                            = "GROWAGARDEN",
    ["who won admin war"]                          = "GROWAGARDEN",
    ["admin war winner"]                           = "GROWAGARDEN",
    ["admin war"]                                  = "GROWAGARDEN",
    ["maximum server size"]                        = "EIGHT",
    ["max server size"]                            = "EIGHT",
    ["server size"]                                = "EIGHT",
    ["how many players"]                           = "EIGHT",
    ["max players"]                                = "EIGHT",
    ["players"]                                    = "EIGHT",
    ["player count"]                               = "EIGHT",
    ["server"]                                     = "EIGHT",
    ["how many players in server"]                 = "EIGHT",
    ["server capacity"]                            = "EIGHT",
    ["players per server"]                         = "EIGHT",
    ["max server"]                                 = "EIGHT",

    -- =====================================================================
    -- GAME META & TOTAL COUNTS
    -- =====================================================================
    ["game name"]                                  = "STEALABRAINROT",
    ["name of the game"]                           = "STEALABRAINROT",
    ["sab"]                                        = "STEALABRAINROT",
    ["sab stands for"]                             = "STEALABRAINROT",
    ["full name"]                                  = "STEALABRAINROT",
    ["what is sab"]                                = "STEALABRAINROT",
    ["steal a brainrot"]                           = "STEALABRAINROT",
    ["full game name"]                             = "STEALABRAINROT",
    ["game full name"]                             = "STEALABRAINROT",
    ["sab full name"]                              = "STEALABRAINROT",
    ["number of mutations"]                        = "16",
    ["how many mutations"]                         = "16",
    ["total mutations"]                            = "SIXTEEN",
    ["mutation count"]                             = "SIXTEEN",
    ["number of machines"]                         = "20",
    ["how many machines"]                          = "20",
    ["total machines"]                             = "20",
    ["machine count"]                              = "TWENTY",
    ["total rarities"]                             = "SIX",
    ["how many rarities"]                          = "SIX",
    ["number of rarities"]                         = "SIX",
    ["rarities"]                                   = "SIX",
    ["rarity count"]                               = "SIX",
    ["brainrot count"]                             = "571",
    ["how many brainrots"]                         = "571",
    ["number brainrots"]                           = "571",
    ["total brainrots"]                            = "571",
    ["how many og brainrots"]                      = "SIX",
    ["total og brainrots"]                         = "SIX",
    ["og count"]                                   = "SIX",
    ["type of game"]                               = "SIMULATOR",
    ["game genre"]                                 = "SIMULATOR",
    ["genre"]                                      = "SIMULATOR",
    ["game type"]                                  = "SIMULATOR",
    ["what type"]                                  = "SIMULATOR",
    ["sab genre"]                                  = "SIMULATOR",
    ["sab type"]                                   = "SIMULATOR",
    ["first update"]                               = "MUTATIONS",
    ["1st update"]                                 = "MUTATIONS",
    ["update"]                                     = "MUTATIONS"
}

-- QUESTION NORMALISATION + LOCAL LOOKUP
local WORD_ALIAS = {
    favourite = "favorite", fav = "favorite", favorites = "favorite",
    colour = "color", colours = "color", colors = "color",
    whats = "what is", ["what's"] = "what is",
    whos = "who is", ["who's"] = "who is",
    wheres = "where is", whens = "when is",
    u = "you", ur = "your", pls = "", please = "",
    ["sammy's"] = "sammys", ["i'm"] = "i am",
}

local FILLERS = {
    "what is", "what are", "what was", "what were", "what do", "what does",
    "who is", "who was", "who are", "when is", "when was", "where is",
    "where are", "how old", "how many", "how much", "do you know",
    "can you tell me", "can you tell", "tell me", "i need", "give me",
    "answer me", "say", "type", "write", "the answer to", "question",
    "am i", "do i", "did i", "have i", "is my", "is the", "is a",
}
local NUMWORDS = {
    first = 1, second = 2, third = 3, fourth = 4, fifth = 5, sixth = 6,
    seventh = 7, eighth = 8, ninth = 9, tenth = 10, eleventh = 11,
    twelfth = 12, thirteenth = 13, fourteenth = 14, fifteenth = 15,
    sixteenth = 16, seventeenth = 17, eighteenth = 18,
}
local CARDINALS = {
    one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7,
    eight = 8, nine = 9, ten = 10, eleven = 11, twelve = 12,
    thirteen = 13, fourteen = 14, fifteen = 15, sixteen = 16,
    seventeen = 17, eighteen = 18,
}
local ORD_SUFFIX = { [1] = "1st", [2] = "2nd", [3] = "3rd" }
local function ordinal(n) return ORD_SUFFIX[n] or (tostring(n) .. "th") end

local function applyAliases(s)
    local out = {}
    for word in s:gmatch("%S+") do
        local swapped = WORD_ALIAS[word]
        if swapped ~= nil then
            if swapped ~= "" then out[#out + 1] = swapped end
        else
            out[#out + 1] = word
        end
    end
    return table.concat(out, " ")
end
local function basicClean(s)
    s = tostring(s or ""):lower()
    s = s:gsub("[%?%!%.%,%;%:\"'`]", " ")
    s = s:gsub("%s+", " ")
    return trim(s)
end

local function stripFillers(s)
    local out = " " .. s .. " "
    for _, filler in ipairs(FILLERS) do
        out = out:gsub("%s" .. filler:gsub("%%", "%%%%") .. "%s", " ")
    end
    out = out:gsub("%s+my%s+", " "):gsub("^%s*my%s+", " ")
    out = out:gsub("%s+sammys?%s+", " "):gsub("^%s*sammys?%s+", " ")
    out = out:gsub("%s+the%s+", " "):gsub("%s+of%s+", " "):gsub("%s+for%s+", " ")
    out = out:gsub("%s+a%s+", " "):gsub("%s+an%s+", " "):gsub("%s+in%s+", " ")
    out = out:gsub("%s+i%s+", " "):gsub("%s+is%s+", " "):gsub("%s+was%s+", " ")
    out = out:gsub("%s+", " ")
    return trim(out)
end

local function toDigits(s)
    local conv = s
    for word, n in pairs(NUMWORDS) do
        conv = conv:gsub("%f[%a]" .. word .. "%f[%A]", ordinal(n))
    end
    for word, n in pairs(CARDINALS) do
        conv = conv:gsub("%f[%a]" .. word .. "%f[%A]", tostring(n))
    end
    return conv
end

-- leading question words + the category noun right after them
local QWORDS = {
    who = true, what = true, which = true, when = true, where = true,
    how = true, why = true, name = true, tell = true, say = true,
    type = true, guess = true, answer = true, spell = true, write = true,
}
local CATEGORY_WORDS = {
    mutation = true, machine = true, trait = true, brainrot = true,
    rarity = true, color = true, number = true, thing = true, one = true,
    word = true, day = true, year = true, month = true, update = true,
}
local STOPWORDS = {
    you = true, your = true, yours = true, me = true, we = true, us = true,
    it = true, its = true, be = true, been = true, this = true, that = true,
    ["do"] = true, does = true, did = true, ["then"] = true,
}

local function words(s)
    local list = {}
    for word in s:gmatch("%S+") do list[#list + 1] = word end
    return list
end

-- drops a leading "what" / "what mutation" style opener
local function dropLead(s)
    local list = words(s)
    if #list < 2 or not QWORDS[list[1]] then return nil end
    table.remove(list, 1)
    if #list > 1 and CATEGORY_WORDS[list[1]] then table.remove(list, 1) end
    return table.concat(list, " ")
end

local function dropStopwords(s)
    local out = {}
    for _, word in ipairs(words(s)) do
        if not STOPWORDS[word] then out[#out + 1] = word end
    end
    return table.concat(out, " ")
end

-- Only returns a value when a normalised form of the question matches a key
-- exactly. No match means no answer.
local function localAnswer(text)
    if not text or text == "" then return nil end

    local raw      = basicClean(text)
    local aliased  = applyAliases(raw)
    local core     = stripFillers(aliased)
    local noStop   = dropStopwords(core)

    local candidates = { raw, aliased, core, noStop }

    local lead = dropLead(core)
    if lead then candidates[#candidates + 1] = lead end
    local leadNoStop = dropLead(noStop)
    if leadNoStop then candidates[#candidates + 1] = leadNoStop end

    -- written numbers -> digits, and the digit-free variant
    local base = #candidates
    for index = 1, base do
        local converted = toDigits(candidates[index])
        if converted ~= candidates[index] then candidates[#candidates + 1] = converted end
    end
    candidates[#candidates + 1] = (core:gsub("%d+", ""):gsub("%s+", " "))

    -- "mutation 5" <-> "5th mutation" in both directions
    local digitForm = toDigits(noStop)
    local kind, num = digitForm:match("^(.-)%s+(%d+)$")
    if kind and num then
        candidates[#candidates + 1] = ordinal(tonumber(num)) .. " " .. trim(kind)
    end
    local num2, kind2 = digitForm:match("^(%d+)%s+(.-)$")
    if num2 and kind2 then
        candidates[#candidates + 1] = ordinal(tonumber(num2)) .. " " .. trim(kind2)
    end

    for _, key in ipairs(candidates) do
        key = trim(key)
        if key ~= "" and SAB_DB[key] then return SAB_DB[key] end
    end
    return nil
end
-- RIDDLE ENGINE, multi question splitting
-- phrases that legitimately contain "and" and must not be split
local PROTECTED = {
    ["black and white"] = "\1blackwhite\1",
    ["yin and yang"]    = "\1yinyang\1",
    ["salt and pepper"] = "\1saltpepper\1",
    ["rock and roll"]   = "\1rockroll\1",
    ["cat and dog"]     = "\1catdog\1",
}
local UNPROTECT = {}
for phrase, token in pairs(PROTECTED) do UNPROTECT[token] = phrase end

local function splitQuestions(text)
    local s = " " .. tostring(text or ""):lower() .. " "
    for phrase, token in pairs(PROTECTED) do s = s:gsub(phrase, token) end

    -- punctuation separators FIRST, before basicClean wipes them
    s = s:gsub("%s*[%?%;%,]%s*", " and ")
    s = s:gsub("%s*&%s*", " and ")
    s = s:gsub("%s*%+%s*", " and ")
    s = " " .. basicClean(s) .. " "

    -- every remaining separator becomes " and "
    s = s:gsub("%s+add%s+", " and ")
    s = s:gsub("%s+plus%s+", " and ")
    s = s:gsub("%s+then%s+", " and ")
    s = s:gsub("%s+followed%s+by%s+", " and ")
    s = s:gsub("%s+also%s+", " and ")
    s = s:gsub("%s+", " ")

    local parts = {}
    for part in (s .. " and "):gmatch("(.-)%s+and%s+") do
        part = trim(part)
        if part ~= "" then
            for token, phrase in pairs(UNPROTECT) do part = part:gsub(token, phrase) end
            parts[#parts + 1] = part
        end
    end
    if #parts == 0 then parts[1] = trim(basicClean(text)) end
    return parts
end
local function multiplierOf(text)
    local l = text:lower()
    if l:find("twice") then return 2 end
    if l:find("thrice") then return 3 end
    local n = tonumber(l:match("(%d+)%s*times"))
    if n and n >= 2 and n <= 10 then return n end
    for word, value in pairs(CARDINALS) do
        if value >= 2 and value <= 10 and l:find("%f[%a]" .. word .. "%s+times") then return value end
    end
    return nil
end

local function stripMultiplier(text)
    local s = text
    s = s:gsub("%s*%d+%s*times%s*", " ")
    s = s:gsub("%s*twice%s*", " ")
    s = s:gsub("%s*thrice%s*", " ")
    for word, value in pairs(CARDINALS) do
        if value >= 2 and value <= 10 then s = s:gsub("%s*" .. word .. "%s+times%s*", " ") end
    end
    s = trim(s)
    return s ~= "" and s or text
end

-- a bare number the player must append, e.g. "favorite color and 67"
local function trailingSuffixNumber(text)
    local words, prev, suffix = {}, nil, nil
    for word in basicClean(text):gmatch("%S+") do words[#words + 1] = word end
    local SKIP = { mutation = true, machine = true, og = true, number = true,
                   brainrot = true, trait = true, rarity = true, times = true }
    for index, word in ipairs(words) do
        if word:match("^%d+$") and tonumber(word) > 13 then
            prev = index > 1 and words[index - 1] or ""
            local nxt = words[index + 1] or ""
            if not SKIP[prev] and not SKIP[nxt] then suffix = word end
        end
    end
    return suffix
end

local function stripTrailingNumber(text)
    return trim(tostring(text):gsub("%s+%d+%s*$", ""))
end

-- "my name at the end" -> the answer for that part goes last
local function extractPlacement(part)
    local placement
    if part:find("at the end") then placement = "end" end
    if part:find("at the start") or part:find("at the beginning") then placement = "start" end
    local cleaned = part
        :gsub("%s*at the end%s*", " ")
        :gsub("%s*at the start%s*", " ")
        :gsub("%s*at the beginning%s*", " ")
    return trim(cleaned), placement
end

-- database only. returns answer or nil.
local function resolvePart(part)
    local times = multiplierOf(part)
    local q = stripMultiplier(part)
    -- only strip a trailing number when it is a "tack this on" number,
    -- never when it identifies the thing being asked ("mutation 5")
    if trailingSuffixNumber(part) then q = stripTrailingNumber(q) end
    q = trim(q)
    if q == "" then return nil end

    -- a pure number is its own answer
    local onlyNumber = q:match("^%d+$")
    if onlyNumber then
        return times and string.rep(onlyNumber, times) or onlyNumber
    end

    local answer = localAnswer(q)
    if not answer then return nil end

    local clean = upperClean(answer)
    if clean == "" or clean == "AND" or clean:find("ATTHEEND") or clean:find("ATTHESTART") then
        return nil
    end
    return times and string.rep(clean, times) or clean
end

-- returns answer, breakdown(list), errMessage
local function solveRiddle(text)
    local suffix = trailingSuffixNumber(text)
    local parts = splitQuestions(text)
    local breakdown = {}
    local head, middle, tail = {}, {}, {}
    local missing = 0

    for _, rawPart in ipairs(parts) do
        local part, placement = extractPlacement(rawPart)
        local ok, result = pcall(resolvePart, part)
        if ok and result and result ~= "" then
            local bucket = (placement == "start" and head) or (placement == "end" and tail) or middle
            bucket[#bucket + 1] = result
            breakdown[#breakdown + 1] = part:sub(1, 30) .. " = " .. result
        else
            -- show what the database could not answer so it can be added
            missing = missing + 1
            breakdown[#breakdown + 1] = part:sub(1, 30) .. " = ?"
        end
    end

    local answers = {}
    for _, list in ipairs({ head, middle, tail }) do
        for _, value in ipairs(list) do answers[#answers + 1] = value end
    end

    if #answers == 0 then
        return nil, breakdown, "not in database"
    end

    local out = table.concat(answers, "")
    if suffix and out:sub(-#suffix) ~= suffix then out = out .. suffix end
    return out, breakdown, (missing > 0) and (missing .. (missing == 1 and " part" or " parts") .. " not in database") or nil
end

local QUESTION_STARTERS = {
    "what", "whats", "who", "whos", "when", "where", "which", "how",
    "name", "tell", "type", "say", "guess", "answer", "riddle", "spell",
}

local function looksLikeRiddle(text)
    local l = basicClean(text)
    if l == "" then return false end
    if not l:find(" ") then return false end
    if l:find("?", 1, true) then return true end
    local firstWord = l:match("^(%S+)")
    for _, starter in ipairs(QUESTION_STARTERS) do
        if firstWord == starter then return true end
    end
    -- "my name and my favorite food" style with no question word
    if l:find("%f[%a]my%f[%A]") and (l:find("%f[%a]and%f[%A]") or l:find("favorite") or l:find("favourite")) then
        return true
    end
    if l:find("favorite") or l:find("favourite") then return true end
    return false
end


    -- ── Öffentliche API der Engine ───────────────────────────────────────
    local Engine = {}

    local dbCount = 0
    for _ in pairs(SAB_DB) do dbCount = dbCount + 1 end
    Engine.dbCount = dbCount
    Engine.trim = trim
    Engine.looksLikeRiddle = looksLikeRiddle
    Engine.basicClean = basicClean

    -- Entfernt RichText-Tags, Zeilenumbrüche und doppelte Leerzeichen.
    function Engine.clean(value)
        local text = tostring(value or "")
        text = text:gsub("<[^>]->", "")
        text = text:gsub("[%c]+", " ")
        text = text:gsub("%s+", " ")
        return trim(text)
    end

    -- Nur A-Z/0-9, 2..120 Zeichen. Alles andere gilt nie als echte Antwort.
    function Engine.isValidAnswer(answer)
        return type(answer) == "string"
            and #answer >= 2 and #answer <= 120
            and answer:match("^[A-Z0-9]+$") ~= nil
    end

    -- Rückgabe: { complete = bool, answer = string|nil, breakdown = {string}, note = string|nil }
    -- complete ist nur true, wenn JEDER Teil der Frage in der Datenbank steht.
    function Engine.solveLocal(text)
        local ok, answer, breakdown, err = pcall(solveRiddle, text)
        if not ok then
            return { complete = false, answer = nil, breakdown = {}, note = "lookup error" }
        end
        if type(breakdown) ~= "table" then breakdown = {} end
        local complete = answer ~= nil and err == nil and Engine.isValidAnswer(answer)
        return { complete = complete, answer = answer, breakdown = breakdown, note = err }
    end

    local function describeWorkerError(data)
        if type(data) ~= "table" then return nil end
        local reason = data.reason
        local errorName = data.error
        if type(reason) == "string" and reason ~= "" then return reason end
        if type(errorName) == "string" and errorName ~= "" then return errorName end
        return nil
    end

    -- Wertet die HTTP-Antwort des Workers aus. decode(body) -> table oder wirft einen Fehler.
    -- Rückgabe: { ok = true, answer = "ABC" } oder { ok = false, retry = bool, message = string }
    function Engine.parseWorkerResponse(status, body, decode)
        local data
        if type(body) == "string" and body ~= "" then
            local decoded, value = pcall(decode, body)
            if decoded and type(value) == "table" then data = value end
        end
        local detail = describeWorkerError(data)
        local suffix = detail and (" (" .. tostring(detail):sub(1, 40) .. ")") or ""

        if status == 200 then
            if not data then
                return { ok = false, retry = false, message = "Worker answer was not valid JSON." }
            end
            local answer = type(data.answer) == "string" and data.answer:upper() or nil
            if data.ok == true and Engine.isValidAnswer(answer) then
                return { ok = true, answer = answer }
            end
            return { ok = false, retry = false, message = "No validated answer returned" .. suffix .. "." }
        end
        if status == 401 or status == 403 then
            return { ok = false, retry = false, message = "Authorization failed (HTTP " .. status .. "). The token does not match the Cloudflare AUTH_TOKEN." }
        end
        if status == 429 then
            return { ok = false, retry = true, message = "Worker rate limit reached" .. suffix .. "." }
        end
        if status == 502 or status == 503 or status == 504 then
            return { ok = false, retry = true, message = "Worker or AI temporarily unavailable (HTTP " .. status .. ")" .. suffix .. "." }
        end
        if status == 422 then
            return { ok = false, retry = false, message = "The AI could not give a safe answer" .. suffix .. "." }
        end
        if status == 400 then
            return { ok = false, retry = false, message = "Worker rejected the question" .. suffix .. "." }
        end
        return { ok = false, retry = false, message = "Worker returned HTTP " .. tostring(status or "unknown") .. suffix .. "." }
    end

    return Engine
end)()

-- ── Dashboard: Status-Cards ──────────────────────────────────────────────
local StatusRow = new("Frame", {
    Name = "StatusRow",
    Size = UDim2.new(1, 0, 0, 70),
    BackgroundTransparency = 1,
    LayoutOrder = 1,
    ZIndex = 5,
}, DashboardContent)

new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 6),
}, StatusRow)

local function makeStatCard(order, title, value, accent)
    local card = new("Frame", {
        Size = UDim2.new(1 / 3, -4, 1, 0),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        LayoutOrder = order,
        ZIndex = 6,
    }, StatusRow)
    corner(card, 10)
    stroke(card, accent or Theme.PurpleLight, 1, 0.4)
    applyGlass(card, Theme.CardGlass, 0.35)

    local titleLabel = makeLabel(card, title, 9, Theme.Dim, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    titleLabel.Size = UDim2.new(1, 0, 0, 16)
    titleLabel.Position = UDim2.fromOffset(0, 10)
    titleLabel.ZIndex = 7

    local valueLabel = makeLabel(card, value, 18, accent or Theme.Text, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
    valueLabel.Size = UDim2.new(1, 0, 0, 26)
    valueLabel.Position = UDim2.fromOffset(0, 30)
    valueLabel.ZIndex = 7
    return card, valueLabel
end

local _, SniperStatVal = makeStatCard(1, "SNIPER", "OFF", Theme.Dim)
local _, SolvedStatVal = makeStatCard(2, "SOLVED", "0", Theme.Emerald)
local _, AskedStatVal = makeStatCard(3, "ASKED", "0", Theme.PurpleLight)

-- ── Dashboard: Last Code ─────────────────────────────────────────────────
local LastCodeCard = new("Frame", {
    Name = "LastCodeCard",
    Size = UDim2.new(1, 0, 0, 90),
    BackgroundColor3 = Theme.CardGlass,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    LayoutOrder = 2,
    ZIndex = 6,
}, DashboardContent)
corner(LastCodeCard, 10)
stroke(LastCodeCard, Theme.Emerald, 1.25, 0.2)
applyGlass(LastCodeCard, Theme.CardGlass, 0.35)

local LastCodeTitle = makeLabel(LastCodeCard, "LAST CODE", 9, Theme.Emerald, Enum.Font.GothamBlack)
LastCodeTitle.Size = UDim2.new(1, -80, 0, 14)
LastCodeTitle.Position = UDim2.fromOffset(12, 8)
LastCodeTitle.ZIndex = 7

local CopyBtn = new("TextButton", {
    Name = "CopyBtn",
    Size = UDim2.fromOffset(56, 20),
    Position = UDim2.new(1, -68, 0, 6),
    BackgroundColor3 = Theme.Emerald,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "COPY",
    TextSize = fontSize(9),
    TextColor3 = Color3.fromRGB(10, 10, 15),
    Font = Enum.Font.GothamBlack,
    ZIndex = 7,
}, LastCodeCard)
corner(CopyBtn, 6)

local LastOutputBox = new("TextBox", {
    Name = "LastOutput",
    Size = UDim2.new(1, -24, 0, 44),
    Position = UDim2.fromOffset(12, 34),
    BackgroundColor3 = Theme.InputBg,
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Text = "",
    PlaceholderText = "— no code yet —",
    PlaceholderColor3 = Theme.Dim,
    TextSize = fontSize(11),
    Font = Enum.Font.Code,
    TextColor3 = Theme.Emerald,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    TextEditable = false,
    TextWrapped = true,
    ZIndex = 7,
}, LastCodeCard)
corner(LastOutputBox, 6)
stroke(LastOutputBox, Theme.Emerald, 1, 0.35)
new("UIPadding", {
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 6),
}, LastOutputBox)

local function copyToClipboard(text)
    if type(setclipboard) ~= "function" then return false end
    local ok = pcall(setclipboard, tostring(text or ""))
    return ok
end

bindClick(CopyBtn, function()
    local text = LastOutputBox.Text
    if not text or text == "" then
        logLine("Nothing to copy.", Theme.Warn)
        return
    end

    if copyToClipboard(text) then
        logLine("Copied to clipboard.", Theme.Emerald)
    else
        logLine("Clipboard unavailable — copy manually.", Theme.Red)
    end
end)

-- ── Dashboard: Riddle-Eingabe ──────────────────────────────
local RiddleCard = new("Frame", {
    Name = "RiddleCard",
    Size = UDim2.new(1, 0, 0, 74),
    BackgroundColor3 = Theme.CardGlass,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    LayoutOrder = 3,
    ZIndex = 6,
}, DashboardContent)
corner(RiddleCard, 10)
stroke(RiddleCard, Theme.PurpleLight, 1, 0.4)
applyGlass(RiddleCard, Theme.CardGlass, 0.35)

local RiddleTitle = makeLabel(RiddleCard, "RIDDLE INPUT", 9, Theme.PurpleLight, Enum.Font.GothamBlack)
RiddleTitle.Size = UDim2.new(1, -24, 0, 14)
RiddleTitle.Position = UDim2.fromOffset(12, 8)
RiddleTitle.ZIndex = 7

local RiddleBox = new("TextBox", {
    Name = "RiddleInput",
    Size = UDim2.new(1, -70, 0, 30),
    Position = UDim2.fromOffset(12, 32),
    BackgroundColor3 = Theme.InputBg,
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Text = "",
    PlaceholderText = "Type your riddle here…",
    PlaceholderColor3 = Theme.Dim,
    TextSize = fontSize(10),
    Font = Enum.Font.GothamMedium,
    TextColor3 = Theme.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 7,
}, RiddleCard)
corner(RiddleBox, 6)
stroke(RiddleBox, Theme.PurpleLight, 1, 0.4)
new("UIPadding", {
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 6),
}, RiddleBox)

local SolveBtn = new("TextButton", {
    Name = "SolveBtn",
    Size = UDim2.fromOffset(50, 30),
    Position = UDim2.new(1, -62, 0, 32),
    BackgroundColor3 = Theme.Purple,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "SOLVE",
    TextSize = fontSize(10),
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBlack,
    ZIndex = 7,
}, RiddleCard)
corner(SolveBtn, 6)
stroke(SolveBtn, Theme.PurpleLight, 1, 0.2)

-- ── Combined listener status (Riddle Listener + Code Sniper) ───────────────
local sniperFlags = { riddle = false, code = false }
local function refreshSniperCard()
    local on = sniperFlags.riddle or sniperFlags.code
    SniperStatVal.Text = on and "ON" or "OFF"
    SniperStatVal.TextColor3 = on and Theme.Emerald or Theme.Dim
end

-- ── Riddle-Controller: lokale Datenbank zuerst, dann optional Cloudflare ──────────
-- Ersetzt den früheren Demo-Handler. Schreibt Antworten ausschließlich in LAST CODE.
local PHANTIX_SOLVER = {}
do
    local aiEnabled = false
    local listenerEnabled = false
    local listenerConnection = nil
    local listenerResolving = false
    local generation = 0
    local pending = {}
    local recentAnnouncements = {}
    local lastAiAt = -1000
    local askedCount = 0
    local solvedCount = 0
    local MAX_QUESTION_LENGTH = 500 -- gleiche Grenze wie der Worker (MAX_Q_LEN)

    local function updateCounters()
        AskedStatVal.Text = tostring(askedCount)
        SolvedStatVal.Text = tostring(solvedCount)
    end

    local function getToken()
        local token = env.PHANTIX_AUTH_TOKEN
        if type(token) ~= "string" or token == "" then
            token = AI_CONFIG.AuthToken
        end
        if type(token) ~= "string" then return nil end
        token = token:gsub("^%s+", ""):gsub("%s+$", "")
        if token == "" or token:upper():find("PASTE", 1, true) then return nil end
        return token
    end

    local function getRequestFunction()
        local candidate = (syn and syn.request) or (http and http.request) or http_request or request
        if type(candidate) == "function" then return candidate end
        return nil
    end

    local function showAnswer(answer, sourceTag, detail)
        LastOutputBox.Text = answer
        solvedCount = solvedCount + 1
        updateCounters()
        logLine("[" .. sourceTag .. "] " .. answer .. (detail and ("  (" .. detail .. ")") or "") .. " — review it yourself; nothing is submitted.", Theme.Emerald)
    end

    -- Führt den HTTP-Aufruf in einem eigenen Thread aus und wartet höchstens "seconds".
    local function requestWithTimeout(requestFunction, requestTable, seconds)
        local finished, callOk, callResult = false, false, nil
        task.spawn(function()
            callOk, callResult = pcall(requestFunction, requestTable)
            finished = true
        end)
        local startedAt = os.clock()
        while not finished and os.clock() - startedAt < seconds do
            task.wait(0.1)
        end
        if not finished then return false, "timeout", true end
        return callOk, callResult, false
    end

    local function decodeJson(body)
        return HttpService:JSONDecode(body)
    end

    -- Rückgabe wie Engine.parseWorkerResponse
    local function askWorker(question, token, requestFunction, myGeneration)
        local requestTable = {
            Url = AI_CONFIG.WorkerUrl,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["X-Auth-Token"] = token,
            },
            Body = HttpService:JSONEncode({ question = question }),
        }
        local result
        for attempt = 1, AI_CONFIG.MaxAttempts do
            local callOk, response, timedOut = requestWithTimeout(requestFunction, requestTable, AI_CONFIG.TimeoutSeconds)
            if timedOut then
                result = { ok = false, retry = true, message = "Cloudflare request timed out after " .. AI_CONFIG.TimeoutSeconds .. " s." }
            elseif not callOk then
                result = { ok = false, retry = true, message = "Request failed: " .. tostring(response):sub(1, 80) }
            elseif type(response) ~= "table" then
                result = { ok = false, retry = false, message = "Executor returned no usable HTTP response." }
            else
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                result = PHANTIX_ENGINE.parseWorkerResponse(status, response.Body or response.body, decodeJson)
            end
            if result.ok or not result.retry or attempt >= AI_CONFIG.MaxAttempts or generation ~= myGeneration then
                return result
            end
            logLine("Attempt " .. attempt .. " failed: " .. result.message .. " Retrying…", Theme.Warn)
            task.wait(1.5 * attempt)
            if generation ~= myGeneration or not aiEnabled then
                return { ok = false, retry = false, message = "cancelled" }
            end
        end
        return result
    end

    local function solveNow(text, sourceName, key, myGeneration)
        local localResult = PHANTIX_ENGINE.solveLocal(text)
        if localResult.complete then
            showAnswer(localResult.answer, "LOCAL", table.concat(localResult.breakdown, " | "))
            return
        end

        if localResult.answer then
            logLine("Local database knows only part of it (" .. table.concat(localResult.breakdown, " | ") .. "); not used as an answer.", Theme.Warn)
        else
            logLine("Not in local database.", Theme.Dim)
        end

        if not aiEnabled then
            logLine("AI fallback is OFF — enable it in Settings to ask Cloudflare.", Theme.Dim)
            return
        end
        local token = getToken()
        if not token then
            logLine("No AI token set. Use getgenv().PHANTIX_AUTH_TOKEN or AI_CONFIG.AuthToken (see file header).", Theme.Red)
            return
        end
        local requestFunction = getRequestFunction()
        if not requestFunction then
            logLine("This executor has no HTTP request function.", Theme.Red)
            return
        end
        local waitLeft = AI_CONFIG.CooldownSeconds - (os.clock() - lastAiAt)
        if waitLeft > 0 then
            logLine(string.format("AI cooldown: try again in %.1f s.", waitLeft), Theme.Warn)
            return
        end
        lastAiAt = os.clock()

        logLine("Asking Cloudflare AI (" .. tostring(sourceName) .. "): " .. text:sub(1, 60), Theme.PurpleLight)
        local result = askWorker(text, token, requestFunction, myGeneration)
        if generation ~= myGeneration or not aiEnabled then return end -- inzwischen ausgeschaltet/beendet
        if result.ok then
            showAnswer(result.answer, "AI")
        else
            LastOutputBox.Text = ""
            logLine("AI: " .. result.message, Theme.Red)
        end
    end

    function PHANTIX_SOLVER.solve(rawText, sourceName)
        local text = PHANTIX_ENGINE.clean(rawText)
        if text == "" then
            logLine("Type a riddle first.", Theme.Warn)
            return
        end
        if #text > MAX_QUESTION_LENGTH then
            logLine("Riddle is too long (maximum " .. MAX_QUESTION_LENGTH .. " characters).", Theme.Warn)
            return
        end
        local key = text:lower()
        if pending[key] then
            logLine("Duplicate ignored: this riddle is already being solved.", Theme.Dim)
            return
        end
        pending[key] = true
        askedCount = askedCount + 1
        updateCounters()
        LastOutputBox.Text = "" -- nie eine alte Antwort als Ergebnis dieser Frage stehen lassen
        local myGeneration = generation
        task.spawn(function()
            local ok, err = pcall(solveNow, text, sourceName or "manual", key, myGeneration)
            pending[key] = nil
            if not ok then
                logLine("Unexpected error: " .. tostring(err):sub(1, 100), Theme.Red)
            end
        end)
    end

    -- ── Global-Announcement-Listener ─────────────────────────────────────
    local function extractMessage(...)
        local best = ""
        for _, value in ipairs({ ... }) do
            if type(value) == "string" and #value > #best then
                best = value
            elseif type(value) == "table" then
                for _, field in ipairs({ "Text", "text", "Message", "message", "Title", "title", "Body", "body" }) do
                    local candidate = value[field]
                    if type(candidate) == "string" and #candidate > #best then best = candidate end
                end
            end
        end
        return PHANTIX_ENGINE.clean(best)
    end

    local function onAnnouncement(...)
        if not listenerEnabled then return end
        local text = extractMessage(...)
        -- einzelne Wörter sind Code-Fragmente, keine Rätsel: bewusst ignoriert
        if #text < 8 or #text > MAX_QUESTION_LENGTH or not text:find("%s") then return end
        if not PHANTIX_ENGINE.looksLikeRiddle(text) then return end
        local key = text:lower()
        if recentAnnouncements[key] then return end
        recentAnnouncements[key] = true
        task.delay(20, function() recentAnnouncements[key] = nil end)
        PHANTIX_SOLVER.solve(text, "announcement")
    end

    local function isRemote(value)
        return typeof(value) == "Instance" and (value:IsA("RemoteEvent") or value:IsA("UnreliableRemoteEvent"))
    end

    local function resolveNotifyRemote()
        local shared = env.PhiNotifyRemote
        if isRemote(shared) then return shared end

        local ReplicatedStorage = game:GetService("ReplicatedStorage")
        local getUpvalues = (debug and debug.getupvalues) or getupvalues
        local getConnections = getconnections or (debug and debug.getconnections)

        -- 1) NotificationController laden und die Remote aus seinen Upvalues lesen
        local controllers = ReplicatedStorage:FindFirstChild("Controllers")
        local notification = controllers and controllers:FindFirstChild("NotificationController", true)
        if notification and type(getUpvalues) == "function" then
            local okRequire, controller = pcall(require, notification)
            if okRequire and type(controller) == "table" and type(controller.Start) == "function" then
                local okValues, values = pcall(getUpvalues, controller.Start)
                if okValues and type(values) == "table" then
                    for _, value in pairs(values) do
                        if isRemote(value) then return value end
                    end
                end
            end
        end

        -- 2) Net-Remotes durchsuchen, deren Verbindung aus dem NotificationController stammt
        local packages = ReplicatedStorage:WaitForChild("Packages", 6)
        local net = packages and packages:WaitForChild("Net", 6)
        local getInfo = debug and (debug.getinfo or debug.info)
        if net and type(getInfo) == "function" and type(getConnections) == "function" then
            for _, remote in ipairs(net:GetDescendants()) do
                if remote:IsA("RemoteEvent") then
                    local okConnections, connections = pcall(getConnections, remote.OnClientEvent)
                    if okConnections and type(connections) == "table" then
                        for _, connection in ipairs(connections) do
                            local okFunction, callback = pcall(function() return connection.Function end)
                            if okFunction and type(callback) == "function" then
                                local okInfo, info = pcall(getInfo, callback)
                                if okInfo and type(info) == "table"
                                    and tostring(info.short_src or info.source or ""):find("NotificationController", 1, true) then
                                    return remote
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function stopListening()
        if listenerConnection then
            pcall(function() listenerConnection:Disconnect() end)
            listenerConnection = nil
        end
    end

    local function setSniperCard(on)
        sniperFlags.riddle = on == true
        refreshSniperCard()
    end

    function PHANTIX_SOLVER.setListener(enabled)
        enabled = enabled == true
        listenerEnabled = enabled
        setSniperCard(enabled)
        if not enabled then
            stopListening()
            logLine("Riddle Listener OFF.", Theme.Dim)
            return
        end
        logLine("Riddle Listener ON. Searching for the announcement receiver…", Theme.Emerald)
        if listenerConnection or listenerResolving then return end
        listenerResolving = true
        local myGeneration = generation
        task.spawn(function()
            local okResolve, remote = pcall(resolveNotifyRemote)
            listenerResolving = false
            if not listenerEnabled or generation ~= myGeneration then return end
            if not okResolve or not remote then
                logLine("Announcement receiver not found. The manual riddle input still works.", Theme.Warn)
                return
            end
            local okConnect, connection = pcall(function()
                return remote.OnClientEvent:Connect(function(...)
                    pcall(onAnnouncement, ...)
                end)
            end)
            if not okConnect or not connection then
                logLine("Could not connect to the announcement receiver.", Theme.Red)
                return
            end
            listenerConnection = connection
            logLine("Listener attached: " .. remote.Name .. ".", Theme.Emerald)
        end)
    end

    function PHANTIX_SOLVER.setAi(enabled)
        aiEnabled = enabled == true
        if aiEnabled then
            logLine("AI fallback ON. Riddles missing in the local database are sent to Cloudflare.", Theme.Emerald)
            if not getToken() then
                logLine("No AI token set yet. Use getgenv().PHANTIX_AUTH_TOKEN or AI_CONFIG.AuthToken (see file header).", Theme.Warn)
            end
        else
            generation = generation + 1 -- späte Antworten verwerfen
            logLine("AI fallback OFF. No further Cloudflare requests.", Theme.Dim)
        end
    end

    function PHANTIX_SOLVER.resolveRemote()
        return resolveNotifyRemote()
    end

    function PHANTIX_SOLVER.shutdown()
        aiEnabled = false
        listenerEnabled = false
        generation = generation + 1
        stopListening()
    end
end


-- ── Code Sniper (v0.5 feature, safe output-only implementation) ───────────
-- Reads single-word announcement fragments and displays them in LAST CODE.
-- It never types, submits, redeems, buys, or sends anything back to the game.
local PHANTIX_SNIPER = {}
do
    local active = false
    local autoCopy = false
    local connection = nil
    local generation = 0
    local recentlySeen = {}

    local function stopListener()
        if connection then
            pcall(function() connection:Disconnect() end)
            connection = nil
        end
    end

    local function extractMessage(...)
        local best = ""
        for _, value in ipairs({ ... }) do
            if type(value) == "string" and #value > #best then
                best = value
            elseif type(value) == "table" then
                for _, field in ipairs({ "Text", "text", "Message", "message", "Title", "title", "Body", "body" }) do
                    local candidate = value[field]
                    if type(candidate) == "string" and #candidate > #best then best = candidate end
                end
            end
        end
        best = best:gsub("<[^>]->", "")
        return PHANTIX_ENGINE.clean(best)
    end

    local function copyCode(code)
        if not autoCopy then return false end
        local copy = setclipboard or toclipboard
        if type(copy) ~= "function" then return false end
        local ok = pcall(copy, code)
        return ok
    end

    function PHANTIX_SNIPER.setActive(enabled)
        enabled = enabled == true
        if enabled == active then return end
        active = enabled
        generation = generation + 1
        local myGeneration = generation

        if not enabled then
            stopListener()
            sniperFlags.code = false
            refreshSniperCard()
            logLine("Code Sniper OFF.", Theme.Dim)
            return
        end

        logLine("Code Sniper ON. Searching for the announcement receiver…", Theme.Emerald)
        task.spawn(function()
            local okResolve, remote = pcall(PHANTIX_SOLVER.resolveRemote)
            if not active or generation ~= myGeneration then return end
            if not okResolve or not remote then
                logLine("Code Sniper: announcement receiver not found. Manual input still works.", Theme.Warn)
                return
            end

            local okConnect, newConnection = pcall(function()
                return remote.OnClientEvent:Connect(function(...)
                    if not active or generation ~= myGeneration then return end
                    local text = extractMessage(...)
                    if text == "" or text:find("%s") then return end
                    local code = text:gsub("[^%w_]", "")
                    if code == "" or recentlySeen[code] then return end
                    recentlySeen[code] = true
                    task.delay(1.25, function() recentlySeen[code] = nil end)
                    LastOutputBox.Text = code
                    local copied = copyCode(code)
                    logLine("[SNIPER] " .. code .. (copied and "  (copied)" or "") .. " — review it yourself; nothing is submitted.", Theme.Emerald)
                end)
            end)

            if not okConnect or not newConnection then
                logLine("Code Sniper: could not attach to the announcement receiver.", Theme.Red)
                return
            end
            if not active or generation ~= myGeneration then
                pcall(function() newConnection:Disconnect() end)
                return
            end
            connection = newConnection
            sniperFlags.code = true
            refreshSniperCard()
            logLine("Code Sniper attached: " .. remote.Name .. ".", Theme.Emerald)
        end)
    end

    function PHANTIX_SNIPER.setAutoCopy(enabled)
        autoCopy = enabled == true
        if autoCopy then
            local hasClipboard = type(setclipboard) == "function" or type(toclipboard) == "function"
            logLine(hasClipboard and "Auto Copy ON. Finished codes are copied to the clipboard."
                or "Auto Copy ON, but this executor has no clipboard function.", hasClipboard and Theme.Emerald or Theme.Warn)
        else
            logLine("Auto Copy OFF.", Theme.Dim)
        end
    end

    function PHANTIX_SNIPER.shutdown()
        active = false
        autoCopy = false
        generation = generation + 1
        stopListener()
        sniperFlags.code = false
        refreshSniperCard()
    end
end

bindClick(SolveBtn, function()
    PHANTIX_SOLVER.solve(RiddleBox.Text, "manual")
end)
RiddleBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then PHANTIX_SOLVER.solve(RiddleBox.Text, "manual") end
end)

-- ── Settings ─────────────────────────────────────────────────────────────
local minimised = false
local compactMode = false
local windowTween
local contentTween
local setGlowEnabled -- Vorwärtsdeklaration: Callback greift erst nach Setup darauf zu.

local function makeSettingToggle(order, title, initial, onChange)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        LayoutOrder = order,
        ZIndex = 6,
    }, SettingsContent)
    corner(row, 10)
    stroke(row, Theme.PurpleLight, 1, 0.4)

    local titleLabel = makeLabel(row, title, 11, Theme.Text, Enum.Font.GothamSemibold)
    titleLabel.Size = UDim2.new(1, -70, 1, 0)
    titleLabel.Position = UDim2.fromOffset(14, 0)
    titleLabel.ZIndex = 7

    local button = new("TextButton", {
        Size = UDim2.fromOffset(44, 24),
        Position = UDim2.new(1, -54, 0.5, -12),
        BackgroundColor3 = initial and Theme.Emerald or Theme.BgMid,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = initial and "ON" or "OFF",
        TextSize = fontSize(10),
        TextColor3 = initial and Color3.fromRGB(10, 10, 15) or Theme.Dim,
        Font = Enum.Font.GothamBlack,
        ZIndex = 7,
    }, row)
    corner(button, 12)

    local state = initial
    bindClick(button, function()
        state = not state
        tween(button, {
            BackgroundColor3 = state and Theme.Emerald or Theme.BgMid,
        }, 0.14)
        button.Text = state and "ON" or "OFF"
        button.TextColor3 = state and Color3.fromRGB(10, 10, 15) or Theme.Dim
        if onChange then onChange(state) end
    end)

    return button
end

local glowEnabled = true
local glowTween
local function setGlow(on)
    glowEnabled = on
    if not on then
        if glowTween then
            glowTween:Cancel()
            glowTween = nil
        end
        if WindowStroke and WindowStroke.Parent then
            WindowStroke.Thickness = 1.5
            WindowStroke.Transparency = 0.08
        end
    end
end
setGlowEnabled = setGlow

makeSettingToggle(1, "Breathing Glow", true, function(enabled)
    logLine("Breathing glow " .. (enabled and "on." or "off."), enabled and Theme.Emerald or Theme.Dim)
    setGlowEnabled(enabled)
end)

makeSettingToggle(2, "Nebula Clouds", true, function(enabled)
    logLine("Nebula clouds " .. (enabled and "on." or "off."), enabled and Theme.Emerald or Theme.Dim)
    tween(NebulaPurple, { BackgroundTransparency = enabled and 0.72 or 1 }, 0.3)
    tween(NebulaEmerald, { BackgroundTransparency = enabled and 0.78 or 1 }, 0.3)
    tween(NebulaCyan, { BackgroundTransparency = enabled and 0.82 or 1 }, 0.3)
    tween(NebulaMagenta, { BackgroundTransparency = enabled and 0.86 or 1 }, 0.3)
end)

makeSettingToggle(3, "Compact Mode", false, function(enabled)
    compactMode = enabled
    logLine("Compact Mode " .. (enabled and "on." or "off."), enabled and Theme.Emerald or Theme.Dim)
    if not minimised then
        if windowTween then windowTween:Cancel() end
        windowTween = TweenService:Create(
            Window,
            TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { Size = UDim2.fromOffset(WIN_W, compactMode and 460 or WIN_H) }
        )
        windowTween:Play()
    end
end)

makeSettingToggle(4, "Riddle Listener", false, function(enabled)
    PHANTIX_SOLVER.setListener(enabled)
end)

makeSettingToggle(5, "AI Fallback (Cloudflare)", false, function(enabled)
    PHANTIX_SOLVER.setAi(enabled)
end)

makeSettingToggle(6, "Code Sniper (single words)", false, function(enabled)
    PHANTIX_SNIPER.setActive(enabled)
end)

makeSettingToggle(7, "Auto Copy Code", false, function(enabled)
    PHANTIX_SNIPER.setAutoCopy(enabled)
end)

-- Informative Settings cards only. These rows do not run game actions.
local function makeSettingInfo(order, title, description)
    local card = new("Frame", {
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.22,
        BorderSizePixel = 0,
        LayoutOrder = order,
        ZIndex = 6,
    }, SettingsContent)
    corner(card, 9)
    stroke(card, Theme.Cyan, 1, 0.48)

    local titleLabel = makeLabel(card, title, 11, Theme.Cyan, Enum.Font.GothamBold)
    titleLabel.Position = UDim2.fromOffset(12, 5)
    titleLabel.Size = UDim2.new(1, -24, 0, 17)
    titleLabel.ZIndex = 7

    local descriptionLabel = makeLabel(card, description, 9, Theme.Dim, Enum.Font.Gotham)
    descriptionLabel.Position = UDim2.fromOffset(12, 23)
    descriptionLabel.Size = UDim2.new(1, -24, 0, 22)
    descriptionLabel.TextWrapped = true
    descriptionLabel.TextYAlignment = Enum.TextYAlignment.Top
    descriptionLabel.ZIndex = 7
    return card
end

makeSettingInfo(6, "SNIPE", "Information only — no automatic server or code hunting.")
makeSettingInfo(7, "AUTO SUBMIT", "Information only — PHANTIX does not auto-enter or submit answers.")
makeSettingInfo(8, "SUBMIT AFTER", "No automatic submit timer is active in this version.")
makeSettingInfo(9, "SPAM REDEEM", "No repeated redeem requests are sent by this version.")

-- ── Console ──────────────────────────────────────────────────────────────
local ConsoleBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 24),
    BackgroundTransparency = 1,
    LayoutOrder = 1,
    ZIndex = 6,
}, ConsoleContent)

local ConsoleTitle = makeLabel(ConsoleBar, "CONSOLE", 9, Theme.PurpleLight, Enum.Font.GothamBlack)
ConsoleTitle.Size = UDim2.fromOffset(80, 24)
ConsoleTitle.Position = UDim2.fromOffset(4, 0)
ConsoleTitle.ZIndex = 7

local ClearBtn = new("TextButton", {
    Size = UDim2.fromOffset(56, 22),
    Position = UDim2.new(1, -56, 0, 1),
    BackgroundColor3 = Theme.CardGlass,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "CLEAR",
    TextSize = fontSize(9),
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    ZIndex = 7,
}, ConsoleBar)
corner(ClearBtn, 6)
stroke(ClearBtn, Theme.PurpleLight, 1, 0.4)

Console = new("ScrollingFrame", {
    Name = "Console",
    Size = UDim2.new(1, 0, 1, -32),
    Position = UDim2.fromOffset(0, 32),
    BackgroundColor3 = Theme.InputBg,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Active = true,
    ClipsDescendants = true,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollingEnabled = true,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.PurpleLight,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    LayoutOrder = 2,
    ZIndex = 6,
}, ConsoleContent)
corner(Console, 8)
stroke(Console, Theme.PurpleLight, 1, 0.4)

ConsoleText = new("TextLabel", {
    Name = "Output",
    Size = UDim2.new(1, -16, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.fromOffset(8, 6),
    BackgroundTransparency = 1,
    RichText = true,
    Text = "",
    TextSize = fontSize(10),
    Font = Enum.Font.Code,
    TextColor3 = Theme.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    ZIndex = 7,
}, Console)

-- Beim Öffnen des Console-Tabs ans Ende scrollen (Tab war vorher unsichtbar).
bindClick(ConsoleTabBtn, scrollConsoleToBottom)

bindClick(ClearBtn, function()
    table.clear(logLines)
    ConsoleText.Text = ""
    logLine("Console cleared.", Theme.Dim)
end)

-- ── BottomBar ────────────────────────────────────────────────────────────
local BottomBar = new("Frame", {
    Name = "BottomBar",
    Size = UDim2.new(1, -24, 0, 40),
    Position = UDim2.new(0, 12, 1, -52),
    BackgroundColor3 = Theme.PanelGlass,
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
    ZIndex = 6,
}, ContentGroup)
corner(BottomBar, 10)
stroke(BottomBar, Theme.Magenta, 1.2, 0.22)
applyGlass(BottomBar, Theme.PanelGlass, 0.2)

local LogoTile = new("Frame", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.new(0, 8, 0.5, -13),
    BackgroundColor3 = Theme.BgMid,
    BorderSizePixel = 0,
    ZIndex = 7,
}, BottomBar)
corner(LogoTile, 8)
stroke(LogoTile, Theme.Cyan, 1.4, 0.18)

local LogoLetter = makeLabel(LogoTile, "P", 16, Theme.Text, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
LogoLetter.Size = UDim2.new(1, 0, 1, 0)
LogoLetter.ZIndex = 8
stylePLetter(LogoLetter)

local WordMark = makeLabel(BottomBar, "PHANTIX", 15, Theme.Cyan, Enum.Font.FredokaOne)
WordMark.Size = UDim2.fromOffset(100, 22)
WordMark.Position = UDim2.fromOffset(42, 4)
WordMark.ZIndex = 7

local VersionLabel = makeLabel(BottomBar, PHANTIX_VERSION, 9, Theme.Dim, Enum.Font.GothamSemibold, Enum.TextXAlignment.Right)
VersionLabel.Size = UDim2.fromOffset(60, 22)
VersionLabel.Position = UDim2.new(1, -68, 0, 4)
VersionLabel.ZIndex = 7

-- ── Mobile-Schwebeschaltfläche ───────────────────────────────────────────
local MobileToggle = new("TextButton", {
    Name = "MobileToggle",
    Size = UDim2.fromOffset(60, 60),
    Position = UDim2.new(1, -22, 1, -112),
    AnchorPoint = Vector2.new(1, 1),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255), -- Farbe kommt vom Verlauf
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "",
    Visible = UserInputService.TouchEnabled,
    ZIndex = 50,
}, Master)
corner(MobileToggle, 30)
local mobileRing = stroke(MobileToggle, Theme.Emerald, 2.5, 0.08)
local mobileRingGradient = Instance.new("UIGradient")
mobileRingGradient.Rotation = 45
mobileRingGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Emerald),
    ColorSequenceKeypoint.new(0.5, Theme.Cyan),
    ColorSequenceKeypoint.new(1, Theme.Magenta),
})
mobileRingGradient.Parent = mobileRing
-- Nur ein UIGradient pro Füllung: dunkler Galaxy-Verlauf, damit das P leuchtet.
local pGradient = Instance.new("UIGradient")
pGradient.Rotation = 45
pGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(88, 38, 170)),
    ColorSequenceKeypoint.new(0.5, Theme.BgMid),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 92, 84)),
})
pGradient.Parent = MobileToggle
buildPEmblem(MobileToggle, 50)

-- ── P-Schaltfläche bewegen: Touch und Maus ────────────────────────────────
local mobileButtonWasDragged = false
do
    local moving = false
    local moveInput
    local startPoint
    local startAbsolute

    track(MobileToggle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch
            and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        moving = true
        moveInput = input
        mobileButtonWasDragged = false
        startPoint = Vector2.new(input.Position.X, input.Position.Y)
        startAbsolute = MobileToggle.AbsolutePosition
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if not moving or not moveInput then return end
        local isTouch = moveInput.UserInputType == Enum.UserInputType.Touch and input == moveInput
        local isMouse = moveInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if not isTouch and not isMouse then return end

        local delta = Vector2.new(input.Position.X, input.Position.Y) - startPoint
        if delta.Magnitude > 5 then mobileButtonWasDragged = true end
        local scale = GlobalScale.Scale
        if scale <= 0 then scale = 1 end
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
        local size = MobileToggle.AbsoluteSize
        local absoluteX = math.clamp(
            startAbsolute.X + delta.X,
            8,
            math.max(8, viewport.X - size.X - 8)
        )
        local absoluteY = math.clamp(
            startAbsolute.Y + delta.Y,
            8,
            math.max(8, viewport.Y - size.Y - 8)
        )
        MobileToggle.Position = UDim2.new(
            0, absoluteX / scale + size.X / scale,
            0, absoluteY / scale + size.Y / scale
        )
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if moveInput and input == moveInput then
            moving = false
            moveInput = nil
        end
    end))
end

-- ── Fenster ziehen: Maus und Touch ───────────────────────────────────────
do
    local dragging = false
    local dragInput
    local dragStart
    local dragStartAbsolute
    local startPosition
    local moved = false
    local threshold = UserInputService.TouchEnabled and 8 or 2

    local function overControl(position)
        for _, control in ipairs({ MinBtn, CloseBtn }) do
            local p = control.AbsolutePosition
            local s = control.AbsoluteSize
            if position.X >= p.X - 6 and position.X <= p.X + s.X + 6
                and position.Y >= p.Y - 6 and position.Y <= p.Y + s.Y + 6 then
                return true
            end
        end
        return false
    end

    track(Header.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        if dragging or overControl(input.Position) then return end

        dragging = true
        dragInput = input
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        dragStartAbsolute = Window.AbsolutePosition
        startPosition = Window.Position
        moved = false

        local endConnection
        endConnection = track(input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End
                or input.UserInputState == Enum.UserInputState.Cancel then
                if dragInput == input then
                    dragging = false
                    dragInput = nil
                end
                if endConnection then
                    untrack(endConnection)
                    endConnection = nil
                end
            end
        end))
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not dragInput then return end

        local isTouchMove = dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput
        local isMouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if not isTouchMove and not isMouseMove then return end

        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        if not moved then
            if delta.Magnitude < threshold then return end
            moved = true
        end

        local scale = GlobalScale.Scale
        if scale <= 0 then scale = 1 end

        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
        local absoluteSize = Window.AbsoluteSize
        local clampedX = math.clamp(
            dragStartAbsolute.X + delta.X,
            8,
            math.max(8, viewport.X - absoluteSize.X - 8)
        )
        local clampedY = math.clamp(
            dragStartAbsolute.Y + delta.Y,
            8,
            math.max(8, viewport.Y - absoluteSize.Y - 8)
        )

        Window.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + (clampedX - dragStartAbsolute.X) / scale,
            startPosition.Y.Scale,
            startPosition.Y.Offset + (clampedY - dragStartAbsolute.Y) / scale
        )
    end))
end

-- ── Minimize / Restore ───────────────────────────────────────────────────
local function setMinimised(state)
    minimised = state

    if windowTween then windowTween:Cancel() end
    if contentTween then contentTween:Cancel() end

    if not minimised then
        ContentGroup.GroupTransparency = 1
        CompactPower.Visible = false
        Subtitle.Visible = true
        Brand.Position = UDim2.fromOffset(26, 10)
        Brand.Size = UDim2.new(1, -142, 0, 22)
    else
        CompactPower.Visible = true
        Subtitle.Visible = false
        Brand.Size = UDim2.new(0, 94, 0, 32)
        Brand.Position = UDim2.fromOffset(26, 12)
    end
    applyTitleLayout(minimised)

    local targetWidth = minimised and 270 or WIN_W
    windowTween = TweenService:Create(
        Window,
        TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { Size = UDim2.fromOffset(targetWidth, minimised and MIN_H or (compactMode and 460 or WIN_H)) }
    )

    contentTween = TweenService:Create(
        ContentGroup,
        TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { GroupTransparency = minimised and 1 or 0 }
    )

    windowTween:Play()
    contentTween:Play()
    MinBtn.Text = minimised and "+" or "–"
end

bindClick(MinBtn, function()
    setMinimised(not minimised)
end)

bindClick(MobileToggle, function()
    if mobileButtonWasDragged then
        mobileButtonWasDragged = false
        return
    end
    -- Ein Tap stellt ein minimiertes Fenster direkt wieder her.
    -- Nur ein vollständig geöffnetes Fenster wird ausgeblendet.
    if not Window.Visible then
        Window.Visible = true
        if minimised then setMinimised(false) end
        return
    end

    if minimised then
        setMinimised(false)
    else
        Window.Visible = false
    end
end)

-- ── Breathing Glow ───────────────────────────────────────────────────────
task.spawn(function()
    while GUI.Parent and Window.Parent do
        if glowEnabled then
            local first = TweenService:Create(
                WindowStroke,
                TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                { Thickness = 2.2, Transparency = 0.02 }
            )
            glowTween = first
            first:Play()
            first.Completed:Wait()
            if not GUI.Parent then break end
            if not glowEnabled then
                task.wait(0.1)
            else
                local second = TweenService:Create(
                    WindowStroke,
                    TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { Thickness = 1.5, Transparency = 0.08 }
                )
                glowTween = second
                second:Play()
                second.Completed:Wait()
            end
        else
            task.wait(0.25)
        end
    end
end)

-- ── Cleanup / Close ──────────────────────────────────────────────────────
local stopped = false

local function stopEverything()
    if stopped then return end
    stopped = true

    pcall(PHANTIX_SOLVER.shutdown)
    pcall(PHANTIX_SNIPER.shutdown)

    if viewportConnection then
        pcall(function() viewportConnection:Disconnect() end)
        viewportConnection = nil
    end
    if glowTween then
        pcall(function() glowTween:Cancel() end)
        glowTween = nil
    end

    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)

    if GUI and GUI.Parent then
        GUI:Destroy()
    end

    if env.PHANTIX_Stop == stopEverything then
        env.PHANTIX_Stop = nil
    end
end

env.PHANTIX_Stop = stopEverything
bindClick(CloseBtn, stopEverything)

-- ── Öffnungsanimation ────────────────────────────────────────────────────
do
    local targetPosition = Window.Position
    local openScale = new("UIScale", {
        Name = "OpenScale",
        Scale = 0.92,
    }, Window)

    Window.Position = UDim2.new(
        targetPosition.X.Scale,
        targetPosition.X.Offset,
        targetPosition.Y.Scale,
        targetPosition.Y.Offset + 18
    )

    tween(openScale, { Scale = 1 }, 0.22)
    tween(Window, { Position = targetPosition }, 0.22)
end

-- ── Hintergrundbild laden: Ergebnis steht in der Console ─────────────────
local function runWithTimeout(seconds, work)
    local finished = false
    task.spawn(function()
        pcall(work)
        finished = true
    end)
    local startedAt = os.clock()
    while not finished and os.clock() - startedAt < seconds do
        task.wait(0.1)
    end
    return finished
end

local function loadBackgroundImage()
    if not GalaxyImage then return end

    local assetNumber = tostring(GALAXY_ASSET_ID):match("%d+")
    if not assetNumber then
        logLine("Background: no valid asset ID set.", Theme.Warn)
        return
    end
    logLine("Background: loading " .. GALAXY_ASSET_ID, Theme.Dim)

    local candidates = {}

    -- Ist die ID ein Decal, liefert das Decal die echte Bild-URL (falls GetObjects verfügbar ist).
    local objects
    runWithTimeout(8, function()
        objects = game:GetObjects("rbxassetid://" .. assetNumber)
    end)
    if type(objects) == "table" then
        for _, object in ipairs(objects) do
            local okTexture, texture = pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then
                    return object.Texture
                end
                return nil
            end)
            if okTexture and type(texture) == "string" and texture ~= "" then
                table.insert(candidates, { texture, "decal image" })
            end
            pcall(function() object:Destroy() end)
        end
    end
    table.insert(candidates, { GALAXY_ASSET_ID, "rbxassetid" })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url" })

    for _, candidate in ipairs(candidates) do
        if not GalaxyImage.Parent then return end
        local image, label = candidate[1], candidate[2]

        GalaxyImage.Image = image
        local fetchOk
        local finished = runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ GalaxyImage }, function(_, status)
                fetchOk = (status == Enum.AssetFetchStatus.Success)
            end)
        end)

        if fetchOk == true or GalaxyImage.IsLoaded then
            logLine("Background loaded (" .. label .. ").", Theme.Emerald)
            return
        end

        local reason = "timeout"
        if finished then
            reason = (fetchOk == false) and "fetch failed" or "no result"
        end
        logLine("Background attempt '" .. label .. "' failed: " .. reason .. ".", Theme.Warn)
    end

    GalaxyImage.Image = ""
    logLine("Background not loadable — procedural nebula stays.", Theme.Red)
    logLine("Check asset type, moderation status and access in Creator Hub.", Theme.Dim)
end

-- ── Titel-Logo laden: Text-Titel bleibt sichtbar, bis das Bild wirklich geladen ist ──
-- Ein Durchlauf, keine Wiederholungen: Decal-Prüfung, dann direkter Ladeweg, dann Asset-URL.
local function loadTitleImage()
    local assetNumber = tostring(TITLE_ASSET_ID):match("%d+")
    if not assetNumber or #assetNumber < 5 then
        logLine("Title: invalid asset ID — text title stays.", Theme.Red)
        return
    end
    logLine("Title: loading " .. TITLE_ASSET_ID, Theme.Dim)

    local candidates = {}
    local wrongType

    -- Ist die ID ein Decal, liefert das Decal die echte Bild-URL (falls GetObjects verfügbar ist).
    local objects
    runWithTimeout(8, function()
        objects = game:GetObjects("rbxassetid://" .. assetNumber)
    end)
    if type(objects) == "table" and #objects > 0 then
        for _, object in ipairs(objects) do
            local okInfo, className, texture = pcall(function()
                local imageLike = object:IsA("Decal") or object:IsA("Texture")
                return object.ClassName, imageLike and object.Texture or nil
            end)
            if okInfo and type(texture) == "string" and texture ~= "" then
                logLine("Title: ID is a Decal — using its image.", Theme.Dim)
                table.insert(candidates, { texture, "decal image", false })
            elseif okInfo then
                wrongType = tostring(className)
            end
            pcall(function() object:Destroy() end)
        end
        if wrongType and #candidates == 0 then
            logLine("Title: asset is a " .. wrongType .. ", not an Image or Decal.", Theme.Warn)
        end
    else
        logLine("Title: Decal check gave no result — trying direct load.", Theme.Dim)
    end
    -- Bei den direkten Wegen muss das Bild nachweislich geladen sein (IsLoaded):
    -- ein erfolgreicher Abruf allein beweist nicht, dass es auch angezeigt wird.
    table.insert(candidates, { TITLE_ASSET_ID, "rbxassetid", true })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url", true })

    local sawFailure, sawTimeout, sawFetchedNotShown = false, false, false
    for _, candidate in ipairs(candidates) do
        if not BrandLogo.Parent then return end
        local image, label, strict = candidate[1], candidate[2], candidate[3]

        BrandLogo.Image = image
        BrandGlow.Image = image
        local fetchOk
        local statusName = "none"
        local finished = runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ BrandLogo }, function(_, status)
                fetchOk = (status == Enum.AssetFetchStatus.Success)
                statusName = status and status.Name or "unknown"
            end)
        end)

        -- IsLoaded kann dem Abruf kurz hinterherhinken (nur warten, wenn der Abruf nicht gescheitert ist).
        if fetchOk ~= false then
            local startedAt = os.clock()
            while not BrandLogo.IsLoaded and os.clock() - startedAt < 3 do
                task.wait(0.1)
            end
        end

        if BrandLogo.IsLoaded or (fetchOk == true and not strict) then
            if not BrandLogo.Parent then return end
            titleActive = true
            BrandLogo.ImageTransparency = 0
            BrandGlow.ImageTransparency = TITLE_GLOW_TRANSPARENCY
            Brand.Visible = false
            Subtitle.Position = UDim2.fromOffset(26, 41)
            applyTitleLayout(minimised)
            local size = BrandLogo.AbsoluteSize
            logLine(string.format("Title logo loaded (%s), %.0fx%.0f px on screen.", label, size.X, size.Y), Theme.Emerald)
            if size.X < 8 or size.Y < 8 then
                logLine("Title logo is unexpectedly small — check the layout.", Theme.Warn)
            end
            return
        end

        local reason
        if not finished then
            sawTimeout = true
            reason = "timeout"
        elseif fetchOk == false then
            sawFailure = true
            reason = "Roblox status " .. statusName
        elseif fetchOk == true then
            sawFetchedNotShown = true
            reason = "fetched but not displayed"
        else
            reason = "no result"
        end
        logLine("Title attempt '" .. label .. "' failed: " .. reason .. ".", Theme.Warn)
    end

    BrandLogo.Image = ""
    BrandGlow.Image = ""
    logLine("Title logo not loadable — text title stays.", Theme.Red)
    if wrongType and not sawFetchedNotShown then
        logLine("Cause: the asset is a " .. wrongType .. ", not an Image.", Theme.Dim)
    elseif sawFetchedNotShown then
        logLine("Cause not confirmed: fetched, but not shown (Decal/Model, private or moderated?).", Theme.Dim)
    elseif sawFailure then
        logLine("Cause: Roblox could not load it (wrong ID type, private or moderated?).", Theme.Dim)
    elseif sawTimeout then
        logLine("Cause unknown: timeout (network or asset not reachable).", Theme.Dim)
    else
        logLine("Cause unknown: Roblox gave no status.", Theme.Dim)
    end
end

-- ── Initiale Logs ────────────────────────────────────────────────────────
logLine("PHANTIX " .. PHANTIX_VERSION .. " loaded — Nebula Luxe.", Theme.PurpleLight)
logLine("Header stays visible while minimized.", Theme.Emerald)
logLine("Mobile P-toggle is available on touch devices.", Theme.Dim)
logLine("Local database v2: " .. PHANTIX_ENGINE.dbCount .. " entries. Local answers are used first.", Theme.Emerald)
logLine("Code Sniper is OFF. Enable it in Settings to collect single-word announcements as codes.", Theme.Dim)
logLine("Cloudflare AI fallback is OFF. Enable it in Settings; a token is needed (see file header).", Theme.Dim)
task.spawn(loadBackgroundImage)
task.spawn(loadTitleImage)

print("[PHANTIX] " .. PHANTIX_VERSION .. " Nebula Luxe Colorwave loaded.")
