--[[
    PHANTIX — Nebula Luxe
    Version: 0.4.10 SOURCE-MATCHED CODEBOX + RIDDLE AUTO-SUBMIT (Nebula Luxe + Database + Sniper Integration)

    Oberfläche (unverändert) plus Riddle-Engine:
      1) Lokale Datenbank SAB_DB wird zuerst durchsucht.
      2) Nur ohne vollständigen lokalen Treffer und nur bei eingeschaltetem
         "AI Fallback" wird der Cloudflare-Worker gefragt.
      3) Optional: "Riddle Listener" liest Global-Announcements mit.
    Global Messages werden von zwei getrennten Modulen verarbeitet:
      - Riddle Listener: erkennt Fragen und zeigt lokale/optionale AI-Antworten.
      - X Code Sniper: sammelt Code-Fragmente; Auto Submit und begrenzte
        Spam-Redeem-Wiederholungen sind separat konfigurierbar.

    Token (nie im Code veröffentlichen): vor dem Start in der Executor-Umgebung setzen
        getgenv().PHANTIX_AUTH_TOKEN = "ff665412b2153218d7682c8c6e6ab1aa57814a8b17615996"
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

-- ── PHANTIX Intro (zusätzlicher Block, der Rest des Skripts ist unverändert) ──
-- Ablauf: 1) Video aus INTRO_VIDEO_ASSET_ID oder INTRO_VIDEO_URL (kostenlos über GitHub, braucht
--            writefile + getcustomasset). 2) Geht das nicht (Datei fehlt, Executor kann es nicht
--            abspielen), läuft automatisch ein eingebautes Animations-Intro ohne Video.
-- Klick, Tippen oder Taste überspringt das Intro.
do
    local INTRO_VIDEO_ASSET_ID = ""   -- optional: "rbxassetid://..." (nur nötig, wenn du das Video bei Roblox hochlädst)
    local INTRO_VIDEO_URL = "https://raw.githubusercontent.com/tahasial90-max/Dex2/refs/heads/main/Phantix_Intro_v4.webm"
    local INTRO_FILE_NAME = "PHANTIX_Intro_v4.webm"
    local INTRO_MAX_LOAD_SECONDS = 8
    local INTRO_VOLUME = 0.6
    local INTRO_SKIPPABLE = true

    task.spawn(function()
        pcall(function()
            local old = playerGui:FindFirstChild("PHANTIX_Intro")
            if old then old:Destroy() end

            local gui = Instance.new("ScreenGui")
            gui.Name = "PHANTIX_Intro"
            gui.ResetOnSpawn = false
            gui.IgnoreGuiInset = true
            gui.DisplayOrder = 1000000
            gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

            local finished = false
            local connections = {}
            local function finish()
                if finished then return end
                finished = true
                for _, connection in ipairs(connections) do
                    pcall(function() connection:Disconnect() end)
                end
                if gui and gui.Parent then gui:Destroy() end
            end
            local function enableSkip()
                if not INTRO_SKIPPABLE then return end
                local shownAt = os.clock()
                table.insert(connections, UserInputService.InputBegan:Connect(function(input)
                    if os.clock() - shownAt < 0.5 then return end
                    local kind = input.UserInputType
                    if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.Keyboard then
                        finish()
                    end
                end))
            end

            -- ── Quelle bestimmen (Asset-ID oder heruntergeladene Datei) ──
            local function resolveSource()
                if INTRO_VIDEO_ASSET_ID ~= "" then return INTRO_VIDEO_ASSET_ID end
                if INTRO_VIDEO_URL == "" then return nil end
                if typeof(writefile) ~= "function" or typeof(isfile) ~= "function" or typeof(getcustomasset) ~= "function" then
                    return nil
                end
                if not isfile(INTRO_FILE_NAME) then
                    local httpRequest = (typeof(request) == "function" and request)
                        or (typeof(http_request) == "function" and http_request)
                        or (typeof(syn) == "table" and typeof(syn.request) == "function" and syn.request)
                    local body
                    if httpRequest then
                        local okReq, response = pcall(httpRequest, { Url = INTRO_VIDEO_URL, Method = "GET" })
                        if okReq and type(response) == "table" and response.StatusCode == 200 then
                            body = response.Body
                        end
                    else
                        local okGet, data = pcall(function() return game:HttpGet(INTRO_VIDEO_URL) end)
                        if okGet then body = data end
                    end
                    if type(body) ~= "string" or #body < 4096 then return nil end
                    writefile(INTRO_FILE_NAME, body)
                end
                local okAsset, assetPath = pcall(getcustomasset, INTRO_FILE_NAME)
                if okAsset and type(assetPath) == "string" and assetPath ~= "" then return assetPath end
                return nil
            end

            -- ── Variante 1: Video ──
            local function playVideo(source)
                local cover = Instance.new("Frame")
                cover.Name = "Cover"
                cover.Size = UDim2.new(1, 0, 1, 0)
                cover.BorderSizePixel = 0
                cover.BackgroundColor3 = Color3.fromRGB(7, 6, 25)
                cover.BackgroundTransparency = 1
                cover.Parent = gui

                local video = Instance.new("VideoFrame")
                video.Name = "IntroVideo"
                video.AnchorPoint = Vector2.new(0.5, 0.5)
                video.Position = UDim2.new(0.5, 0, 0.5, 0)
                video.Size = UDim2.new(1, 0, 1, 0)
                video.BackgroundTransparency = 1
                video.BorderSizePixel = 0
                video.Looped = false
                video.Volume = INTRO_VOLUME
                video.Playing = false
                local ratio = Instance.new("UIAspectRatioConstraint")
                ratio.AspectRatio = 16 / 9
                ratio.AspectType = Enum.AspectType.FitWithinMaxSize
                ratio.DominantAxis = Enum.DominantAxis.Width
                ratio.Parent = video
                video.Video = source
                video.Parent = cover

                local startedAt = os.clock()
                while not video.IsLoaded and os.clock() - startedAt < INTRO_MAX_LOAD_SECONDS do
                    if finished or not gui.Parent then return true end
                    task.wait(0.1)
                end
                if not video.IsLoaded then
                    cover:Destroy()
                    return false
                end
                cover.BackgroundTransparency = 0
                cover.Active = true
                video.Playing = true
                table.insert(connections, video.Ended:Connect(finish))
                local length = video.TimeLength
                local deadline = os.clock() + ((length and length > 0) and length or 12) + 2
                while not finished and gui.Parent and os.clock() < deadline do
                    task.wait(0.1)
                end
                pcall(function() video.Playing = false end)
                return true
            end

            -- ── Variante 2: eingebaute Animation (kein Video nötig) ──
            local function playNative()
                local letters = { "P", "H", "A", "N", "T", "I", "X" }
                local cover = Instance.new("Frame")
                cover.Name = "Cover"
                cover.Size = UDim2.new(1, 0, 1, 0)
                cover.BorderSizePixel = 0
                cover.BackgroundColor3 = Color3.fromRGB(7, 6, 25)
                cover.BackgroundTransparency = 1
                cover.Active = true
                cover.Parent = gui
                TweenService:Create(cover, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()

                local bgGradient = Instance.new("UIGradient")
                bgGradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 9, 53)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 22, 39)),
                })
                bgGradient.Rotation = 60
                bgGradient.Parent = cover

                local holder = Instance.new("Frame")
                holder.AnchorPoint = Vector2.new(0.5, 0.5)
                holder.Position = UDim2.new(0.5, 0, 0.5, 0)
                holder.Size = UDim2.new(0.8, 0, 0.3, 0)
                holder.BackgroundTransparency = 1
                holder.Parent = cover
                local limit = Instance.new("UISizeConstraint")
                limit.MaxSize = Vector2.new(980, 220)
                limit.Parent = holder

                local labels, gradients, strokes = {}, {}, {}
                for k, letter in ipairs(letters) do
                    local label = Instance.new("TextLabel")
                    label.Name = "Letter" .. k
                    label.BackgroundTransparency = 1
                    label.Size = UDim2.new(1 / 7, 0, 1, 0)
                    label.AnchorPoint = Vector2.new(0, 0.5)
                    label.Position = UDim2.new((k - 1) / 7, 0, (k % 2 == 0) and -2.5 or 3.5, 0)
                    label.Rotation = (k % 2 == 0) and -40 or 40
                    label.Text = letter
                    label.Font = Enum.Font.GothamBlack
                    label.TextScaled = true
                    label.TextColor3 = Color3.new(1, 1, 1)
                    label.TextTransparency = 1
                    label.Parent = holder
                    local gradient = Instance.new("UIGradient")
                    gradient.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 85, 247)),
                        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(244, 230, 255)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(42, 211, 255)),
                    })
                    gradient.Rotation = 90
                    gradient.Parent = label
                    local outline = Instance.new("UIStroke")
                    outline.Color = Color3.fromRGB(110, 60, 220)
                    outline.Thickness = 3
                    outline.Transparency = 1
                    outline.Parent = label
                    labels[k], gradients[k], strokes[k] = label, gradient, outline
                end

                local flash = Instance.new("Frame")
                flash.Size = UDim2.new(1, 0, 1, 0)
                flash.BorderSizePixel = 0
                flash.BackgroundColor3 = Color3.new(1, 1, 1)
                flash.BackgroundTransparency = 1
                flash.ZIndex = 5
                flash.Parent = cover

                local flyIn = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                for k = 1, 7 do
                    task.delay(0.3 + 0.08 * k, function()
                        if finished or not labels[k].Parent then return end
                        TweenService:Create(labels[k], flyIn, {
                            Position = UDim2.new((k - 1) / 7, 0, 0.5, 0), Rotation = 0, TextTransparency = 0,
                        }):Play()
                        TweenService:Create(strokes[k], TweenInfo.new(0.3), { Transparency = 0 }):Play()
                    end)
                end
                -- Aufprall-Flash, wenn alle Buchstaben gelandet sind
                task.delay(0.3 + 0.08 * 7 + 0.55, function()
                    if finished or not flash.Parent then return end
                    flash.BackgroundTransparency = 0.55
                    TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
                    for k = 1, 7 do
                        local pop = TweenService:Create(labels[k], TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1 / 7, 0, 1.25, 0) })
                        pop:Play()
                        task.delay(0.14, function()
                            if labels[k].Parent then
                                TweenService:Create(labels[k], TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(1 / 7, 0, 1, 0) }):Play()
                            end
                        end)
                    end
                end)

                -- Idle: Wellenbewegung + wandernder Farbverlauf
                local startedAt = os.clock()
                local total = 3.9
                while not finished and gui.Parent and os.clock() - startedAt < total do
                    local elapsed = os.clock() - startedAt
                    for k = 1, 7 do
                        if elapsed > 1.6 then
                            labels[k].AnchorPoint = Vector2.new(0, 0.5 + 0.06 * math.sin(elapsed * 5 - k * 0.7))
                        end
                        gradients[k].Offset = Vector2.new(0, math.sin(elapsed * 2.2 + k * 0.5) * 0.35)
                    end
                    task.wait()
                end
                if finished then return end
                -- Ausblenden
                TweenService:Create(cover, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
                for k = 1, 7 do
                    TweenService:Create(labels[k], TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
                    TweenService:Create(strokes[k], TweenInfo.new(0.4), { Transparency = 1 }):Play()
                end
                task.wait(0.45)
            end

            gui.Parent = playerGui
            enableSkip()
            local source = resolveSource()
            local played = false
            if source then
                played = playVideo(source)
                if not played then
                    warn("[PHANTIX] Intro: Video nicht abspielbar - eingebaute Animation wird benutzt.")
                end
            end
            if not played and not finished then
                playNative()
            end
            finish()
        end)
    end)
end

-- ── Konfiguration ────────────────────────────────────────────────────────
local UI_NAME = "PHANTIX_Nebula_Luxe"
local FONT_SCALE = 1.15
local WIN_W, WIN_H = 360, 520
local MIN_H = 56
local GALAXY_ASSET_ID = "rbxassetid://90923178598005"
local PHANTIX_VERSION = "0.4.10-source-matched-codebox"

-- Cloudflare-Worker (POST, Header X-Auth-Token, Body {question, databaseContext}).
-- AuthToken hier NICHT veröffentlichen. Besser vor dem Start getgenv().PHANTIX_AUTH_TOKEN setzen.
local AI_CONFIG = {
    WorkerUrl = "https://broad-term-eb1f.taahasial90.workers.dev",
    AuthToken = "PASTE_A_NEW_ROTATED_AUTH_TOKEN_HERE",
    TimeoutSeconds = 28,   -- Sicherheitslimit, kein künstliches Warten
    MaxAttempts = 1,       -- keine 1,5-s-Wiederholungsverzögerung
    CooldownSeconds = 0,   -- unterschiedliche Rätsel dürfen sofort starten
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
local applyPowerState
local function setCompactPower(state)
    compactPowerOn = state == true
    CompactPower.Text = compactPowerOn and "AN" or "AUS"
    CompactPower.BackgroundColor3 = compactPowerOn and Theme.Emerald or Theme.CardGlass
    CompactPower.TextColor3 = Theme.Text
    if applyPowerState then
        applyPowerState(compactPowerOn)
    end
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

local function makeTabContent(name, visible)
    local isSettings = name == "Settings"
    local frameProps = {
        Name = name,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = visible,
        ZIndex = 5,
    }

    -- ScrollingFrame-only properties must NEVER be assigned to Dashboard/Console
    -- Frames. Roblox throws on an unknown property and stops the script here,
    -- leaving only the header and tab buttons visible (the exact blank-panel bug).
    if isSettings then
        frameProps.Active = true
        frameProps.ClipsDescendants = true
        frameProps.ScrollingEnabled = true
        frameProps.ScrollingDirection = Enum.ScrollingDirection.Y
        frameProps.ScrollBarThickness = 4
        frameProps.ScrollBarImageColor3 = Theme.Emerald
        frameProps.CanvasSize = UDim2.new(0, 0, 0, 0)
        frameProps.AutomaticCanvasSize = Enum.AutomaticSize.Y
    end

    local frame = new(isSettings and "ScrollingFrame" or "Frame", frameProps, TabContentRoot)

    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, frame)
    return frame
end

local DashboardContent = makeTabContent("Dashboard", true)
local SettingsContent = makeTabContent("Settings", false)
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
-- Lokale SAB_DB (aus "Local Auto Riddle.txt", unverändert übernommen) plus Normalisierung,
-- Mehrfach-Rätsel-Zerlegung und Auswertung der Worker-Antwort. Reine Lua-Funktionen,
-- keine GUI-Zugriffe, kein Netzwerk, kein Eingreifen ins Spiel.
local PHANTIX_ENGINE = (function()
    local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
    local function upperClean(s)
        local x = tostring(s or ""):upper():gsub("%s+", "")
        x = x:gsub("(%d)%.(%d)", "%1\1%2")      -- 2.5M / 1.25X: Dezimalpunkt schuetzen
        x = x:gsub("[%?%.%,!\"'`\n\r]", "")
        return (x:gsub("\1", "."))
    end

    -- SAB KNOWLEDGE BASE (Lua: bei doppelten Schlüsseln gewinnt der letzte Eintrag)
local SAB_DB = {
    -- owner identity
    ["real name"]                   = "SAMMY",
    ["sammy real name"]             = "SAMMY",
    ["sammys real name"]            = "SAMMY",
    ["my real name"]                = "SAMMY",
    ["creator real name"]           = "SAMMY",
    ["owner real name"]             = "SAMMY",
    ["creator name"]                = "SAMMY",
    ["who created sab"]             = "SAMMY",
    ["who made sab"]                = "SAMMY",
    ["who made steal a brainrot"]   = "SAMMY",
    ["who is the owner"]            = "SAMMY",
    ["who owns sab"]                = "SAMMY",
    ["owner"]                       = "SAMMY",
    ["creator"]                     = "SAMMY",
    ["name"]                        = "SAMMY",
    ["my name"]                     = "SAMMY",
    ["sammy name"]                  = "SAMMY",
    ["sammys name"]                 = "SAMMY",
    ["game owner"]                  = "SAMMY",
    ["developer"]                   = "SAMMY",
    ["dev"]                         = "SAMMY",
    ["made by"]                     = "SAMMY",
    ["created by"]                  = "SAMMY",
    ["made this game"]              = "SAMMY",
    ["real name of sammy"]          = "SAMMY",
    ["roblox username"]             = "SPYDERSAMMY",
    ["my roblox username"]          = "SPYDERSAMMY",
    ["sammy username"]              = "SPYDERSAMMY",
    ["sammy roblox name"]           = "SPYDERSAMMY",
    ["roblox name"]                 = "SPYDERSAMMY",
    ["username"]                    = "SPYDERSAMMY",
    ["my username"]                 = "SPYDERSAMMY",
    ["roblox"]                      = "SPYDERSAMMY",
    ["channel"]                     = "SPYDERSAMMY",
    ["handle"]                      = "SPYDERSAMMY",

    -- age / birth
    ["how old am i"]                = "24",
    ["how old is sammy"]            = "24",
    ["my age"]                      = "24",
    ["sammy age"]                   = "24",
    ["age"]                         = "24",
    ["birth year"]                  = "2002",
    ["year born"]                   = "2002",
    ["year i was born"]             = "2002",
    ["born year"]                   = "2002",
    ["birth day"]                   = "FRIDAY",
    ["day i was born"]              = "FRIDAY",
    ["day born"]                    = "FRIDAY",
    ["birthday"]                    = "FRIDAY",
    ["born on"]                     = "FRIDAY",
    ["birth month"]                 = "FEBRUARY",
    ["month born"]                  = "FEBRUARY",
    ["month i was born"]            = "FEBRUARY",
    ["where was i born"]            = "ALGERIA",
    ["where was i born at"]         = "ALGERIA",
    ["birthplace"]                  = "ALGERIA",
    ["where i was born"]            = "ALGERIA",

    -- location
    ["where am i from"]             = "BRAZIL",
    ["where is sammy from"]         = "BRAZIL",
    ["my country"]                  = "BRAZIL",
    ["sammy country"]               = "BRAZIL",
    ["country"]                     = "BRAZIL",
    ["where do i live"]             = "BRAZIL",
    ["where does sammy live"]       = "BRAZIL",
    ["sammy location"]              = "BRAZIL",
    ["location"]                    = "BRAZIL",
    ["from"]                        = "BRAZIL",
    ["birth country"]               = "BRAZIL",
    ["born in"]                     = "BRAZIL",
    ["lives in"]                    = "BRAZIL",
    ["comes from"]                  = "BRAZIL",
    ["nationality"]                 = "BRAZILIAN",
    ["sammy nationality"]           = "BRAZILIAN",
    ["my nationality"]              = "BRAZILIAN",
    ["state"]                       = "SAOPAULO",
    ["my state"]                    = "SAOPAULO",
    ["sammy state"]                 = "SAOPAULO",
    ["city"]                        = "SAOPAULO",
    ["my city"]                     = "SAOPAULO",
    ["sammy city"]                  = "SAOPAULO",

    -- favourites
    ["favorite color"]              = "BLUE",
    ["my color"]                    = "BLUE",
    ["sammy color"]                 = "BLUE",
    ["color"]                       = "BLUE",
    ["favorite color is blue"]      = "BLUE",
    ["color is blue"]               = "BLUE",
    ["favorite sport"]              = "FOOTBALL",
    ["sport"]                       = "FOOTBALL",
    ["my sport"]                    = "FOOTBALL",
    ["football"]                    = "FOOTBALL",
    ["favorite football player"]    = "RONALDO",
    ["my favorite football player"] = "RONALDO",
    ["football player"]             = "RONALDO",
    ["favorite player"]             = "RONALDO",
    ["player"]                      = "RONALDO",
    ["ronaldo"]                     = "RONALDO",
    ["favorite food"]               = "PIZZA",
    ["my food"]                     = "PIZZA",
    ["food"]                        = "PIZZA",
    ["favorite meal"]               = "PIZZA",
    ["favorite dish"]               = "PIZZA",
    ["favorite animal"]             = "SPIDER",
    ["my animal"]                   = "SPIDER",
    ["my pet"]                      = "SPIDER",
    ["pet name"]                    = "SPIDER",
    ["sammy pet name"]              = "SPIDER",
    ["pet"]                         = "SPIDER",
    ["animal"]                      = "SPIDER",
    ["favorite game"]               = "ROBLOX",
    ["game"]                        = "ROBLOX",
    ["favorite number"]             = "SEVEN",
    ["lucky number"]                = "SEVEN",
    ["number"]                      = "SEVEN",
    ["social media"]                = "YOUTUBE",
    ["youtube channel"]             = "SPYDERSAMMY",
    ["my youtube"]                  = "SPYDERSAMMY",
    ["sammy youtube"]               = "SPYDERSAMMY",
    ["youtube"]                     = "SPYDERSAMMY",
    ["discord"]                     = "ACE",
    ["discord server"]              = "ACE",
    ["sammy discord"]               = "SPYDERSAMMY",
    ["twitter"]                     = "SPYDERSAMMY",
    ["sammy twitter"]               = "SPYDERSAMMY",
    ["x account"]                   = "SPYDERSAMMY",
    ["tiktok"]                      = "SPYDERSAMMY",
    ["sammy tiktok"]                = "SPYDERSAMMY",
    ["instagram"]                   = "SPYDERSAMMY",

    -- release info
    ["game created on"]             = "FRIDAY",
    ["created on"]                  = "FRIDAY",
    ["what day was the game created"] = "FRIDAY",
    ["what day was sab created"]    = "FRIDAY",
    ["game creation day"]           = "FRIDAY",
    ["release month"]               = "MAY",
    ["release year"]                = "2025",
    ["year sab was created"]        = "2025",
    ["what year was sab created"]   = "2025",
    ["what year was the game created"] = "2025",
    ["year the game was created"]   = "2025",
    ["year sab was made"]           = "2025",
    ["month sab was made"]          = "MAY",
    ["month the game was made"]     = "MAY",
    ["month sab was released"]      = "MAY",
    ["what month was sab made"]     = "MAY",
    ["what month was sab released"] = "MAY",
    ["sab release month"]           = "MAY",
    ["day sab was made"]            = "FRIDAY",
    ["day sab was released"]        = "FRIDAY",
    ["what day was sab made"]       = "FRIDAY",
    ["what day was sab released"]   = "FRIDAY",
    ["sab release day"]             = "FRIDAY",
    ["game made on"]                = "FRIDAY",
    ["sab made on"]                 = "FRIDAY",
    ["day game released"]           = "FRIDAY",
    ["day sab released"]            = "FRIDAY",
    ["release day"]                 = "FRIDAY",
    ["day released"]                = "FRIDAY",
    ["what day was it released"]    = "FRIDAY",
    ["what day was it created"]     = "FRIDAY",
    ["year the game was made"]      = "2025",
    ["year made"]                   = "2025",
    ["year created"]                = "2025",
    ["what year was sab made"]      = "2025",
    ["year of sab"]                 = "2025",
    ["sab creation year"]           = "2025",
    ["creation year"]               = "2025",
    ["when was sab made"]           = "MAY162025",
    ["when made"]                   = "MAY162025",
    ["date made"]                   = "MAY162025",
    ["when was sab created"]        = "MAY162025",
    ["release date"]                = "MAY162025",
    ["when was sab released"]       = "MAY162025",
    ["when was the game released"]  = "MAY162025",
    ["game release date"]           = "MAY162025",
    ["game release"]                = "MAY162025",
    ["sab release"]                 = "MAY162025",
    ["game released"]               = "MAY162025",
    ["sab released"]                = "MAY162025",
    ["when created"]                = "MAY162025",
    ["when released"]               = "MAY162025",
    ["date released"]               = "MAY162025",
    ["date created"]                = "MAY162025",

    -- repeats
    ["my name twice"]               = "SAMMYSAMMY",
    ["my name 2 times"]             = "SAMMYSAMMY",
    ["my name 3 times"]             = "SAMMYSAMMYSAMMY",
    ["name twice"]                  = "SAMMYSAMMY",
    ["owner twice"]                 = "SAMMYSAMMY",
    ["creator twice"]               = "SAMMYSAMMY",
    ["my age twice"]                = "2424",
    ["my age 2 times"]              = "2424",
    ["my age 3 times"]              = "242424",
    ["favorite color twice"]        = "BLUEBLUE",
    ["favorite color 2 times"]      = "BLUEBLUE",
    ["favorite color 3 times"]      = "BLUEBLUEBLUE",
    ["favorite color three times"]  = "BLUEBLUEBLUE",
    ["favorite color 5 times"]      = "BLUEBLUEBLUEBLUEBLUE",
    ["my favorite color twice"]     = "BLUEBLUE",
    ["my favorite color 2 times"]   = "BLUEBLUE",
    ["my favorite color 3 times"]   = "BLUEBLUEBLUE",
    ["favorite sport twice"]        = "FOOTBALLFOOTBALL",
    ["favorite food twice"]         = "PIZZAPIZZA",

    -- traits
    ["first trait"]                 = "LIGHTNING",
    ["1st trait"]                   = "LIGHTNING",
    ["first trait created"]         = "LIGHTNING",
    ["1st trait created"]           = "LIGHTNING",
    ["first trait added"]           = "BUBBLEGUM",
    ["trait added first"]           = "BUBBLEGUM",
    ["trait first added"]           = "BUBBLEGUM",
    ["what trait"]                  = "LIGHTNING",
    ["trait"]                       = "LIGHTNING",
    ["trait you get when struck by lightning"] = "MATEO",
    ["struck by lightning"]         = "MATEO",
    ["lightning trait"]             = "MATEO",
    ["trait from lightning"]        = "MATEO",
    ["trait when struck by lightning"] = "MATEO",
    ["lightning strike trait"]      = "MATEO",
    ["get struck by lightning"]     = "MATEO",
    ["lightning gives"]             = "MATEO",
    ["struck by lightning trait"]   = "MATEO",
    ["lightning"]                   = "MATEO",
    ["mateo"]                       = "MATEO",

    -- mutations
    ["first mutation"]              = "BLOODROT",
    ["1st mutation"]                = "BLOODROT",
    ["second mutation"]             = "CANDY",
    ["2nd mutation"]                = "CANDY",
    ["third mutation"]              = "LAVA",
    ["3rd mutation"]                = "LAVA",
    ["fourth mutation"]             = "GALAXY",
    ["4th mutation"]                = "GALAXY",
    ["fifth mutation"]              = "YINYANG",
    ["5th mutation"]                = "YINYANG",
    ["sixth mutation"]              = "RADIOACTIVE",
    ["6th mutation"]                = "RADIOACTIVE",
    ["seventh mutation"]            = "CURSED",
    ["7th mutation"]                = "CURSED",
    ["eighth mutation"]             = "DIVINE",
    ["8th mutation"]                = "DIVINE",
    ["ninth mutation"]              = "CYBER",
    ["9th mutation"]                = "CYBER",
    ["tenth mutation"]              = "PHANTOM",
    ["10th mutation"]               = "PHANTOM",
    ["eleventh mutation"]           = "CRYSTAL",
    ["11th mutation"]               = "CRYSTAL",
    ["mutation 1"]  = "BLOODROT",    ["mutation number 1"]  = "BLOODROT",
    ["mutation 2"]  = "CANDY",       ["mutation number 2"]  = "CANDY",
    ["mutation 3"]  = "LAVA",        ["mutation number 3"]  = "LAVA",
    ["mutation 4"]  = "GALAXY",      ["mutation number 4"]  = "GALAXY",
    ["mutation 5"]  = "YINYANG",     ["mutation number 5"]  = "YINYANG",
    ["mutation 6"]  = "RADIOACTIVE", ["mutation number 6"]  = "RADIOACTIVE",
    ["mutation 7"]  = "CURSED",      ["mutation number 7"]  = "CURSED",
    ["mutation 8"]  = "DIVINE",      ["mutation number 8"]  = "DIVINE",
    ["mutation 9"]  = "CYBER",       ["mutation number 9"]  = "CYBER",
    ["mutation 10"] = "PHANTOM",     ["mutation number 10"] = "PHANTOM",
    ["mutation 11"] = "CRYSTAL",     ["mutation number 11"] = "CRYSTAL",
    ["evil mutation"]               = "CURSED",
    ["evil"]                        = "CURSED",
    ["cursed mutation"]             = "CURSED",
    ["angelic mutation"]            = "DIVINE",
    ["angelic"]                     = "DIVINE",
    ["divine mutation"]             = "DIVINE",
    ["good mutation"]               = "DIVINE",
    ["best mutation"]               = "DIVINE",
    ["top mutation"]                = "DIVINE",
    ["latest mutation"]             = "CRYSTAL",
    ["most recent mutation"]        = "CRYSTAL",
    ["most recent"]                 = "CRYSTAL",
    ["newest mutation"]             = "CRYSTAL",
    ["last mutation"]               = "CRYSTAL",
    ["divinecursed"]                = "DIVINECURSED",
    ["curseddivine"]                = "CURSEDDIVINE",
    ["green mutation"]              = "RADIOACTIVE",
    ["turns green"]                 = "RADIOACTIVE",
    ["green"]                       = "RADIOACTIVE",
    ["purple mutation"]             = "GALAXY",
    ["turns purple"]                = "GALAXY",
    ["purple"]                      = "GALAXY",
    ["black and white mutation"]    = "YINYANG",
    ["black mutation"]              = "YINYANG",
    ["turns black"]                 = "YINYANG",
    ["black and white"]             = "YINYANG",
    ["yellow mutation"]             = "DIVINE",
    ["turns yellow"]                = "DIVINE",
    ["yellow"]                      = "DIVINE",
    ["red mutation"]                = "CURSED",
    ["turns red"]                   = "CURSED",
    ["red"]                         = "CURSED",
    ["orange mutation"]             = "LAVA",
    ["turns orange"]                = "LAVA",
    ["orange"]                      = "LAVA",
    ["blue mutation"]               = "DIAMOND",
    ["pink mutation"]               = "CANDY",
    ["gold"]                        = "GOLD",
    ["diamond"]                     = "DIAMOND",
    ["bloodrot"]                    = "BLOODROT",
    ["rainbow"]                     = "RAINBOW",
    ["candy"]                       = "CANDY",
    ["lava"]                        = "LAVA",
    ["galaxy"]                      = "GALAXY",
    ["yinyang"]                     = "YINYANG",
    ["radioactive"]                 = "RADIOACTIVE",
    ["cursed"]                      = "CURSED",
    ["divine"]                      = "DIVINE",
    ["cyber"]                       = "CYBER",
    ["phantom"]                     = "PHANTOM",
    ["crystal"]                     = "CRYSTAL",
    ["color of gold mutation"]      = "YELLOW",
    ["color of diamond mutation"]   = "BLUE",
    ["color of bloodrot mutation"]  = "RED",
    ["color of rainbow mutation"]   = "RAINBOW",
    ["color of candy mutation"]     = "PINK",
    ["color of lava mutation"]      = "ORANGE",
    ["color of galaxy mutation"]    = "PURPLE",
    ["color of yinyang mutation"]   = "BLACK",
    ["color of radioactive mutation"] = "GREEN",
    ["color of cursed mutation"]    = "RED",
    ["color of divine mutation"]    = "YELLOW",
    ["color of cyber mutation"]     = "BLUE",
    ["color of phantom mutation"]   = "BLACK",
    ["color of crystal mutation"]   = "BLUEPURPLE",
    ["divine color"]                = "YELLOW",
    ["cursed color"]                = "RED",
    ["radioactive color"]           = "GREEN",
    ["galaxy color"]                = "PURPLE",
    ["yinyang color"]               = "BLACK",
    ["lava color"]                  = "ORANGE",
    ["what number is bloodrot"]     = "1",
    ["what number is candy"]        = "2",
    ["what number is lava"]         = "3",
    ["what number is galaxy"]       = "4",
    ["what number is yinyang"]      = "5",
    ["what number is radioactive"]  = "6",
    ["what number is cursed"]       = "7",
    ["what number is divine"]       = "8",
    ["what number is cyber"]        = "9",
    ["what number is phantom"]      = "10",
    ["what number is crystal"]      = "11",

    -- machines
    ["first machine"]               = "RAINBOWMACHINE",
    ["1st machine"]                 = "RAINBOWMACHINE",
    ["second machine"]              = "BUBBLEGUMMACHINE",
    ["2nd machine"]                 = "BUBBLEGUMMACHINE",
    ["third machine"]               = "FUSEMACHINE",
    ["3rd machine"]                 = "FUSEMACHINE",
    ["fourth machine"]              = "CRAFTMACHINE",
    ["4th machine"]                 = "CRAFTMACHINE",
    ["fifth machine"]               = "WITCHFUSE",
    ["5th machine"]                 = "WITCHFUSE",
    ["sixth machine"]               = "BRAINROTDEALER",
    ["6th machine"]                 = "BRAINROTDEALER",
    ["seventh machine"]             = "BRAINROTTRADER",
    ["7th machine"]                 = "BRAINROTTRADER",
    ["eighth machine"]              = "SANTASFUSE",
    ["8th machine"]                 = "SANTASFUSE",
    ["ninth machine"]               = "SANTASSHOP",
    ["9th machine"]                 = "SANTASSHOP",
    ["tenth machine"]               = "NEWYEARSMACHINE",
    ["10th machine"]                = "NEWYEARSMACHINE",
    ["eleventh machine"]            = "DUELSMACHINE",
    ["11th machine"]                = "DUELSMACHINE",
    ["twelfth machine"]             = "CUPIDSMACHINE",
    ["12th machine"]                = "CUPIDSMACHINE",
    ["thirteenth machine"]          = "TRADEMACHINE",
    ["13th machine"]                = "TRADEMACHINE",
    ["fourteenth machine"]          = "DIVINEFUSE",
    ["14th machine"]                = "DIVINEFUSE",
    ["fifteenth machine"]           = "EGGINCUBATOR",
    ["15th machine"]                = "EGGINCUBATOR",
    ["sixteenth machine"]           = "CYBERCRAFTMACHINE",
    ["16th machine"]                = "CYBERCRAFTMACHINE",
    ["seventeenth machine"]         = "SUMMERFUSE",
    ["17th machine"]                = "SUMMERFUSE",
    ["eighteenth machine"]          = "LOSTRADERS",
    ["18th machine"]                = "LOSTRADERS",
    ["machine 1"]  = "RAINBOWMACHINE",    ["machine number 1"]  = "RAINBOWMACHINE",
    ["machine 2"]  = "BUBBLEGUMMACHINE",  ["machine number 2"]  = "BUBBLEGUMMACHINE",
    ["machine 3"]  = "FUSEMACHINE",       ["machine number 3"]  = "FUSEMACHINE",
    ["machine 4"]  = "CRAFTMACHINE",      ["machine number 4"]  = "CRAFTMACHINE",
    ["machine 5"]  = "WITCHFUSE",         ["machine number 5"]  = "WITCHFUSE",
    ["machine 6"]  = "BRAINROTDEALER",    ["machine number 6"]  = "BRAINROTDEALER",
    ["machine 7"]  = "BRAINROTTRADER",    ["machine number 7"]  = "BRAINROTTRADER",
    ["machine 8"]  = "SANTASFUSE",        ["machine number 8"]  = "SANTASFUSE",
    ["machine 9"]  = "SANTASSHOP",        ["machine number 9"]  = "SANTASSHOP",
    ["machine 10"] = "NEWYEARSMACHINE",   ["machine number 10"] = "NEWYEARSMACHINE",
    ["machine 11"] = "DUELSMACHINE",      ["machine number 11"] = "DUELSMACHINE",
    ["machine 12"] = "CUPIDSMACHINE",     ["machine number 12"] = "CUPIDSMACHINE",
    ["machine 13"] = "TRADEMACHINE",      ["machine number 13"] = "TRADEMACHINE",
    ["machine 14"] = "DIVINEFUSE",        ["machine number 14"] = "DIVINEFUSE",
    ["machine 15"] = "EGGINCUBATOR",      ["machine number 15"] = "EGGINCUBATOR",
    ["machine 16"] = "CYBERCRAFTMACHINE", ["machine number 16"] = "CYBERCRAFTMACHINE",
    ["machine 17"] = "SUMMERFUSE",        ["machine number 17"] = "SUMMERFUSE",
    ["machine 18"] = "LOSTRADERS",        ["machine number 18"] = "LOSTRADERS",
    ["rainbowmachine"]              = "RAINBOWMACHINE",
    ["bubblegummachine"]            = "BUBBLEGUMMACHINE",
    ["fusemachine"]                 = "FUSEMACHINE",
    ["craftmachine"]                = "CRAFTMACHINE",
    ["witchfuse"]                   = "WITCHFUSE",
    ["brainrotdealer"]              = "BRAINROTDEALER",
    ["brainrottrader"]              = "BRAINROTTRADER",
    ["santasfuse"]                  = "SANTASFUSE",
    ["santasshop"]                  = "SANTASSHOP",
    ["newyearsmachine"]             = "NEWYEARSMACHINE",
    ["duelsmachine"]                = "DUELSMACHINE",
    ["cupidsmachine"]               = "CUPIDSMACHINE",
    ["trademachine"]                = "TRADEMACHINE",
    ["divinefuse"]                  = "DIVINEFUSE",
    ["eggincubator"]                = "EGGINCUBATOR",
    ["cybercraftmachine"]           = "CYBERCRAFTMACHINE",
    ["summerfuse"]                  = "SUMMERFUSE",
    ["lostraders"]                  = "LOSTRADERS",
    ["newest machine"]              = "LOSTRADERS",
    ["last machine"]                = "LOSTRADERS",
    ["latest machine"]              = "LOSTRADERS",

    -- brainrots + rarities
    ["og brainrot cannot be obtained"] = "HEADLESSHORSEMAN",
    ["headless horseman"]           = "HEADLESSHORSEMAN",
    ["rarest brainrot"]             = "HEADLESSHORSEMAN",
    ["rarest"]                      = "HEADLESSHORSEMAN",
    ["unobtainable brainrot"]       = "HEADLESSHORSEMAN",
    ["unobtainable"]                = "HEADLESSHORSEMAN",
    ["best brainrot"]               = "STRAWBERRYELEPHANT",
    ["first og added"]              = "STRAWBERRYELEPHANT",
    ["1st og"]                      = "STRAWBERRYELEPHANT",
    ["second og added"]             = "MEOWL",
    ["2nd og"]                      = "MEOWL",
    ["third og added"]              = "SKIBIDITOILET",
    ["3rd og"]                      = "SKIBIDITOILET",
    ["fourth og added"]             = "JOHNPORK",
    ["4th og"]                      = "JOHNPORK",
    ["og 1"]  = "STRAWBERRYELEPHANT", ["og number 1"] = "STRAWBERRYELEPHANT",
    ["og 2"]  = "MEOWL",              ["og number 2"] = "MEOWL",
    ["og 3"]  = "SKIBIDITOILET",      ["og number 3"] = "SKIBIDITOILET",
    ["og 4"]  = "JOHNPORK",           ["og number 4"] = "JOHNPORK",
    ["first brainrot added"]        = "STRAWBERRYELEPHANT",
    ["1st brainrot"]                = "STRAWBERRYELEPHANT",
    ["oldest brainrot"]             = "STRAWBERRYELEPHANT",
    ["worst brainrot"]              = "NOOBINIPIZZANINI",
    ["most common brainrot"]        = "NOOBINIPIZZANINI",
    ["least rare brainrot"]         = "NOOBINIPIZZANINI",
    ["weakest brainrot"]            = "NOOBINIPIZZANINI",
    ["common brainrot"]             = "NOOBINIPIZZANINI",
    ["most popular brainrot"]       = "DRAGONCANNELONNI",
    ["highest rarity"]              = "OG",
    ["rarest rarity"]               = "OG",
    ["top rarity"]                  = "OG",
    ["best rarity"]                 = "OG",
    ["6th rarity"]                  = "OG",
    ["sixth rarity"]                = "OG",
    ["lowest rarity"]               = "COMMON",
    ["worst rarity"]                = "COMMON",
    ["common rarity"]               = "COMMON",
    ["1st rarity"]                  = "COMMON",
    ["second rarity"]               = "UNCOMMON",
    ["2nd rarity"]                  = "UNCOMMON",
    ["third rarity"]                = "RARE",
    ["3rd rarity"]                  = "RARE",
    ["fourth rarity"]               = "EPIC",
    ["4th rarity"]                  = "EPIC",
    ["fifth rarity"]                = "LEGENDARY",
    ["5th rarity"]                  = "LEGENDARY",
    ["uncommon"]                    = "UNCOMMON",
    ["rare"]                        = "RARE",
    ["epic"]                        = "EPIC",
    ["legendary"]                   = "LEGENDARY",
    ["og"]                          = "OG",
    ["common"]                      = "COMMON",

    -- trivia
    ["fire represents"]             = "DRAGON",
    ["fire stands for"]             = "DRAGON",
    ["fire symbol"]                 = "DRAGON",
    ["fire meaning"]                = "DRAGON",
    ["fire brainrot"]               = "DRAGON",
    ["fire"]                        = "DRAGON",
    ["dragon"]                      = "DRAGON",
    ["won the world cup"]           = "SPAIN",
    ["world cup winner"]            = "SPAIN",
    ["world cup"]                   = "SPAIN",
    ["won world cup"]               = "SPAIN",
    ["football world cup"]          = "SPAIN",
    ["worst game owner"]            = "SECRETLOKII",
    ["most boring game owner"]      = "SECRETLOKII",
    ["worst owner"]                 = "SECRETLOKII",
    ["boring owner"]                = "SECRETLOKII",
    ["most boring owner"]           = "SECRETLOKII",
    ["most boring game on roblox"]  = "KEYBOARDESCAPE",
    ["boring game"]                 = "KEYBOARDESCAPE",
    ["most boring game"]            = "KEYBOARDESCAPE",
    ["boring roblox game"]          = "KEYBOARDESCAPE",
    ["spawned during admin abuse war"] = "RACOONINIJANDELINI",
    ["admin war brainrot"]          = "RACOONINIJANDELINI",
    ["spawned in admin war"]        = "RACOONINIJANDELINI",
    ["who did i fight in the admin abuse war"] = "JANDEL",
    ["fought in admin abuse war"]   = "JANDEL",
    ["who did sammy fight"]         = "JANDEL",
    ["sammy fought"]                = "JANDEL",
    ["fight in admin war"]          = "JANDEL",
    ["won the admin abuse war"]     = "GROWAGARDEN",
    ["admin abuse war"]             = "GROWAGARDEN",
    ["who won admin war"]           = "GROWAGARDEN",
    ["admin war winner"]            = "GROWAGARDEN",
    ["admin war"]                   = "GROWAGARDEN",
    ["worst secret"]                = "KARKERKARKURKUR",
    ["secret"]                      = "KARKERKARKURKUR",
    ["bad secret"]                  = "KARKERKARKURKUR",
    ["maximum server size"]         = "EIGHT",
    ["max server size"]             = "EIGHT",
    ["server size"]                 = "EIGHT",
    ["how many players"]            = "EIGHT",
    ["max players"]                 = "EIGHT",
    ["players"]                     = "EIGHT",
    ["player count"]                = "EIGHT",
    ["server"]                      = "EIGHT",
    ["how many players in server"]  = "EIGHT",
    ["server capacity"]             = "EIGHT",
    ["players per server"]          = "EIGHT",
    ["max server"]                  = "EIGHT",
    ["brother of hydra bunny"]      = "CERBERUS",
    ["hydra bunny brother"]         = "CERBERUS",
    ["hydra bunny"]                 = "CERBERUS",
    ["cerberus brother"]            = "CERBERUS",
    ["brother of hydra"]            = "CERBERUS",
    ["brother"]                     = "CERBERUS",
    ["cerberus"]                    = "CERBERUS",

    -- game meta
    ["game name"]                   = "STEALABRAINROT",
    ["name of the game"]            = "STEALABRAINROT",
    ["sab"]                         = "STEALABRAINROT",
    ["sab stands for"]              = "STEALABRAINROT",
    ["full name"]                   = "STEALABRAINROT",
    ["what is sab"]                 = "STEALABRAINROT",
    ["steal a brainrot"]            = "STEALABRAINROT",
    ["full game name"]              = "STEALABRAINROT",
    ["game full name"]              = "STEALABRAINROT",
    ["sab full name"]               = "STEALABRAINROT",
    ["number of mutations"]         = "14",
    ["how many mutations"]          = "14",
    ["total mutations"]             = "THIRTEEN",
    ["mutation count"]              = "THIRTEEN",
    ["number of machines"]          = "18",
    ["how many machines"]           = "18",
    ["total machines"]              = "18",
    ["machine count"]               = "EIGHTEEN",
    ["total rarities"]              = "SIX",
    ["how many rarities"]           = "SIX",
    ["number of rarities"]          = "SIX",
    ["rarities"]                    = "SIX",
    ["rarity count"]                = "SIX",
    ["brainrot count"]              = "THIRTEEN",
    ["how many brainrots"]          = "THIRTEEN",
    ["number brainrots"]            = "THIRTEEN",
    ["how many og brainrots"]       = "FIVE",
    ["total og brainrots"]          = "FIVE",
    ["og count"]                    = "FIVE",
    ["type of game"]                = "SIMULATOR",
    ["game genre"]                  = "SIMULATOR",
    ["genre"]                       = "SIMULATOR",
    ["game type"]                   = "SIMULATOR",
    ["what type"]                   = "SIMULATOR",
    ["sab genre"]                   = "SIMULATOR",
    ["sab type"]                    = "SIMULATOR",
    ["first update"]                = "MUTATIONS",
    ["1st update"]                  = "MUTATIONS",
    ["update"]                      = "MUTATIONS",

    -- pre-baked combos (splitter handles the rest)
    ["favorite color favorite sport"]   = "BLUEFOOTBALL",
    ["favorite color favorite animal"]  = "BLUESPIDER",
    ["favorite color favorite food"]    = "BLUEPIZZA",
    ["favorite color favorite player"]  = "BLUERONALDO",
    ["favorite color creator"]          = "BLUESAMMY",
    ["favorite color owner"]            = "BLUESAMMY",
    ["favorite color username"]         = "BLUESPYDERSAMMY",
    ["favorite sport favorite player"]  = "FOOTBALLRONALDO",
    ["favorite sport favorite animal"]  = "FOOTBALLSPIDER",
    ["name favorite food"]              = "SAMMYPIZZA",
    ["name favorite color"]             = "SAMMYBLUE",
        ["1 1 brainrot"] = "155",
    ["1 1 exist"] = "155",
    ["1 1s brainrot"] = "155",
    ["1 1s exist"] = "155",
    ["1 of 1"] = "1of1",
    ["1 of 1 brainrots"] = "155",
    ["1 of 1 brainrots exist"] = "155",
    ["1 of 1 exist"] = "155",
    ["1 of 1s brainrots"] = "155",
    ["1 of 1s exist"] = "155",
    ["1 speed keyboard escape"] = "1speedkeyboardescape",
    ["1 year event trait"] = "1year",
    ["1 year event trait date"] = "may2026",
    ["1 year event trait month"] = "may",
    ["1 year event trait release"] = "may2026",
    ["1 year event trait release date"] = "may2026",
    ["1 year event trait release month"] = "may",
    ["1 year event trait release year"] = "2026",
    ["1 year event trait year"] = "2026",
    ["1 year trait"] = "1year",
    ["1 year trait date"] = "may2026",
    ["1 year trait month"] = "may",
    ["1 year trait release"] = "may2026",
    ["1 year trait release date"] = "may2026",
    ["1 year trait release month"] = "may",
    ["1 year trait release year"] = "2026",
    ["1 year trait year"] = "2026",
    ["10 billion trait"] = "10b",
    ["10 billion trait date"] = "june2025",
    ["10 billion trait month"] = "june",
    ["10 billion trait release"] = "june2025",
    ["10 billion trait release date"] = "june2025",
    ["10 billion trait release month"] = "june",
    ["10 billion trait release year"] = "2025",
    ["10 billion trait year"] = "2025",
    ["10 billion visits trait"] = "10b",
    ["10 billion visits trait date"] = "june2025",
    ["10 billion visits trait month"] = "june",
    ["10 billion visits trait release"] = "june2025",
    ["10 billion visits trait release date"] = "june2025",
    ["10 billion visits trait release month"] = "june",
    ["10 billion visits trait release year"] = "2025",
    ["10 billion visits trait year"] = "2025",
    ["10b"] = "10b",
    ["10b trait"] = "10b",
    ["10b trait date"] = "june2025",
    ["10b trait month"] = "june",
    ["10b trait release"] = "june2025",
    ["10b trait release date"] = "june2025",
    ["10b trait release month"] = "june",
    ["10b trait release year"] = "2025",
    ["10b trait year"] = "2025",
    ["111"] = "111",
    ["155"] = "155",
    ["1of1"] = "1of1",
    ["1of1 brainrot"] = "155",
    ["1of1 brainrots"] = "155",
    ["1of1 brainrots exist"] = "155",
    ["1of1 exist"] = "155",
    ["1of1s brainrot"] = "155",
    ["1of1s brainrots"] = "155",
    ["1of1s exist"] = "155",
    ["1speedkeyboardescape"] = "1speedkeyboardescape",
    ["1st bee"] = "beeloco",
    ["1st bee brainrot"] = "beeloco",
    ["1st bee brainrot in game"] = "beeloco",
    ["1st bee brainrot in sab"] = "beeloco",
    ["1st bee brainrot in the"] = "beeloco",
    ["1st bee brainrot in the game"] = "beeloco",
    ["1st bee in game"] = "beeloco",
    ["1st bee in sab"] = "beeloco",
    ["1st bee in the game"] = "beeloco",
    ["1st bee lucky"] = "beeloco",
    ["1st bee lucky block"] = "beeloco",
    ["1st bee lucky block brainrot"] = "beeloco",
    ["1st bee shop"] = "beeloco",
    ["1st bee shop brainrot"] = "beeloco",
    ["1st bee update"] = "beeloco",
    ["1st bee update brainrot"] = "beeloco",
    ["1st best taco merchant"] = "sammynitruckini",
    ["1st brainrot"] = "noobinipizzanini",
    ["1st brainrot god"] = "tralalerotralala",
    ["1st brainrot that got removed"] = "tungtungtungsahur",
    ["1st brainrot that was reworked"] = "sammynispyderini",
    ["1st craft"] = "september2025",
    ["1st craft date"] = "september2025",
    ["1st craft day"] = "6",
    ["1st craft machine"] = "september2025",
    ["1st craft machine date"] = "september2025",
    ["1st craft machine day"] = "6",
    ["1st craft machine month"] = "september",
    ["1st craft machine release"] = "september2025",
    ["1st craft machine release date"] = "september2025",
    ["1st craft machine release day"] = "6",
    ["1st craft machine release month"] = "september",
    ["1st craft machine release year"] = "2025",
    ["1st craft machine year"] = "2025",
    ["1st craft month"] = "september",
    ["1st craft release"] = "september2025",
    ["1st craft release date"] = "september2025",
    ["1st craft release day"] = "6",
    ["1st craft release month"] = "september",
    ["1st craft release year"] = "2025",
    ["1st craft year"] = "2025",
    ["1st fuse"] = "lafusemachine",
    ["1st fuse date"] = "august2025",
    ["1st fuse day"] = "1",
    ["1st fuse machine"] = "lafusemachine",
    ["1st fuse machine date"] = "august2025",
    ["1st fuse machine day"] = "1",
    ["1st fuse machine month"] = "august",
    ["1st fuse machine release"] = "august2025",
    ["1st fuse machine release date"] = "august2025",
    ["1st fuse machine release day"] = "1",
    ["1st fuse machine release month"] = "august",
    ["1st fuse machine release year"] = "2025",
    ["1st fuse machine year"] = "2025",
    ["1st fuse month"] = "august",
    ["1st fuse release"] = "august2025",
    ["1st fuse release date"] = "august2025",
    ["1st fuse release day"] = "1",
    ["1st fuse release month"] = "august",
    ["1st fuse release year"] = "2025",
    ["1st fuse year"] = "2025",
    ["1st gear"] = "bat",
    ["1st god"] = "tralalerotralala",
    ["1st item"] = "bat",
    ["1st lucky block"] = "july2025",
    ["1st lucky block date"] = "july2025",
    ["1st lucky block day"] = "12",
    ["1st lucky block month"] = "july",
    ["1st lucky block release"] = "july2025",
    ["1st lucky block release date"] = "july2025",
    ["1st lucky block release day"] = "12",
    ["1st lucky block release month"] = "july",
    ["1st lucky block release year"] = "2025",
    ["1st lucky block year"] = "2025",
    ["1st machine"] = "rainbowmachine",
    ["1st machine added"] = "rainbowmachine",
    ["1st machine added date"] = "june2025",
    ["1st machine added day"] = "21",
    ["1st machine added month"] = "june",
    ["1st machine added release"] = "june2025",
    ["1st machine added release date"] = "june2025",
    ["1st machine added release day"] = "21",
    ["1st machine added release month"] = "june",
    ["1st machine added release year"] = "2025",
    ["1st machine added year"] = "2025",
    ["1st machine date"] = "june2025",
    ["1st machine day"] = "21",
    ["1st machine game"] = "rainbowmachine",
    ["1st machine month"] = "june",
    ["1st machine release"] = "june2025",
    ["1st machine release date"] = "june2025",
    ["1st machine release day"] = "21",
    ["1st machine release month"] = "june",
    ["1st machine release year"] = "2025",
    ["1st machine sab"] = "rainbowmachine",
    ["1st machine year"] = "2025",
    ["1st og"] = "strawberryelephant",
    ["1st og brainrot"] = "strawberryelephant",
    ["1st og brainrot in game"] = "strawberryelephant",
    ["1st og brainrot in the game"] = "strawberryelephant",
    ["1st og in game"] = "strawberryelephant",
    ["1st og in the game"] = "strawberryelephant",
    ["1st removed brainrot"] = "tungtungtungsahur",
    ["1st reworked brainrot"] = "sammynispyderini",
    ["1st secret"] = "lavaccasaturnosaturnita",
    ["1st secret brainrot"] = "lavaccasaturnosaturnita",
    ["1st secret in sab"] = "lavaccasaturnosaturnita",
    ["1st secret in sub"] = "lavaccasaturnosaturnita",
    ["1st secret in the game"] = "lavaccasaturnosaturnita",
    ["1st snake"] = "hydraserpent",
    ["1st snake added"] = "hydraserpent",
    ["1st snake brainrot"] = "hydraserpent",
    ["1st snake brainrot added"] = "hydraserpent",
    ["1st snake brainrot ever added"] = "hydraserpent",
    ["1st snake brainrot in game"] = "hydraserpent",
    ["1st snake brainrot in sab"] = "hydraserpent",
    ["1st snake brainrot in the game"] = "hydraserpent",
    ["1st snake brainrot that was added"] = "hydraserpent",
    ["1st snake brainrot that was ever added"] = "hydraserpent",
    ["1st snake ever added"] = "hydraserpent",
    ["1st snake in game"] = "hydraserpent",
    ["1st snake in sab"] = "hydraserpent",
    ["1st snake in the game"] = "hydraserpent",
    ["1st snake that was added"] = "hydraserpent",
    ["1st snake that was ever added"] = "hydraserpent",
    ["1st taco"] = "tipitopitaco",
    ["1st taco brainrot"] = "tipitopitaco",
    ["1st taco in the game"] = "tipitopitaco",
    ["1st taco merchant"] = "sammynitruckini",
    ["1year"] = "1year",
    ["2 brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["2 deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["2 removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["2013"] = "2013",
    ["2013 release year"] = "2013",
    ["2013 year"] = "2013",
    ["2026"] = "2026",
    ["2026 trait"] = "2026",
    ["2026 trait date"] = "december2025",
    ["2026 trait month"] = "december",
    ["2026 trait release"] = "december2025",
    ["2026 trait release date"] = "december2025",
    ["2026 trait release month"] = "december",
    ["2026 trait release year"] = "2025",
    ["2026 trait year"] = "2025",
    ["222"] = "222",
    ["26"] = "26",
    ["26 trait"] = "2026",
    ["26 trait date"] = "december2025",
    ["26 trait month"] = "december",
    ["26 trait release"] = "december2025",
    ["26 trait release date"] = "december2025",
    ["26 trait release month"] = "december",
    ["26 trait release year"] = "2025",
    ["26 trait year"] = "2025",
    ["2nd best"] = "strawberryelephant",
    ["2nd best brainrot"] = "strawberryelephant",
    ["2nd best brainrot in game"] = "strawberryelephant",
    ["2nd best brainrot in the game"] = "strawberryelephant",
    ["2nd best taco merchant"] = "nachorilla",
    ["2nd brainrot that got removed"] = "crocidilopenisini",
    ["2nd brainrot that was reworked"] = "unclitosamito",
    ["2nd fuse"] = "witchfuse",
    ["2nd fuse date"] = "october2025",
    ["2nd fuse day"] = "11",
    ["2nd fuse machine"] = "witchfuse",
    ["2nd fuse machine date"] = "october2025",
    ["2nd fuse machine day"] = "11",
    ["2nd fuse machine month"] = "october",
    ["2nd fuse machine release"] = "october2025",
    ["2nd fuse machine release date"] = "october2025",
    ["2nd fuse machine release day"] = "11",
    ["2nd fuse machine release month"] = "october",
    ["2nd fuse machine release year"] = "2025",
    ["2nd fuse machine year"] = "2025",
    ["2nd fuse month"] = "october",
    ["2nd fuse release"] = "october2025",
    ["2nd fuse release date"] = "october2025",
    ["2nd fuse release day"] = "11",
    ["2nd fuse release month"] = "october",
    ["2nd fuse release year"] = "2025",
    ["2nd fuse year"] = "2025",
    ["2nd name"] = "brakta",
    ["2nd name of sammy"] = "brakta",
    ["2nd name of sammys"] = "brakta",
    ["2nd og"] = "meowl",
    ["2nd og added"] = "meowl",
    ["2nd og added in sab"] = "meowl",
    ["2nd og added to sab"] = "meowl",
    ["2nd og brainrot"] = "meowl",
    ["2nd og in sab"] = "meowl",
    ["2nd og in the game"] = "meowl",
    ["2nd removed brainrot"] = "crocidilopenisini",
    ["2nd reworked brainrot"] = "unclitosamito",
    ["2nd taco merchant"] = "nachorilla",
    ["3 brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["3 headed"] = "hydraserpent",
    ["3 headed brainrot"] = "hydraserpent",
    ["3 headed brainrot added in todays update"] = "hydraserpent",
    ["3 headed brainrot added today"] = "hydraserpent",
    ["3 headed snake"] = "hydraserpent",
    ["3 headed snake brainrot"] = "hydraserpent",
    ["3 reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["333"] = "333",
    ["3rd best taco merchant"] = "tacoturbotacorito",
    ["3rd brainrot that was reworked"] = "gattatinonyanino",
    ["3rd fuse"] = "santafuse",
    ["3rd fuse date"] = "december2025",
    ["3rd fuse day"] = "6",
    ["3rd fuse machine"] = "santafuse",
    ["3rd fuse machine date"] = "december2025",
    ["3rd fuse machine day"] = "6",
    ["3rd fuse machine month"] = "december",
    ["3rd fuse machine release"] = "december2025",
    ["3rd fuse machine release date"] = "december2025",
    ["3rd fuse machine release day"] = "6",
    ["3rd fuse machine release month"] = "december",
    ["3rd fuse machine release year"] = "2025",
    ["3rd fuse machine year"] = "2025",
    ["3rd fuse month"] = "december",
    ["3rd fuse release"] = "december2025",
    ["3rd fuse release date"] = "december2025",
    ["3rd fuse release day"] = "6",
    ["3rd fuse release month"] = "december",
    ["3rd fuse release year"] = "2025",
    ["3rd fuse year"] = "2025",
    ["3rd og"] = "skibiditoilet",
    ["3rd og brainrot"] = "skibiditoilet",
    ["3rd reworked brainrot"] = "gattatinonyanino",
    ["3rd taco merchant"] = "tacoturbotacorito",
    ["444"] = "444",
    ["4th 3 headed"] = "hydraserpent",
    ["4th 3 headed brainrot"] = "hydraserpent",
    ["4th 3 headed brainrot added"] = "hydraserpent",
    ["4th 3 headed brainrot in the game"] = "hydraserpent",
    ["4th best taco merchant"] = "burritobat",
    ["4th fuse"] = "divinefuse",
    ["4th fuse date"] = "march2026",
    ["4th fuse day"] = "7",
    ["4th fuse machine"] = "divinefuse",
    ["4th fuse machine date"] = "march2026",
    ["4th fuse machine day"] = "7",
    ["4th fuse machine month"] = "march",
    ["4th fuse machine release"] = "march2026",
    ["4th fuse machine release date"] = "march2026",
    ["4th fuse machine release day"] = "7",
    ["4th fuse machine release month"] = "march",
    ["4th fuse machine release year"] = "2026",
    ["4th fuse machine year"] = "2026",
    ["4th fuse month"] = "march",
    ["4th fuse release"] = "march2026",
    ["4th fuse release date"] = "march2026",
    ["4th fuse release day"] = "7",
    ["4th fuse release month"] = "march",
    ["4th fuse release year"] = "2026",
    ["4th fuse year"] = "2026",
    ["4th headed"] = "hydraserpent",
    ["4th of july trait"] = "firework",
    ["4th of july trait date"] = "july2025",
    ["4th of july trait day"] = "4",
    ["4th of july trait month"] = "july",
    ["4th of july trait release"] = "july2025",
    ["4th of july trait release date"] = "july2025",
    ["4th of july trait release day"] = "4",
    ["4th of july trait release month"] = "july",
    ["4th of july trait release year"] = "2025",
    ["4th of july trait year"] = "2025",
    ["4th og"] = "headlesshorseman",
    ["4th og brainrot"] = "headlesshorseman",
    ["4th taco merchant"] = "burritobat",
    ["4th three headed"] = "hydraserpent",
    ["4th three headed brainrot"] = "hydraserpent",
    ["4th three headed brainrot added"] = "hydraserpent",
    ["4th three headed brainrot in the game"] = "hydraserpent",
    ["555"] = "555",
    ["57 5"] = "candinifluffini",
    ["5th fuse"] = "summerfuse",
    ["5th fuse date"] = "may2026",
    ["5th fuse day"] = "23",
    ["5th fuse machine"] = "summerfuse",
    ["5th fuse machine date"] = "may2026",
    ["5th fuse machine day"] = "23",
    ["5th fuse machine month"] = "may",
    ["5th fuse machine release"] = "may2026",
    ["5th fuse machine release date"] = "may2026",
    ["5th fuse machine release day"] = "23",
    ["5th fuse machine release month"] = "may",
    ["5th fuse machine release year"] = "2026",
    ["5th fuse machine year"] = "2026",
    ["5th fuse month"] = "may",
    ["5th fuse release"] = "may2026",
    ["5th fuse release date"] = "may2026",
    ["5th fuse release day"] = "23",
    ["5th fuse release month"] = "may",
    ["5th fuse release year"] = "2026",
    ["5th fuse year"] = "2026",
    ["5th og"] = "johnpork",
    ["5th og brainrot"] = "johnpork",
    ["666"] = "666",
    ["67"] = "67",
    ["6th brainrot based off a mythical creature"] = "hydraserpent",
    ["6th brainrot based off mythical creature"] = "hydraserpent",
    ["6th brainrot based off of a mythical creature"] = "hydraserpent",
    ["6th brainrot based on a mythical creature"] = "hydraserpent",
    ["6th brainrot based on mythical creature"] = "hydraserpent",
    ["6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based off of a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["6th brainrot to be based on mythical creature"] = "hydraserpent",
    ["6th mythical"] = "hydraserpent",
    ["6th mythical brainrot"] = "hydraserpent",
    ["6th mythical creature"] = "hydraserpent",
    ["6th mythical creature brainrot"] = "hydraserpent",
    ["6th og"] = "spyderelephant",
    ["6th og brainrot"] = "spyderelephant",
    ["76"] = "76",
    ["777"] = "777",
    ["888"] = "888",
    ["95 income"] = "lafusemachine",
    ["95m"] = "lafusemachine",
    ["95m sec"] = "lafusemachine",
    ["999"] = "999",
    ["added in todays admin abuse"] = "lupaandlipa",
    ["added in todays update"] = "hydraserpent",
    ["added last saturday"] = "orchidox",
    ["added last week"] = "orchidox",
    ["added today"] = "hydraserpent",
    ["admin abuse"] = "jandel",
    ["admin abuse brainrot"] = "lupaandlipa",
    ["admin abuse trait"] = "sleepy",
    ["admin abuse war"] = "sleepy",
    ["admin abuse war trait"] = "sleepy",
    ["admin machine"] = "november2025",
    ["admin machine date"] = "november2025",
    ["admin machine day"] = "29",
    ["admin machine month"] = "november",
    ["admin machine release"] = "november2025",
    ["admin machine release date"] = "november2025",
    ["admin machine release day"] = "29",
    ["admin machine release month"] = "november",
    ["admin machine release year"] = "2025",
    ["admin machine year"] = "2025",
    ["age"] = "24",
    ["all brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["all brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["all brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["all brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["all removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["all reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["always put code"] = "67",
    ["always put codes"] = "67",
    ["am i competitive at"] = "valorant",
    ["america"] = "usa",
    ["anniversary"] = "anniversary",
    ["anniversary trait"] = "1year",
    ["anniversary trait date"] = "may2026",
    ["anniversary trait month"] = "may",
    ["anniversary trait release"] = "may2026",
    ["anniversary trait release date"] = "may2026",
    ["anniversary trait release month"] = "may",
    ["anniversary trait release year"] = "2026",
    ["anniversary trait year"] = "2026",
    ["antonio"] = "green",
    ["antonio color"] = "green",
    ["aquadragon"] = "dragonaquanini",
    ["aquanini"] = "DragonAquanini",
    ["arcadragon"] = "red",
    ["arcadragon color"] = "red",
    ["artist"] = "drake",
    ["asteroid trait"] = "cometstruck",
    ["asteroid trait date"] = "june2025",
    ["asteroid trait day"] = "28",
    ["asteroid trait month"] = "june",
    ["asteroid trait release"] = "june2025",
    ["asteroid trait release date"] = "june2025",
    ["asteroid trait release day"] = "28",
    ["asteroid trait release month"] = "june",
    ["asteroid trait release year"] = "2025",
    ["asteroid trait year"] = "2025",
    ["aura"] = "aura",
    ["avatar"] = "legoastronaut",
    ["backrooms"] = "backrooms",
    ["base in today update"] = "emperor",
    ["base in todays update"] = "emperor",
    ["base skin"] = "1of1",
    ["base skin admin"] = "1of1",
    ["base skin today"] = "1of1",
    ["baseball bat"] = "bat",
    ["baseballbat"] = "bat",
    ["bat"] = "bat",
    ["bee block"] = "august2026",
    ["bee block date"] = "august2026",
    ["bee block day"] = "22",
    ["bee block month"] = "august",
    ["bee block release"] = "august2026",
    ["bee block release date"] = "august2026",
    ["bee block release day"] = "22",
    ["bee block release month"] = "august",
    ["bee block release year"] = "2026",
    ["bee block year"] = "2026",
    ["bee gear"] = "flyingbee",
    ["bee loco"] = "beeloco",
    ["bee lucky"] = "august2026",
    ["bee lucky block"] = "august2026",
    ["bee lucky block best brainrot"] = "orchidox",
    ["bee lucky block brainrot"] = "orchidox",
    ["bee lucky block brainrot date"] = "august2026",
    ["bee lucky block brainrot day"] = "22",
    ["bee lucky block brainrot month"] = "august",
    ["bee lucky block brainrot release"] = "august2026",
    ["bee lucky block brainrot release date"] = "august2026",
    ["bee lucky block brainrot release day"] = "22",
    ["bee lucky block brainrot release month"] = "august",
    ["bee lucky block brainrot release year"] = "2026",
    ["bee lucky block brainrot year"] = "2026",
    ["bee lucky block date"] = "august2026",
    ["bee lucky block day"] = "22",
    ["bee lucky block in sab"] = "august2026",
    ["bee lucky block in sab date"] = "august2026",
    ["bee lucky block in sab day"] = "22",
    ["bee lucky block in sab month"] = "august",
    ["bee lucky block in sab release"] = "august2026",
    ["bee lucky block in sab release date"] = "august2026",
    ["bee lucky block in sab release day"] = "22",
    ["bee lucky block in sab release month"] = "august",
    ["bee lucky block in sab release year"] = "2026",
    ["bee lucky block in sab year"] = "2026",
    ["bee lucky block in the game"] = "august2026",
    ["bee lucky block in the game date"] = "august2026",
    ["bee lucky block in the game day"] = "22",
    ["bee lucky block in the game month"] = "august",
    ["bee lucky block in the game release"] = "august2026",
    ["bee lucky block in the game release date"] = "august2026",
    ["bee lucky block in the game release day"] = "22",
    ["bee lucky block in the game release month"] = "august",
    ["bee lucky block in the game release year"] = "2026",
    ["bee lucky block in the game year"] = "2026",
    ["bee lucky block month"] = "august",
    ["bee lucky block most op brainrot"] = "orchidox",
    ["bee lucky block op brainrot"] = "orchidox",
    ["bee lucky block release"] = "august2026",
    ["bee lucky block release date"] = "august2026",
    ["bee lucky block release day"] = "22",
    ["bee lucky block release month"] = "august",
    ["bee lucky block release year"] = "2026",
    ["bee lucky block year"] = "2026",
    ["bee lucky blocks"] = "august2026",
    ["bee lucky blocks date"] = "august2026",
    ["bee lucky blocks day"] = "22",
    ["bee lucky blocks month"] = "august",
    ["bee lucky blocks release"] = "august2026",
    ["bee lucky blocks release date"] = "august2026",
    ["bee lucky blocks release day"] = "22",
    ["bee lucky blocks release month"] = "august",
    ["bee lucky blocks release year"] = "2026",
    ["bee lucky blocks year"] = "2026",
    ["bee lucky date"] = "august2026",
    ["bee lucky day"] = "22",
    ["bee lucky month"] = "august",
    ["bee lucky release"] = "august2026",
    ["bee lucky release date"] = "august2026",
    ["bee lucky release day"] = "22",
    ["bee lucky release month"] = "august",
    ["bee lucky release year"] = "2026",
    ["bee lucky year"] = "2026",
    ["bee shop brainrot"] = "orchidox",
    ["bee shop brainrot date"] = "august2026",
    ["bee shop brainrot day"] = "22",
    ["bee shop brainrot month"] = "august",
    ["bee shop brainrot release"] = "august2026",
    ["bee shop brainrot release date"] = "august2026",
    ["bee shop brainrot release day"] = "22",
    ["bee shop brainrot release month"] = "august",
    ["bee shop brainrot release year"] = "2026",
    ["bee shop brainrot year"] = "2026",
    ["bee update brainrot"] = "orchidox",
    ["bee update brainrot date"] = "august2026",
    ["bee update brainrot day"] = "22",
    ["bee update brainrot month"] = "august",
    ["bee update brainrot release"] = "august2026",
    ["bee update brainrot release date"] = "august2026",
    ["bee update brainrot release day"] = "22",
    ["bee update brainrot release month"] = "august",
    ["bee update brainrot release year"] = "2026",
    ["bee update brainrot year"] = "2026",
    ["beeloco"] = "beeloco",
    ["began making games"] = "2013",
    ["began making games in roblox"] = "2013",
    ["began making games in roblox release year"] = "2013",
    ["began making games in roblox year"] = "2013",
    ["began making games on roblox"] = "2013",
    ["began making games on roblox in"] = "2013",
    ["began making games on roblox in 2013"] = "2013",
    ["began making games on roblox in 2013 release year"] = "2013",
    ["began making games on roblox in 2013 year"] = "2013",
    ["began making games on roblox in release year"] = "2013",
    ["began making games on roblox in year"] = "2013",
    ["began making games on roblox release year"] = "2013",
    ["began making games on roblox year"] = "2013",
    ["began making games release year"] = "2013",
    ["began making games year"] = "2013",
    ["best admin abuse brainrot"] = "lupaandlipa",
    ["best bee block"] = "orchidox",
    ["best bee brainrot"] = "orchidox",
    ["best bee brainrot date"] = "august2026",
    ["best bee brainrot day"] = "22",
    ["best bee brainrot month"] = "august",
    ["best bee brainrot release"] = "august2026",
    ["best bee brainrot release date"] = "august2026",
    ["best bee brainrot release day"] = "22",
    ["best bee brainrot release month"] = "august",
    ["best bee brainrot release year"] = "2026",
    ["best bee brainrot year"] = "2026",
    ["best bee lucky"] = "orchidox",
    ["best bee lucky block"] = "orchidox",
    ["best bee lucky block brainrot"] = "orchidox",
    ["best bee lucky block brainrot date"] = "august2026",
    ["best bee lucky block brainrot day"] = "22",
    ["best bee lucky block brainrot month"] = "august",
    ["best bee lucky block brainrot release"] = "august2026",
    ["best bee lucky block brainrot release date"] = "august2026",
    ["best bee lucky block brainrot release day"] = "22",
    ["best bee lucky block brainrot release month"] = "august",
    ["best bee lucky block brainrot release year"] = "2026",
    ["best bee lucky block brainrot year"] = "2026",
    ["best bee shop"] = "orchidox",
    ["best bee shop brainrot"] = "orchidox",
    ["best bee shop brainrot date"] = "august2026",
    ["best bee shop brainrot day"] = "22",
    ["best bee shop brainrot month"] = "august",
    ["best bee shop brainrot release"] = "august2026",
    ["best bee shop brainrot release date"] = "august2026",
    ["best bee shop brainrot release day"] = "22",
    ["best bee shop brainrot release month"] = "august",
    ["best bee shop brainrot release year"] = "2026",
    ["best bee shop brainrot year"] = "2026",
    ["best bee update"] = "orchidox",
    ["best brainrot"] = "lupaandlipa",
    ["best brainrot added"] = "hydraserpent",
    ["best brainrot added admin abuse"] = "hydraserpent",
    ["best brainrot added in today admin abuse"] = "lupaandlipa",
    ["best brainrot added in today update"] = "lupaandlipa",
    ["best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["best brainrot added in todays update"] = "lupaandlipa",
    ["best brainrot added last saturday"] = "orchidox",
    ["best brainrot added last saturday date"] = "august2026",
    ["best brainrot added last saturday day"] = "22",
    ["best brainrot added last saturday month"] = "august",
    ["best brainrot added last saturday release"] = "august2026",
    ["best brainrot added last saturday release date"] = "august2026",
    ["best brainrot added last saturday release day"] = "22",
    ["best brainrot added last saturday release month"] = "august",
    ["best brainrot added last saturday release year"] = "2026",
    ["best brainrot added last saturday year"] = "2026",
    ["best brainrot added last week"] = "orchidox",
    ["best brainrot added last week date"] = "august2026",
    ["best brainrot added last week day"] = "22",
    ["best brainrot added last week month"] = "august",
    ["best brainrot added last week release"] = "august2026",
    ["best brainrot added last week release date"] = "august2026",
    ["best brainrot added last week release day"] = "22",
    ["best brainrot added last week release month"] = "august",
    ["best brainrot added last week release year"] = "2026",
    ["best brainrot added last week year"] = "2026",
    ["best brainrot added today"] = "lupaandlipa",
    ["best brainrot admin abuse"] = "hydraserpent",
    ["best brainrot except"] = "strawberryelephant",
    ["best brainrot except spyder"] = "strawberryelephant",
    ["best brainrot except spyder elephant"] = "strawberryelephant",
    ["best brainrot except spyderelephant"] = "strawberryelephant",
    ["best brainrot from bee lucky"] = "orchidox",
    ["best brainrot from bee lucky block"] = "orchidox",
    ["best brainrot from bee lucky block date"] = "august2026",
    ["best brainrot from bee lucky block day"] = "22",
    ["best brainrot from bee lucky block month"] = "august",
    ["best brainrot from bee lucky block release"] = "august2026",
    ["best brainrot from bee lucky block release date"] = "august2026",
    ["best brainrot from bee lucky block release day"] = "22",
    ["best brainrot from bee lucky block release month"] = "august",
    ["best brainrot from bee lucky block release year"] = "2026",
    ["best brainrot from bee lucky block year"] = "2026",
    ["best brainrot from previous gamemode"] = "hydrabunny",
    ["best brainrot from previous ltm"] = "hydrabunny",
    ["best brainrot from the bee lucky block"] = "orchidox",
    ["best brainrot in"] = "lupaandlipa",
    ["best brainrot in admin abuse"] = "lupaandlipa",
    ["best brainrot in bee lucky"] = "orchidox",
    ["best brainrot in bee lucky block"] = "orchidox",
    ["best brainrot in bee lucky block date"] = "august2026",
    ["best brainrot in bee lucky block day"] = "22",
    ["best brainrot in bee lucky block month"] = "august",
    ["best brainrot in bee lucky block release"] = "august2026",
    ["best brainrot in bee lucky block release date"] = "august2026",
    ["best brainrot in bee lucky block release day"] = "22",
    ["best brainrot in bee lucky block release month"] = "august",
    ["best brainrot in bee lucky block release year"] = "2026",
    ["best brainrot in bee lucky block year"] = "2026",
    ["best brainrot in game"] = "lupaandlipa",
    ["best brainrot in game except spyder elephant"] = "strawberryelephant",
    ["best brainrot in game except spyderelephant"] = "strawberryelephant",
    ["best brainrot in previous gamemode"] = "hydrabunny",
    ["best brainrot in previous limited time mode"] = "hydrabunny",
    ["best brainrot in previous ltm"] = "hydrabunny",
    ["best brainrot in the"] = "lupaandlipa",
    ["best brainrot in the bee lucky block"] = "orchidox",
    ["best brainrot in the game"] = "lupaandlipa",
    ["best brainrot in the game except spyder elephant"] = "strawberryelephant",
    ["best brainrot in the game except spyderelephant"] = "strawberryelephant",
    ["best brainrot in the previous gamemode"] = "hydrabunny",
    ["best brainrot in today update"] = "lupaandlipa",
    ["best brainrot in todays admin abuse"] = "lupaandlipa",
    ["best brainrot in todays update"] = "lupaandlipa",
    ["best brainrot last saturday"] = "orchidox",
    ["best brainrot last week"] = "orchidox",
    ["best brainrot released last saturday"] = "orchidox",
    ["best brainrot released last saturday date"] = "august2026",
    ["best brainrot released last saturday day"] = "22",
    ["best brainrot released last saturday month"] = "august",
    ["best brainrot released last saturday release"] = "august2026",
    ["best brainrot released last saturday release date"] = "august2026",
    ["best brainrot released last saturday release day"] = "22",
    ["best brainrot released last saturday release month"] = "august",
    ["best brainrot released last saturday release year"] = "2026",
    ["best brainrot released last saturday year"] = "2026",
    ["best brainrot released last week"] = "orchidox",
    ["best brainrot released last week date"] = "august2026",
    ["best brainrot released last week day"] = "22",
    ["best brainrot released last week month"] = "august",
    ["best brainrot released last week release"] = "august2026",
    ["best brainrot released last week release date"] = "august2026",
    ["best brainrot released last week release day"] = "22",
    ["best brainrot released last week release month"] = "august",
    ["best brainrot released last week release year"] = "2026",
    ["best brainrot released last week year"] = "2026",
    ["best brainrot reskin"] = "sammynitruckini",
    ["best brainrot reskin me"] = "sammynitruckini",
    ["best brainrot reskin of me"] = "sammynitruckini",
    ["best brainrot reskin of sammy"] = "sammynitruckini",
    ["best brainrot reskin sammy"] = "sammynitruckini",
    ["best brainrot that was added in today update"] = "lupaandlipa",
    ["best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["best brainrot that was added in todays update"] = "lupaandlipa",
    ["best brainrot that was added last saturday"] = "orchidox",
    ["best brainrot that was added last saturday date"] = "august2026",
    ["best brainrot that was added last saturday day"] = "22",
    ["best brainrot that was added last saturday month"] = "august",
    ["best brainrot that was added last saturday release"] = "august2026",
    ["best brainrot that was added last saturday release date"] = "august2026",
    ["best brainrot that was added last saturday release day"] = "22",
    ["best brainrot that was added last saturday release month"] = "august",
    ["best brainrot that was added last saturday release year"] = "2026",
    ["best brainrot that was added last saturday year"] = "2026",
    ["best brainrot that was added last week"] = "orchidox",
    ["best brainrot that was added last week date"] = "august2026",
    ["best brainrot that was added last week day"] = "22",
    ["best brainrot that was added last week month"] = "august",
    ["best brainrot that was added last week release"] = "august2026",
    ["best brainrot that was added last week release date"] = "august2026",
    ["best brainrot that was added last week release day"] = "22",
    ["best brainrot that was added last week release month"] = "august",
    ["best brainrot that was added last week release year"] = "2026",
    ["best brainrot that was added last week year"] = "2026",
    ["best brainrot that was added today"] = "lupaandlipa",
    ["best brainrot that was released last saturday"] = "orchidox",
    ["best brainrot that was released last saturday date"] = "august2026",
    ["best brainrot that was released last saturday day"] = "22",
    ["best brainrot that was released last saturday month"] = "august",
    ["best brainrot that was released last saturday release"] = "august2026",
    ["best brainrot that was released last saturday release date"] = "august2026",
    ["best brainrot that was released last saturday release day"] = "22",
    ["best brainrot that was released last saturday release month"] = "august",
    ["best brainrot that was released last saturday release year"] = "2026",
    ["best brainrot that was released last saturday year"] = "2026",
    ["best brainrot that was released last week"] = "orchidox",
    ["best brainrot that was released last week date"] = "august2026",
    ["best brainrot that was released last week day"] = "22",
    ["best brainrot that was released last week month"] = "august",
    ["best brainrot that was released last week release"] = "august2026",
    ["best brainrot that was released last week release date"] = "august2026",
    ["best brainrot that was released last week release day"] = "22",
    ["best brainrot that was released last week release month"] = "august",
    ["best brainrot that was released last week release year"] = "2026",
    ["best brainrot that was released last week year"] = "2026",
    ["best brainrot that we added today"] = "draculino",
    ["best brainrot today"] = "lupaandlipa",
    ["best brainrot today update"] = "hydraserpent",
    ["best brainrot todays update"] = "hydraserpent",
    ["best brainrot we added today"] = "draculino",
    ["best brainrot without"] = "strawberryelephant",
    ["best brainrot without spyder"] = "strawberryelephant",
    ["best brainrot without spyder elephant"] = "strawberryelephant",
    ["best brainrot without spyderelephant"] = "strawberryelephant",
    ["best egg"] = "dragonegg",
    ["best egg from new ltm"] = "dragonegg",
    ["best egg from previous gamemode"] = "hydrabunnyegg",
    ["best egg from previous ltm"] = "hydrabunnyegg",
    ["best egg from the new ltm"] = "dragonegg",
    ["best egg from this ltm"] = "dragonegg",
    ["best egg in current ltm"] = "dragonegg",
    ["best egg in game"] = "dragonegg",
    ["best egg in limited time mode"] = "dragonegg",
    ["best egg in ltm"] = "dragonegg",
    ["best egg in new ltm"] = "dragonegg",
    ["best egg in previous gamemode"] = "hydrabunnyegg",
    ["best egg in previous ltm"] = "hydrabunnyegg",
    ["best egg in the current limited time mode"] = "dragonegg",
    ["best egg in the current ltm"] = "dragonegg",
    ["best egg in the game"] = "dragonegg",
    ["best egg in the ltm"] = "dragonegg",
    ["best egg in the new gamemode"] = "dragonegg",
    ["best egg in the new limited time mode"] = "dragonegg",
    ["best egg in the new ltm"] = "dragonegg",
    ["best egg in this gamemode"] = "dragonegg",
    ["best egg in this limited time mode"] = "dragonegg",
    ["best egg in this ltm"] = "dragonegg",
    ["best egg that you can get in ltm"] = "dragonegg",
    ["best egg that you can get in new ltm"] = "dragonegg",
    ["best egg that you can get in new ltm or ltm"] = "dragonegg",
    ["best egg that you can get in this ltm"] = "dragonegg",
    ["best egg that you can obtain in this ltm"] = "dragonegg",
    ["best egg that you could get in ltm"] = "dragonegg",
    ["best egg that you could get in new ltm"] = "dragonegg",
    ["best egg that you could get in new ltm or ltm"] = "dragonegg",
    ["best egg you can get in this ltm"] = "dragonegg",
    ["best egg you can obtain in this ltm"] = "dragonegg",
    ["best fuse brainrot"] = "griffin",
    ["best fuse machine brainrot"] = "griffin",
    ["best looking mutation for meowl"] = "cyber",
    ["best looking mutation for meowl date"] = "april2026",
    ["best looking mutation for meowl day"] = "18",
    ["best looking mutation for meowl month"] = "april",
    ["best looking mutation for meowl release"] = "april2026",
    ["best looking mutation for meowl release date"] = "april2026",
    ["best looking mutation for meowl release day"] = "18",
    ["best looking mutation for meowl release month"] = "april",
    ["best looking mutation for meowl release year"] = "2026",
    ["best looking mutation for meowl year"] = "2026",
    ["best looking mutation on meowl"] = "cyber",
    ["best looking mutation on meowl date"] = "april2026",
    ["best looking mutation on meowl day"] = "18",
    ["best looking mutation on meowl month"] = "april",
    ["best looking mutation on meowl release"] = "april2026",
    ["best looking mutation on meowl release date"] = "april2026",
    ["best looking mutation on meowl release day"] = "18",
    ["best looking mutation on meowl release month"] = "april",
    ["best looking mutation on meowl release year"] = "2026",
    ["best looking mutation on meowl year"] = "2026",
    ["best merchant taco"] = "sammynitruckini",
    ["best mutation"] = "crystal",
    ["best mutation currently"] = "crystal",
    ["best mutation for meowl visually"] = "cyber",
    ["best mutation for meowl visually date"] = "april2026",
    ["best mutation for meowl visually day"] = "18",
    ["best mutation for meowl visually month"] = "april",
    ["best mutation for meowl visually release"] = "april2026",
    ["best mutation for meowl visually release date"] = "april2026",
    ["best mutation for meowl visually release day"] = "18",
    ["best mutation for meowl visually release month"] = "april",
    ["best mutation for meowl visually release year"] = "2026",
    ["best mutation for meowl visually year"] = "2026",
    ["best mutation for my favorite brainrot visually"] = "cyber",
    ["best mutation right now"] = "crystal",
    ["best mutation rn"] = "crystal",
    ["best new brainrot"] = "draculino",
    ["best new brainrot in ltm"] = "draculino",
    ["best new brainrot in the ltm"] = "draculino",
    ["best reskin"] = "sammynitruckini",
    ["best reskin me"] = "sammynitruckini",
    ["best reskin of me"] = "sammynitruckini",
    ["best reskin of sammy"] = "sammynitruckini",
    ["best reskin sammy"] = "sammynitruckini",
    ["best taco"] = "latacocombinasion",
    ["best taco brainrot"] = "latacocombinasion",
    ["best taco merchant"] = "sammynitruckini",
    ["best visual mutation for favorite brainrot"] = "cyber",
    ["best visual mutation for favorite brainrot date"] = "april2026",
    ["best visual mutation for favorite brainrot day"] = "18",
    ["best visual mutation for favorite brainrot month"] = "april",
    ["best visual mutation for favorite brainrot release"] = "april2026",
    ["best visual mutation for favorite brainrot release date"] = "april2026",
    ["best visual mutation for favorite brainrot release day"] = "18",
    ["best visual mutation for favorite brainrot release month"] = "april",
    ["best visual mutation for favorite brainrot release year"] = "2026",
    ["best visual mutation for favorite brainrot year"] = "2026",
    ["best visual mutation for meowl"] = "cyber",
    ["best visual mutation for meowl date"] = "april2026",
    ["best visual mutation for meowl day"] = "18",
    ["best visual mutation for meowl month"] = "april",
    ["best visual mutation for meowl release"] = "april2026",
    ["best visual mutation for meowl release date"] = "april2026",
    ["best visual mutation for meowl release day"] = "18",
    ["best visual mutation for meowl release month"] = "april",
    ["best visual mutation for meowl release year"] = "2026",
    ["best visual mutation for meowl year"] = "2026",
    ["best visual mutation for my favorite brainrot"] = "cyber",
    ["best visual mutation for my favorite brainrot date"] = "april2026",
    ["best visual mutation for my favorite brainrot day"] = "18",
    ["best visual mutation for my favorite brainrot month"] = "april",
    ["best visual mutation for my favorite brainrot release"] = "april2026",
    ["best visual mutation for my favorite brainrot release date"] = "april2026",
    ["best visual mutation for my favorite brainrot release day"] = "18",
    ["best visual mutation for my favorite brainrot release month"] = "april",
    ["best visual mutation for my favorite brainrot release year"] = "2026",
    ["best visual mutation for my favorite brainrot year"] = "2026",
    ["best visual mutation on meowl"] = "cyber",
    ["best visual mutation on meowl date"] = "april2026",
    ["best visual mutation on meowl day"] = "18",
    ["best visual mutation on meowl month"] = "april",
    ["best visual mutation on meowl release"] = "april2026",
    ["best visual mutation on meowl release date"] = "april2026",
    ["best visual mutation on meowl release day"] = "18",
    ["best visual mutation on meowl release month"] = "april",
    ["best visual mutation on meowl release year"] = "2026",
    ["best visual mutation on meowl year"] = "2026",
    ["better 1speedkeyboardescape"] = "growagarden",
    ["better escape"] = "growagarden",
    ["better keyboard"] = "growagarden",
    ["better loki"] = "jandel",
    ["better lokii"] = "jandel",
    ["better luckymatg"] = "jandel",
    ["better secretloki"] = "jandel",
    ["better secretlokii"] = "jandel",
    ["better than 1 speed keyboard escape"] = "growagarden",
    ["better than 1speedkeyboardescape"] = "growagarden",
    ["better than loki"] = "jandel",
    ["better than lokii"] = "jandel",
    ["better than luckymatg"] = "jandel",
    ["better than secretloki"] = "jandel",
    ["better than secretlokii"] = "jandel",
    ["birth day"] = "24",
    ["birth month"] = "february",
    ["birth year"] = "2002",
    ["birthday"] = "february24",
    ["birthday month"] = "february",
    ["black"] = "black",
    ["bloodrot"] = "bloodrot",
    ["bloodrot date"] = "june2025",
    ["bloodrot day"] = "7",
    ["bloodrot month"] = "june",
    ["bloodrot mutation"] = "bloodrot",
    ["bloodrot mutation date"] = "june2025",
    ["bloodrot mutation day"] = "7",
    ["bloodrot mutation month"] = "june",
    ["bloodrot mutation release"] = "june2025",
    ["bloodrot mutation release date"] = "june2025",
    ["bloodrot mutation release day"] = "7",
    ["bloodrot mutation release month"] = "june",
    ["bloodrot mutation release year"] = "2025",
    ["bloodrot mutation year"] = "2025",
    ["bloodrot release"] = "june2025",
    ["bloodrot release date"] = "june2025",
    ["bloodrot release day"] = "7",
    ["bloodrot release month"] = "june",
    ["bloodrot release year"] = "2025",
    ["bloodrot year"] = "2025",
    ["blue"] = "blue",
    ["blue egg trait"] = "blueegg",
    ["blue egg trait date"] = "april2026",
    ["blue egg trait month"] = "april",
    ["blue egg trait release"] = "april2026",
    ["blue egg trait release date"] = "april2026",
    ["blue egg trait release month"] = "april",
    ["blue egg trait release year"] = "2026",
    ["blue egg trait year"] = "2026",
    ["blue suit of signore carapace"] = "blue",
    ["blueballoon"] = "blueballoon",
    ["blueegg"] = "blueegg",
    ["body skin color"] = "yellow",
    ["bombardini tortini"] = "bombardinitortinii",
    ["bombardini tortinii"] = "bombardinitortinii",
    ["bombardinitortinii"] = "bombardinitortinii",
    ["bombardiro"] = "bombardiro",
    ["bombardiro trait"] = "bombardiro",
    ["bombardiro trait date"] = "june2025",
    ["bombardiro trait month"] = "june",
    ["bombardiro trait release"] = "june2025",
    ["bombardiro trait release date"] = "june2025",
    ["bombardiro trait release month"] = "june",
    ["bombardiro trait release year"] = "2025",
    ["bombardiro trait year"] = "2025",
    ["born month"] = "february",
    ["born year"] = "2002",
    ["brainrot added in todays admin abuse"] = "lupaandlipa",
    ["brainrot added in todays update"] = "hydraserpent",
    ["brainrot added last saturday"] = "orchidox",
    ["brainrot added last saturday date"] = "august2026",
    ["brainrot added last saturday day"] = "22",
    ["brainrot added last saturday month"] = "august",
    ["brainrot added last saturday release"] = "august2026",
    ["brainrot added last saturday release date"] = "august2026",
    ["brainrot added last saturday release day"] = "22",
    ["brainrot added last saturday release month"] = "august",
    ["brainrot added last saturday release year"] = "2026",
    ["brainrot added last saturday year"] = "2026",
    ["brainrot added last week"] = "orchidox",
    ["brainrot added last week date"] = "august2026",
    ["brainrot added last week day"] = "22",
    ["brainrot added last week month"] = "august",
    ["brainrot added last week release"] = "august2026",
    ["brainrot added last week release date"] = "august2026",
    ["brainrot added last week release day"] = "22",
    ["brainrot added last week release month"] = "august",
    ["brainrot added last week release year"] = "2026",
    ["brainrot added last week year"] = "2026",
    ["brainrot added today"] = "hydraserpent",
    ["brainrot deleted"] = "tungtungtungsahur",
    ["brainrot for money ritual"] = "moneymoneypuggy",
    ["brainrot for new ritual"] = "moneymoneypuggy",
    ["brainrot from cave island"] = "draculino",
    ["brainrot from money"] = "lospuggies",
    ["brainrot from money ritual"] = "lospuggies",
    ["brainrot from new ritual"] = "lospuggies",
    ["brainrot from ritual"] = "lospuggies",
    ["brainrot from the cave island"] = "draculino",
    ["brainrot from the money ritual"] = "lospuggies",
    ["brainrot from the new ritual"] = "lospuggies",
    ["brainrot get money"] = "lospuggies",
    ["brainrot get ritual"] = "lospuggies",
    ["brainrot give money"] = "lospuggies",
    ["brainrot give ritual"] = "lospuggies",
    ["brainrot god lucky block"] = "july2025",
    ["brainrot god lucky block date"] = "july2025",
    ["brainrot god lucky block day"] = "12",
    ["brainrot god lucky block month"] = "july",
    ["brainrot god lucky block release"] = "july2025",
    ["brainrot god lucky block release date"] = "july2025",
    ["brainrot god lucky block release day"] = "12",
    ["brainrot god lucky block release month"] = "july",
    ["brainrot god lucky block release year"] = "2025",
    ["brainrot god lucky block year"] = "2025",
    ["brainrot in todays admin abuse"] = "lupaandlipa",
    ["brainrot in todays update"] = "hydraserpent",
    ["brainrot last saturday"] = "orchidox",
    ["brainrot last week"] = "orchidox",
    ["brainrot make ritual"] = "moneymoneypuggy",
    ["brainrot money ritual"] = "moneymoneypuggy",
    ["brainrot need ritual"] = "moneymoneypuggy",
    ["brainrot needed for money ritual"] = "moneymoneypuggy",
    ["brainrot needed for new ritual"] = "moneymoneypuggy",
    ["brainrot obtained from cave island"] = "draculino",
    ["brainrot obtained from the cave island"] = "draculino",
    ["brainrot released last saturday"] = "orchidox",
    ["brainrot released last saturday date"] = "august2026",
    ["brainrot released last saturday day"] = "22",
    ["brainrot released last saturday month"] = "august",
    ["brainrot released last saturday release"] = "august2026",
    ["brainrot released last saturday release date"] = "august2026",
    ["brainrot released last saturday release day"] = "22",
    ["brainrot released last saturday release month"] = "august",
    ["brainrot released last saturday release year"] = "2026",
    ["brainrot released last saturday year"] = "2026",
    ["brainrot released last week"] = "orchidox",
    ["brainrot released last week date"] = "august2026",
    ["brainrot released last week day"] = "22",
    ["brainrot released last week month"] = "august",
    ["brainrot released last week release"] = "august2026",
    ["brainrot released last week release date"] = "august2026",
    ["brainrot released last week release day"] = "22",
    ["brainrot released last week release month"] = "august",
    ["brainrot released last week release year"] = "2026",
    ["brainrot released last week year"] = "2026",
    ["brainrot remove"] = "tungtungtungsahur",
    ["brainrot removed"] = "tungtungtungsahur",
    ["brainrot reward ritual"] = "lospuggies",
    ["brainrot reworked"] = "sammynispyderini",
    ["brainrot that got deleted"] = "tungtungtungsahur",
    ["brainrot that got remove"] = "tungtungtungsahur",
    ["brainrot that got removed"] = "tungtungtungsahur",
    ["brainrot that got reworked"] = "sammynispyderini",
    ["brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["brainrot that was added in todays update"] = "hydraserpent",
    ["brainrot that was added last saturday"] = "orchidox",
    ["brainrot that was added last saturday date"] = "august2026",
    ["brainrot that was added last saturday day"] = "22",
    ["brainrot that was added last saturday month"] = "august",
    ["brainrot that was added last saturday release"] = "august2026",
    ["brainrot that was added last saturday release date"] = "august2026",
    ["brainrot that was added last saturday release day"] = "22",
    ["brainrot that was added last saturday release month"] = "august",
    ["brainrot that was added last saturday release year"] = "2026",
    ["brainrot that was added last saturday year"] = "2026",
    ["brainrot that was added last week"] = "orchidox",
    ["brainrot that was added last week date"] = "august2026",
    ["brainrot that was added last week day"] = "22",
    ["brainrot that was added last week month"] = "august",
    ["brainrot that was added last week release"] = "august2026",
    ["brainrot that was added last week release date"] = "august2026",
    ["brainrot that was added last week release day"] = "22",
    ["brainrot that was added last week release month"] = "august",
    ["brainrot that was added last week release year"] = "2026",
    ["brainrot that was added last week year"] = "2026",
    ["brainrot that was added today"] = "hydraserpent",
    ["brainrot that was deleted"] = "tungtungtungsahur",
    ["brainrot that was released last saturday"] = "orchidox",
    ["brainrot that was released last saturday date"] = "august2026",
    ["brainrot that was released last saturday day"] = "22",
    ["brainrot that was released last saturday month"] = "august",
    ["brainrot that was released last saturday release"] = "august2026",
    ["brainrot that was released last saturday release date"] = "august2026",
    ["brainrot that was released last saturday release day"] = "22",
    ["brainrot that was released last saturday release month"] = "august",
    ["brainrot that was released last saturday release year"] = "2026",
    ["brainrot that was released last saturday year"] = "2026",
    ["brainrot that was released last week"] = "orchidox",
    ["brainrot that was released last week date"] = "august2026",
    ["brainrot that was released last week day"] = "22",
    ["brainrot that was released last week month"] = "august",
    ["brainrot that was released last week release"] = "august2026",
    ["brainrot that was released last week release date"] = "august2026",
    ["brainrot that was released last week release day"] = "22",
    ["brainrot that was released last week release month"] = "august",
    ["brainrot that was released last week release year"] = "2026",
    ["brainrot that was released last week year"] = "2026",
    ["brainrot that was removed"] = "tungtungtungsahur",
    ["brainrot that was reworked"] = "sammynispyderini",
    ["brainrot that you can get from cave island"] = "draculino",
    ["brainrot that you can get from the cave island"] = "draculino",
    ["brainrot that you can obtain from cave island"] = "draculino",
    ["brainrot that you can obtain from the cave island"] = "draculino",
    ["brainrot that you get from money money puggy ritual"] = "lospuggies",
    ["brainrot that you get from money ritual"] = "lospuggies",
    ["brainrot that you get from new money money puggy ritual"] = "lospuggies",
    ["brainrot that you get from new ritual"] = "lospuggies",
    ["brainrot to make money ritual"] = "moneymoneypuggy",
    ["brainrot to make new ritual"] = "moneymoneypuggy",
    ["brainrot to use for money ritual"] = "moneymoneypuggy",
    ["brainrot to use for new ritual"] = "moneymoneypuggy",
    ["brainrot today admin abuse"] = "hydraserpent",
    ["brainrot today update"] = "hydraserpent",
    ["brainrot todays admin abuse"] = "hydraserpent",
    ["brainrot todays update"] = "hydraserpent",
    ["brainrot use ritual"] = "moneymoneypuggy",
    ["brainrot used for money ritual"] = "moneymoneypuggy",
    ["brainrot you can get from cave island"] = "draculino",
    ["brainrot you can get from the cave island"] = "draculino",
    ["brainrot you can obtain from cave island"] = "draculino",
    ["brainrot you can obtain from the cave island"] = "draculino",
    ["brainrot you get from money ritual"] = "lospuggies",
    ["brainrot you get from new ritual"] = "lospuggies",
    ["brainrot you need to use for money ritual"] = "moneymoneypuggy",
    ["brainrot you need to use for new ritual"] = "moneymoneypuggy",
    ["brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots that got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["brakta"] = "brakta",
    ["brother"] = "samuel",
    ["brother name"] = "samuel",
    ["brown"] = "brown",
    ["bruno mars"] = "brunomars",
    ["bruno mars concert trait"] = "concert",
    ["bruno mars concert trait date"] = "january2026",
    ["bruno mars concert trait day"] = "17",
    ["bruno mars concert trait month"] = "january",
    ["bruno mars concert trait release"] = "january2026",
    ["bruno mars concert trait release date"] = "january2026",
    ["bruno mars concert trait release day"] = "17",
    ["bruno mars concert trait release month"] = "january",
    ["bruno mars concert trait release year"] = "2026",
    ["bruno mars concert trait year"] = "2026",
    ["bruno mars trait"] = "concert",
    ["bruno mars trait date"] = "january2026",
    ["bruno mars trait day"] = "17",
    ["bruno mars trait month"] = "january",
    ["bruno mars trait release"] = "january2026",
    ["bruno mars trait release date"] = "january2026",
    ["bruno mars trait release day"] = "17",
    ["bruno mars trait release month"] = "january",
    ["bruno mars trait release year"] = "2026",
    ["bruno mars trait year"] = "2026",
    ["brunomars"] = "brunomars",
    ["bubblegum"] = "bubblegum",
    ["bubblegum machine"] = "bubblegummachine",
    ["bubblegum machine date"] = "july2025",
    ["bubblegum machine day"] = "18",
    ["bubblegum machine month"] = "july",
    ["bubblegum machine release"] = "july2025",
    ["bubblegum machine release date"] = "july2025",
    ["bubblegum machine release day"] = "18",
    ["bubblegum machine release month"] = "july",
    ["bubblegum machine release year"] = "2025",
    ["bubblegum machine year"] = "2025",
    ["bubblegum trait"] = "bubblegum",
    ["bubblegum trait date"] = "july2025",
    ["bubblegum trait day"] = "18",
    ["bubblegum trait month"] = "july",
    ["bubblegum trait release"] = "july2025",
    ["bubblegum trait release date"] = "july2025",
    ["bubblegum trait release day"] = "18",
    ["bubblegum trait release month"] = "july",
    ["bubblegum trait release year"] = "2025",
    ["bubblegum trait year"] = "2025",
    ["bull"] = "bull",
    ["bull trait"] = "bull",
    ["bull trait date"] = "july2026",
    ["bull trait day"] = "25",
    ["bull trait month"] = "july",
    ["bull trait release"] = "july2026",
    ["bull trait release date"] = "july2026",
    ["bull trait release day"] = "25",
    ["bull trait release month"] = "july",
    ["bull trait release year"] = "2026",
    ["bull trait year"] = "2026",
    ["bumbatron"] = "bumbatron",
    ["bunny"] = "hydrabunny",
    ["bunny ears"] = "bunnyears",
    ["bunny ears date"] = "april2026",
    ["bunny ears month"] = "april",
    ["bunny ears release"] = "april2026",
    ["bunny ears release date"] = "april2026",
    ["bunny ears release month"] = "april",
    ["bunny ears release year"] = "2026",
    ["bunny ears trait"] = "bunnyears",
    ["bunny ears trait date"] = "april2026",
    ["bunny ears trait month"] = "april",
    ["bunny ears trait release"] = "april2026",
    ["bunny ears trait release date"] = "april2026",
    ["bunny ears trait release month"] = "april",
    ["bunny ears trait release year"] = "2026",
    ["bunny ears trait year"] = "2026",
    ["bunny ears year"] = "2026",
    ["bunnyears"] = "bunnyears",
    ["burger"] = "burger",
    ["burrito bandito"] = "burritobandito",
    ["burrito bat"] = "burritobat",
    ["burritobandito"] = "burritobandito",
    ["burritobat"] = "burritobat",
    ["candini"] = "candinifluffini",
    ["candinifluffini"] = "candinifluffini",
    ["candy"] = "candy",
    ["candy mutation"] = "candy",
    ["candy mutation date"] = "july2025",
    ["candy mutation day"] = "5",
    ["candy mutation month"] = "july",
    ["candy mutation release"] = "july2025",
    ["candy mutation release date"] = "july2025",
    ["candy mutation release day"] = "5",
    ["candy mutation release month"] = "july",
    ["candy mutation release year"] = "2025",
    ["candy mutation year"] = "2025",
    ["cannelloni"] = "dragoncannelloni",
    ["capi taco"] = "capitaco",
    ["capitaco"] = "capitaco",
    ["capitano"] = "capitanomoby",
    ["capitano moby color"] = "blue",
    ["capitanomoby"] = "blue",
    ["car color"] = "red",
    ["carapace"] = "signorecarapace",
    ["cat name"] = "nova",
    ["cats name"] = "nova",
    ["caveisland"] = "caveisland",
    ["celestial"] = "celestialpegasus",
    ["celestial pegasus"] = "celestialpegasus",
    ["celestial pegasus color"] = "purple",
    ["celestialpegasus"] = "celestialpegasus",
    ["cerberus"] = "red",
    ["cheapest"] = "noobinipizzanini",
    ["cheapest brainrot"] = "noobinipizzanini",
    ["cheapest in game"] = "noobinipizzanini",
    ["cheapest taco merchant"] = "burritobat",
    ["chihuanini"] = "chihuaninitaconini",
    ["chihuanini taconini"] = "chihuaninitaconini",
    ["chihuaninitaconini"] = "chihuaninitaconini",
    ["chili"] = "chillinchili",
    ["chillin chili"] = "chillinchili",
    ["chillinchili"] = "chillinchili",
    ["chipso"] = "chipsoandqueso",
    ["chipso and queso"] = "chipsoandqueso",
    ["chipso and queso date"] = "october2025",
    ["chipso and queso day"] = "21",
    ["chipso and queso month"] = "october",
    ["chipso and queso release"] = "october2025",
    ["chipso and queso release date"] = "october2025",
    ["chipso and queso release day"] = "21",
    ["chipso and queso release month"] = "october",
    ["chipso and queso release year"] = "2025",
    ["chipso and queso year"] = "2025",
    ["chipso date"] = "october2025",
    ["chipso day"] = "21",
    ["chipso month"] = "october",
    ["chipso queso"] = "chipsoandqueso",
    ["chipso queso date"] = "october2025",
    ["chipso queso day"] = "21",
    ["chipso queso month"] = "october",
    ["chipso queso release"] = "october2025",
    ["chipso queso release date"] = "october2025",
    ["chipso queso release day"] = "21",
    ["chipso queso release month"] = "october",
    ["chipso queso release year"] = "2025",
    ["chipso queso year"] = "2025",
    ["chipso release"] = "october2025",
    ["chipso release date"] = "october2025",
    ["chipso release day"] = "21",
    ["chipso release month"] = "october",
    ["chipso release year"] = "2025",
    ["chipso year"] = "2025",
    ["chipsoandqueso"] = "chipsoandqueso",
    ["chocolate"] = "chocolate",
    ["chocolate trait"] = "chocolate",
    ["chocolate trait date"] = "february2026",
    ["chocolate trait month"] = "february",
    ["chocolate trait release"] = "february2026",
    ["chocolate trait release date"] = "february2026",
    ["chocolate trait release month"] = "february",
    ["chocolate trait release year"] = "2026",
    ["chocolate trait year"] = "2026",
    ["co founder"] = "dosmall",
    ["cofounder"] = "dosmall",
    ["color"] = "blue",
    ["color of antonio"] = "green",
    ["color of arcadragon"] = "red",
    ["color of capitano moby"] = "blue",
    ["color of celestial pegasus"] = "purple",
    ["color of digi narwhal"] = "blue",
    ["color of draculino"] = "black",
    ["color of dragon aquanini"] = "blue",
    ["color of dragon cannelloni"] = "yellow",
    ["color of dragon gingerini"] = "brown",
    ["color of elefanto frigo"] = "gray",
    ["color of garama and madundung"] = "gray",
    ["color of griffin"] = "white",
    ["color of headless horseman"] = "black",
    ["color of hydra bunny"] = "white",
    ["color of hydra dragon cannelloni"] = "yellow",
    ["color of hydra serpent"] = "green",
    ["color of john pork"] = "pink",
    ["color of kraken"] = "red",
    ["color of love love bear"] = "red",
    ["color of meowl"] = "white",
    ["color of my avatar"] = "red",
    ["color of my body skin"] = "yellow",
    ["color of my car"] = "red",
    ["color of my pants"] = "red",
    ["color of my roblox avatar"] = "red",
    ["color of my roblox skin"] = "yellow",
    ["color of my shirt"] = "red",
    ["color of my skin"] = "yellow",
    ["color of new best brainrot in ltm"] = "black",
    ["color of new brainrot"] = "black",
    ["color of new op brainrot"] = "black",
    ["color of orchidox"] = "purple",
    ["color of pancake and syrup"] = "orange",
    ["color of pig"] = "pink",
    ["color of sammy avatar"] = "red",
    ["color of sammy avatar or my color of my avatar"] = "red",
    ["color of sammy roblox avatar"] = "red",
    ["color of sammys avatar"] = "red",
    ["color of sammys roblox avatar"] = "red",
    ["color of signore carapace"] = "white",
    ["color of signore carapace suit"] = "blue",
    ["color of skibidi toilet"] = "white",
    ["color of spyder elephant"] = "gray",
    ["color of strawberry elephant"] = "red",
    ["color of the new best brainrot in ltm"] = "black",
    ["color of the new brainrot"] = "black",
    ["color of the new op brainrot"] = "black",
    ["color of toilet"] = "white",
    ["color suit of signore carapace"] = "blue",
    ["colour of spyder elephant"] = "gray",
    ["comet ritual"] = "comet",
    ["comet struck"] = "cometstruck",
    ["comet struck date"] = "june2025",
    ["comet struck day"] = "28",
    ["comet struck month"] = "june",
    ["comet struck release"] = "june2025",
    ["comet struck release date"] = "june2025",
    ["comet struck release day"] = "28",
    ["comet struck release month"] = "june",
    ["comet struck release year"] = "2025",
    ["comet struck trait"] = "cometstruck",
    ["comet struck trait date"] = "june2025",
    ["comet struck trait day"] = "28",
    ["comet struck trait month"] = "june",
    ["comet struck trait release"] = "june2025",
    ["comet struck trait release date"] = "june2025",
    ["comet struck trait release day"] = "28",
    ["comet struck trait release month"] = "june",
    ["comet struck trait release year"] = "2025",
    ["comet struck trait year"] = "2025",
    ["comet struck year"] = "2025",
    ["cometstruck"] = "cometstruck",
    ["coming fuse machine"] = "hauntedfuse",
    ["coming in halloween"] = "hauntedfuse",
    ["competitive game"] = "valorant",
    ["competitive player"] = "valorant",
    ["competitive player at"] = "valorant",
    ["competitive player at valorant"] = "valorant",
    ["competitive player valorant"] = "valorant",
    ["competitive valorant"] = "valorant",
    ["competitive valorant player"] = "valorant",
    ["concert"] = "concert",
    ["concert trait"] = "concert",
    ["concert trait date"] = "january2026",
    ["concert trait day"] = "17",
    ["concert trait month"] = "january",
    ["concert trait release"] = "january2026",
    ["concert trait release date"] = "january2026",
    ["concert trait release day"] = "17",
    ["concert trait release month"] = "january",
    ["concert trait release year"] = "2026",
    ["concert trait year"] = "2026",
    ["corn corn corn"] = "corncorncornsahur",
    ["corn corn corn sahur"] = "corncorncornsahur",
    ["corn sahur"] = "corncorncornsahur",
    ["corncorncornsahur"] = "corncorncornsahur",
    ["count of 1 of 1 brainrots"] = "155",
    ["count of 1 of 1s"] = "155",
    ["country"] = "usa",
    ["crab rave"] = "crabrave",
    ["crab rave date"] = "june2025",
    ["crab rave month"] = "june",
    ["crab rave release"] = "june2025",
    ["crab rave release date"] = "june2025",
    ["crab rave release month"] = "june",
    ["crab rave release year"] = "2025",
    ["crab rave trait"] = "crabrave",
    ["crab rave trait date"] = "june2025",
    ["crab rave trait month"] = "june",
    ["crab rave trait release"] = "june2025",
    ["crab rave trait release date"] = "june2025",
    ["crab rave trait release month"] = "june",
    ["crab rave trait release year"] = "2025",
    ["crab rave trait year"] = "2025",
    ["crab rave year"] = "2025",
    ["crabrave"] = "crabrave",
    ["craft"] = "september2025",
    ["craft date"] = "september2025",
    ["craft day"] = "6",
    ["craft machine"] = "september2025",
    ["craft machine date"] = "september2025",
    ["craft machine day"] = "6",
    ["craft machine month"] = "september",
    ["craft machine release"] = "september2025",
    ["craft machine release date"] = "september2025",
    ["craft machine release day"] = "6",
    ["craft machine release month"] = "september",
    ["craft machine release year"] = "2025",
    ["craft machine year"] = "2025",
    ["craft month"] = "september",
    ["craft release"] = "september2025",
    ["craft release date"] = "september2025",
    ["craft release day"] = "6",
    ["craft release month"] = "september",
    ["craft release year"] = "2025",
    ["craft year"] = "2025",
    ["crocidilo penisini"] = "crocidilopenisini",
    ["crocidilopenisini"] = "crocidilopenisini",
    ["crocodilo penisini"] = "crocidilopenisini",
    ["crocodilopenisini"] = "crocidilopenisini",
    ["crystal"] = "crystal",
    ["crystal mutation"] = "crystal",
    ["crystal mutation date"] = "july2026",
    ["crystal mutation day"] = "25",
    ["crystal mutation month"] = "july",
    ["crystal mutation release"] = "july2026",
    ["crystal mutation release date"] = "july2026",
    ["crystal mutation release day"] = "25",
    ["crystal mutation release month"] = "july",
    ["crystal mutation release year"] = "2026",
    ["crystal mutation year"] = "2026",
    ["crystal strawberry elephant exist"] = "1",
    ["crystal strawberry elephant exist count"] = "1",
    ["crystal strawberry elephants exist"] = "1",
    ["cucaracha"] = "lacucaracha",
    ["cupid fuse"] = "february2026",
    ["cupid fuse date"] = "february2026",
    ["cupid fuse day"] = "7",
    ["cupid fuse month"] = "february",
    ["cupid fuse release"] = "february2026",
    ["cupid fuse release date"] = "february2026",
    ["cupid fuse release day"] = "7",
    ["cupid fuse release month"] = "february",
    ["cupid fuse release year"] = "2026",
    ["cupid fuse year"] = "2026",
    ["cupid machine"] = "february2026",
    ["cupid machine date"] = "february2026",
    ["cupid machine day"] = "7",
    ["cupid machine month"] = "february",
    ["cupid machine release"] = "february2026",
    ["cupid machine release date"] = "february2026",
    ["cupid machine release day"] = "7",
    ["cupid machine release month"] = "february",
    ["cupid machine release year"] = "2026",
    ["cupid machine year"] = "2026",
    ["current fuse"] = "rainbowfuse",
    ["current fuse date"] = "june2025",
    ["current fuse day"] = "21",
    ["current fuse month"] = "june",
    ["current fuse release"] = "june2025",
    ["current fuse release date"] = "june2025",
    ["current fuse release day"] = "21",
    ["current fuse release month"] = "june",
    ["current fuse release year"] = "2025",
    ["current fuse year"] = "2025",
    ["current ritual"] = "money",
    ["current season"] = "autumn",
    ["cursed"] = "cursed",
    ["cursed date"] = "january2026",
    ["cursed day"] = "3",
    ["cursed month"] = "january",
    ["cursed mutation"] = "cursed",
    ["cursed mutation date"] = "january2026",
    ["cursed mutation day"] = "3",
    ["cursed mutation month"] = "january",
    ["cursed mutation release"] = "january2026",
    ["cursed mutation release date"] = "january2026",
    ["cursed mutation release day"] = "3",
    ["cursed mutation release month"] = "january",
    ["cursed mutation release year"] = "2026",
    ["cursed mutation year"] = "2026",
    ["cursed release"] = "january2026",
    ["cursed release date"] = "january2026",
    ["cursed release day"] = "3",
    ["cursed release month"] = "january",
    ["cursed release year"] = "2026",
    ["cursed year"] = "2026",
    ["cyber"] = "cyber",
    ["cyber admin"] = "april2026",
    ["cyber admin date"] = "april2026",
    ["cyber admin day"] = "25",
    ["cyber admin machine"] = "april2026",
    ["cyber admin machine date"] = "april2026",
    ["cyber admin machine day"] = "25",
    ["cyber admin machine month"] = "april",
    ["cyber admin machine release"] = "april2026",
    ["cyber admin machine release date"] = "april2026",
    ["cyber admin machine release day"] = "25",
    ["cyber admin machine release month"] = "april",
    ["cyber admin machine release year"] = "2026",
    ["cyber admin machine year"] = "2026",
    ["cyber admin month"] = "april",
    ["cyber admin release"] = "april2026",
    ["cyber admin release date"] = "april2026",
    ["cyber admin release day"] = "25",
    ["cyber admin release month"] = "april",
    ["cyber admin release year"] = "2026",
    ["cyber admin year"] = "2026",
    ["cyber craft"] = "cybercraft",
    ["cyber craft date"] = "april2026",
    ["cyber craft day"] = "18",
    ["cyber craft machine"] = "cybercraft",
    ["cyber craft machine date"] = "april2026",
    ["cyber craft machine day"] = "18",
    ["cyber craft machine month"] = "april",
    ["cyber craft machine release"] = "april2026",
    ["cyber craft machine release date"] = "april2026",
    ["cyber craft machine release day"] = "18",
    ["cyber craft machine release month"] = "april",
    ["cyber craft machine release year"] = "2026",
    ["cyber craft machine year"] = "2026",
    ["cyber craft month"] = "april",
    ["cyber craft release"] = "april2026",
    ["cyber craft release date"] = "april2026",
    ["cyber craft release day"] = "18",
    ["cyber craft release month"] = "april",
    ["cyber craft release year"] = "2026",
    ["cyber craft year"] = "2026",
    ["cyber date"] = "april2026",
    ["cyber day"] = "18",
    ["cyber month"] = "april",
    ["cyber mutation"] = "cyber",
    ["cyber mutation date"] = "april2026",
    ["cyber mutation day"] = "18",
    ["cyber mutation for meowl"] = "cyber",
    ["cyber mutation month"] = "april",
    ["cyber mutation release"] = "april2026",
    ["cyber mutation release date"] = "april2026",
    ["cyber mutation release day"] = "18",
    ["cyber mutation release month"] = "april",
    ["cyber mutation release year"] = "2026",
    ["cyber mutation year"] = "2026",
    ["cyber on meowl"] = "cyber",
    ["cyber release"] = "april2026",
    ["cyber release date"] = "april2026",
    ["cyber release day"] = "18",
    ["cyber release month"] = "april",
    ["cyber release year"] = "2026",
    ["cyber year"] = "2026",
    ["cybercraft"] = "cybercraft",
    ["cybercraft date"] = "april2026",
    ["cybercraft day"] = "18",
    ["cybercraft month"] = "april",
    ["cybercraft release"] = "april2026",
    ["cybercraft release date"] = "april2026",
    ["cybercraft release day"] = "18",
    ["cybercraft release month"] = "april",
    ["cybercraft release year"] = "2026",
    ["cybercraft year"] = "2026",
    ["date when strawberry elephant released"] = "august2025",
    ["day birthday"] = "24",
    ["day born"] = "24",
    ["day headless horseman"] = "1",
    ["day john pork"] = "1",
    ["day meowl"] = "1",
    ["day skibidi toilet"] = "1",
    ["day spyder elephant"] = "1",
    ["day strawberry elephant"] = "1",
    ["day when headless horseman released"] = "1",
    ["day when john pork released"] = "1",
    ["day when meowl released"] = "1",
    ["day when skibidi toilet released"] = "1",
    ["day when spyder elephant released"] = "1",
    ["day when strawberry elephant released"] = "1",
    ["deleted brainrot"] = "tungtungtungsahur",
    ["deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["diamond strawberry elephant exist"] = "263",
    ["diamond strawberry elephant exist count"] = "263",
    ["diamond strawberry elephants exist"] = "263",
    ["digi narwhal color"] = "blue",
    ["diginarwhal"] = "blue",
    ["disco"] = "disco",
    ["divine"] = "divine",
    ["divine admin"] = "february2026",
    ["divine admin date"] = "february2026",
    ["divine admin day"] = "28",
    ["divine admin machine"] = "february2026",
    ["divine admin machine date"] = "february2026",
    ["divine admin machine day"] = "28",
    ["divine admin machine month"] = "february",
    ["divine admin machine release"] = "february2026",
    ["divine admin machine release date"] = "february2026",
    ["divine admin machine release day"] = "28",
    ["divine admin machine release month"] = "february",
    ["divine admin machine release year"] = "2026",
    ["divine admin machine year"] = "2026",
    ["divine admin month"] = "february",
    ["divine admin release"] = "february2026",
    ["divine admin release date"] = "february2026",
    ["divine admin release day"] = "28",
    ["divine admin release month"] = "february",
    ["divine admin release year"] = "2026",
    ["divine admin year"] = "2026",
    ["divine fuse"] = "divinefuse",
    ["divine fuse date"] = "march2026",
    ["divine fuse day"] = "7",
    ["divine fuse machine"] = "divinefuse",
    ["divine fuse machine date"] = "march2026",
    ["divine fuse machine day"] = "7",
    ["divine fuse machine month"] = "march",
    ["divine fuse machine release"] = "march2026",
    ["divine fuse machine release date"] = "march2026",
    ["divine fuse machine release day"] = "7",
    ["divine fuse machine release month"] = "march",
    ["divine fuse machine release year"] = "2026",
    ["divine fuse machine year"] = "2026",
    ["divine fuse month"] = "march",
    ["divine fuse release"] = "march2026",
    ["divine fuse release date"] = "march2026",
    ["divine fuse release day"] = "7",
    ["divine fuse release month"] = "march",
    ["divine fuse release year"] = "2026",
    ["divine fuse year"] = "2026",
    ["divine halo trait"] = "halo",
    ["divine halo trait date"] = "february2026",
    ["divine halo trait month"] = "february",
    ["divine halo trait release"] = "february2026",
    ["divine halo trait release date"] = "february2026",
    ["divine halo trait release month"] = "february",
    ["divine halo trait release year"] = "2026",
    ["divine halo trait year"] = "2026",
    ["divine mutation"] = "divine",
    ["divine mutation date"] = "february2026",
    ["divine mutation day"] = "21",
    ["divine mutation month"] = "february",
    ["divine mutation release"] = "february2026",
    ["divine mutation release date"] = "february2026",
    ["divine mutation release day"] = "21",
    ["divine mutation release month"] = "february",
    ["divine mutation release year"] = "2026",
    ["divine mutation year"] = "2026",
    ["divinefuse"] = "divinefuse",
    ["dog"] = "rocky",
    ["dog name"] = "rocky",
    ["dogs name"] = "rocky",
    ["draculino"] = "draculino",
    ["draculino color"] = "black",
    ["draculino island"] = "caveisland",
    ["dragon"] = "dragoncannelloni",
    ["dragon aquanini color"] = "blue",
    ["dragon cannelloni color"] = "yellow",
    ["dragon cannelloni egg"] = "dragonegg",
    ["dragon gingerini color"] = "brown",
    ["dragonaquanini"] = "blue",
    ["dragoncannelloni"] = "dragoncannelloni",
    ["dragonegg"] = "dragonegg",
    ["dragonfrutini"] = "torrtuginnidragonfrutini",
    ["dragongingerini"] = "brown",
    ["duels"] = "january2026",
    ["duels date"] = "january2026",
    ["duels day"] = "10",
    ["duels machine"] = "january2026",
    ["duels machine date"] = "january2026",
    ["duels machine day"] = "10",
    ["duels machine month"] = "january",
    ["duels machine release"] = "january2026",
    ["duels machine release date"] = "january2026",
    ["duels machine release day"] = "10",
    ["duels machine release month"] = "january",
    ["duels machine release year"] = "2026",
    ["duels machine year"] = "2026",
    ["duels month"] = "january",
    ["duels release"] = "january2026",
    ["duels release date"] = "january2026",
    ["duels release day"] = "10",
    ["duels release month"] = "january",
    ["duels release year"] = "2026",
    ["duels update"] = "january2026",
    ["duels update date"] = "january2026",
    ["duels update day"] = "10",
    ["duels update month"] = "january",
    ["duels update release"] = "january2026",
    ["duels update release date"] = "january2026",
    ["duels update release day"] = "10",
    ["duels update release month"] = "january",
    ["duels update release year"] = "2026",
    ["duels update year"] = "2026",
    ["duels year"] = "2026",
    ["easter"] = "easter",
    ["egg for dragon cannelloni"] = "dragonegg",
    ["egg incubator"] = "april2026",
    ["egg incubator date"] = "april2026",
    ["egg incubator day"] = "4",
    ["egg incubator month"] = "april",
    ["egg incubator release"] = "april2026",
    ["egg incubator release date"] = "april2026",
    ["egg incubator release day"] = "4",
    ["egg incubator release month"] = "april",
    ["egg incubator release year"] = "2026",
    ["egg incubator year"] = "2026",
    ["egg trait incubator"] = "april2026",
    ["egg trait incubator date"] = "april2026",
    ["egg trait incubator day"] = "4",
    ["egg trait incubator month"] = "april",
    ["egg trait incubator release"] = "april2026",
    ["egg trait incubator release date"] = "april2026",
    ["egg trait incubator release day"] = "4",
    ["egg trait incubator release month"] = "april",
    ["egg trait incubator release year"] = "2026",
    ["egg trait incubator year"] = "2026",
    ["eggcity"] = "eggcity",
    ["eid"] = "eid",
    ["elefanto"] = "elefantofrigo",
    ["elefanto frigo color"] = "gray",
    ["elefantofrigo"] = "gray",
    ["emperor"] = "emperor",
    ["enemy"] = "jandel",
    ["escapetsunami"] = "escapetsunami",
    ["esok sekolah"] = "esoksekolah",
    ["esoksekolah"] = "esoksekolah",
    ["event from money ritual"] = "moneymoneypuggy",
    ["event from new ritual"] = "moneymoneypuggy",
    ["event from the money ritual"] = "moneymoneypuggy",
    ["event money"] = "moneymoneypuggy",
    ["event puggy"] = "moneymoneypuggy",
    ["exist count of strawberry elephant"] = "2348",
    ["exist count of strawberry elephants"] = "2348",
    ["expensive"] = "spyderelephant",
    ["expensive brainrot"] = "spyderelephant",
    ["explosive"] = "explosive",
    ["extinct"] = "extinct",
    ["extinct event trait"] = "extinct",
    ["extinct event trait date"] = "september2025",
    ["extinct event trait day"] = "13",
    ["extinct event trait month"] = "september",
    ["extinct event trait release"] = "september2025",
    ["extinct event trait release date"] = "september2025",
    ["extinct event trait release day"] = "13",
    ["extinct event trait release month"] = "september",
    ["extinct event trait release year"] = "2025",
    ["extinct event trait year"] = "2025",
    ["extinct trait"] = "extinct",
    ["extinct trait date"] = "september2025",
    ["extinct trait day"] = "13",
    ["extinct trait month"] = "september",
    ["extinct trait release"] = "september2025",
    ["extinct trait release date"] = "september2025",
    ["extinct trait release day"] = "13",
    ["extinct trait release month"] = "september",
    ["extinct trait release year"] = "2025",
    ["extinct trait year"] = "2025",
    ["fat sammy"] = "fatsammy",
    ["fat sammy date"] = "august2025",
    ["fat sammy day"] = "12",
    ["fat sammy month"] = "august",
    ["fat sammy npc"] = "fatsammy",
    ["fat sammy npc date"] = "august2025",
    ["fat sammy npc day"] = "12",
    ["fat sammy npc month"] = "august",
    ["fat sammy npc release"] = "august2025",
    ["fat sammy npc release date"] = "august2025",
    ["fat sammy npc release day"] = "12",
    ["fat sammy npc release month"] = "august",
    ["fat sammy npc release year"] = "2025",
    ["fat sammy npc year"] = "2025",
    ["fat sammy release"] = "august2025",
    ["fat sammy release date"] = "august2025",
    ["fat sammy release day"] = "12",
    ["fat sammy release month"] = "august",
    ["fat sammy release year"] = "2025",
    ["fat sammy year"] = "2025",
    ["fatsammy"] = "fatsammy",
    ["fav brainrot"] = "meowl",
    ["fav color"] = "blue",
    ["fav food"] = "taco",
    ["fav game"] = "fortnite",
    ["fav mutation"] = "galaxy",
    ["fav mutation date"] = "august2025",
    ["fav mutation day"] = "23",
    ["fav mutation month"] = "august",
    ["fav mutation of sammy"] = "galaxy",
    ["fav mutation release"] = "august2025",
    ["fav mutation release date"] = "august2025",
    ["fav mutation release day"] = "23",
    ["fav mutation release month"] = "august",
    ["fav mutation release year"] = "2025",
    ["fav mutation year"] = "2025",
    ["fav number"] = "67",
    ["fav number of sammy"] = "67",
    ["fav phone"] = "iphone",
    ["favorite artist"] = "drake",
    ["favorite brainrot"] = "meowl",
    ["favorite color"] = "blue",
    ["favorite food"] = "taco",
    ["favorite fortnite"] = "robabankobby",
    ["favorite game"] = "fortnite",
    ["favorite mutation"] = "galaxy",
    ["favorite mutation date"] = "august2025",
    ["favorite mutation day"] = "23",
    ["favorite mutation month"] = "august",
    ["favorite mutation of sammy"] = "galaxy",
    ["favorite mutation release"] = "august2025",
    ["favorite mutation release date"] = "august2025",
    ["favorite mutation release day"] = "23",
    ["favorite mutation release month"] = "august",
    ["favorite mutation release year"] = "2025",
    ["favorite mutation year"] = "2025",
    ["favorite number"] = "67",
    ["favorite number of sammy"] = "67",
    ["favorite phone"] = "iphone",
    ["favorite singer"] = "drake",
    ["favourite artist"] = "drake",
    ["favourite brainrot"] = "meowl",
    ["favourite color"] = "blue",
    ["favourite food"] = "taco",
    ["favourite fortnite"] = "robabankobby",
    ["favourite game"] = "fortnite",
    ["favourite mutation"] = "galaxy",
    ["favourite mutation date"] = "august2025",
    ["favourite mutation day"] = "23",
    ["favourite mutation month"] = "august",
    ["favourite mutation of sammy"] = "galaxy",
    ["favourite mutation release"] = "august2025",
    ["favourite mutation release date"] = "august2025",
    ["favourite mutation release day"] = "23",
    ["favourite mutation release month"] = "august",
    ["favourite mutation release year"] = "2025",
    ["favourite mutation year"] = "2025",
    ["favourite number"] = "67",
    ["favourite number of sammy"] = "67",
    ["favourite phone"] = "iphone",
    ["favourite singer"] = "drake",
    ["fifth fuse"] = "summerfuse",
    ["fifth fuse date"] = "may2026",
    ["fifth fuse day"] = "23",
    ["fifth fuse machine"] = "summerfuse",
    ["fifth fuse machine date"] = "may2026",
    ["fifth fuse machine day"] = "23",
    ["fifth fuse machine month"] = "may",
    ["fifth fuse machine release"] = "may2026",
    ["fifth fuse machine release date"] = "may2026",
    ["fifth fuse machine release day"] = "23",
    ["fifth fuse machine release month"] = "may",
    ["fifth fuse machine release year"] = "2026",
    ["fifth fuse machine year"] = "2026",
    ["fifth fuse month"] = "may",
    ["fifth fuse release"] = "may2026",
    ["fifth fuse release date"] = "may2026",
    ["fifth fuse release day"] = "23",
    ["fifth fuse release month"] = "may",
    ["fifth fuse release year"] = "2026",
    ["fifth fuse year"] = "2026",
    ["fifth og"] = "johnpork",
    ["fifth og brainrot"] = "johnpork",
    ["fire"] = "fire",
    ["fire trait"] = "fire",
    ["fire trait date"] = "june2025",
    ["fire trait month"] = "june",
    ["fire trait release"] = "june2025",
    ["fire trait release date"] = "june2025",
    ["fire trait release month"] = "june",
    ["fire trait release year"] = "2025",
    ["fire trait year"] = "2025",
    ["firework"] = "firework",
    ["firework trait"] = "firework",
    ["firework trait date"] = "july2025",
    ["firework trait day"] = "4",
    ["firework trait month"] = "july",
    ["firework trait release"] = "july2025",
    ["firework trait release date"] = "july2025",
    ["firework trait release day"] = "4",
    ["firework trait release month"] = "july",
    ["firework trait release year"] = "2025",
    ["firework trait year"] = "2025",
    ["fireworks"] = "fireworks",
    ["first bee"] = "beeloco",
    ["first bee brainrot"] = "beeloco",
    ["first bee brainrot in game"] = "beeloco",
    ["first bee brainrot in sab"] = "beeloco",
    ["first bee brainrot in the"] = "beeloco",
    ["first bee brainrot in the game"] = "beeloco",
    ["first bee in game"] = "beeloco",
    ["first bee in sab"] = "beeloco",
    ["first bee in the game"] = "beeloco",
    ["first bee lucky"] = "beeloco",
    ["first bee lucky block"] = "beeloco",
    ["first bee lucky block brainrot"] = "beeloco",
    ["first bee shop"] = "beeloco",
    ["first bee shop brainrot"] = "beeloco",
    ["first bee update"] = "beeloco",
    ["first bee update brainrot"] = "beeloco",
    ["first brainrot"] = "noobinipizzanini",
    ["first brainrot god"] = "tralalerotralala",
    ["first brainrot that got removed"] = "tungtungtungsahur",
    ["first brainrot that was reworked"] = "sammynispyderini",
    ["first craft"] = "september2025",
    ["first craft date"] = "september2025",
    ["first craft day"] = "6",
    ["first craft machine"] = "september2025",
    ["first craft machine date"] = "september2025",
    ["first craft machine day"] = "6",
    ["first craft machine month"] = "september",
    ["first craft machine release"] = "september2025",
    ["first craft machine release date"] = "september2025",
    ["first craft machine release day"] = "6",
    ["first craft machine release month"] = "september",
    ["first craft machine release year"] = "2025",
    ["first craft machine year"] = "2025",
    ["first craft month"] = "september",
    ["first craft release"] = "september2025",
    ["first craft release date"] = "september2025",
    ["first craft release day"] = "6",
    ["first craft release month"] = "september",
    ["first craft release year"] = "2025",
    ["first craft year"] = "2025",
    ["first fuse"] = "lafusemachine",
    ["first fuse date"] = "august2025",
    ["first fuse day"] = "1",
    ["first fuse machine"] = "lafusemachine",
    ["first fuse machine date"] = "august2025",
    ["first fuse machine day"] = "1",
    ["first fuse machine month"] = "august",
    ["first fuse machine release"] = "august2025",
    ["first fuse machine release date"] = "august2025",
    ["first fuse machine release day"] = "1",
    ["first fuse machine release month"] = "august",
    ["first fuse machine release year"] = "2025",
    ["first fuse machine year"] = "2025",
    ["first fuse month"] = "august",
    ["first fuse release"] = "august2025",
    ["first fuse release date"] = "august2025",
    ["first fuse release day"] = "1",
    ["first fuse release month"] = "august",
    ["first fuse release year"] = "2025",
    ["first fuse year"] = "2025",
    ["first game"] = "crabgame",
    ["first game played"] = "crabgame",
    ["first gear"] = "bat",
    ["first god"] = "tralalerotralala",
    ["first item"] = "bat",
    ["first lucky block"] = "july2025",
    ["first lucky block date"] = "july2025",
    ["first lucky block day"] = "12",
    ["first lucky block month"] = "july",
    ["first lucky block release"] = "july2025",
    ["first lucky block release date"] = "july2025",
    ["first lucky block release day"] = "12",
    ["first lucky block release month"] = "july",
    ["first lucky block release year"] = "2025",
    ["first lucky block year"] = "2025",
    ["first machine"] = "rainbowmachine",
    ["first machine added"] = "rainbowmachine",
    ["first machine added date"] = "june2025",
    ["first machine added day"] = "21",
    ["first machine added month"] = "june",
    ["first machine added release"] = "june2025",
    ["first machine added release date"] = "june2025",
    ["first machine added release day"] = "21",
    ["first machine added release month"] = "june",
    ["first machine added release year"] = "2025",
    ["first machine added to sab"] = "rainbowmachine",
    ["first machine added to sab date"] = "june2025",
    ["first machine added to sab day"] = "21",
    ["first machine added to sab month"] = "june",
    ["first machine added to sab release"] = "june2025",
    ["first machine added to sab release date"] = "june2025",
    ["first machine added to sab release day"] = "21",
    ["first machine added to sab release month"] = "june",
    ["first machine added to sab release year"] = "2025",
    ["first machine added to sab year"] = "2025",
    ["first machine added to the game"] = "rainbowmachine",
    ["first machine added to the game date"] = "june2025",
    ["first machine added to the game day"] = "21",
    ["first machine added to the game month"] = "june",
    ["first machine added to the game release"] = "june2025",
    ["first machine added to the game release date"] = "june2025",
    ["first machine added to the game release day"] = "21",
    ["first machine added to the game release month"] = "june",
    ["first machine added to the game release year"] = "2025",
    ["first machine added to the game year"] = "2025",
    ["first machine added year"] = "2025",
    ["first machine date"] = "june2025",
    ["first machine day"] = "21",
    ["first machine game"] = "rainbowmachine",
    ["first machine in game"] = "rainbowmachine",
    ["first machine in game date"] = "june2025",
    ["first machine in game day"] = "21",
    ["first machine in game month"] = "june",
    ["first machine in game release"] = "june2025",
    ["first machine in game release date"] = "june2025",
    ["first machine in game release day"] = "21",
    ["first machine in game release month"] = "june",
    ["first machine in game release year"] = "2025",
    ["first machine in game year"] = "2025",
    ["first machine in sab"] = "rainbowmachine",
    ["first machine in sab date"] = "june2025",
    ["first machine in sab day"] = "21",
    ["first machine in sab month"] = "june",
    ["first machine in sab release"] = "june2025",
    ["first machine in sab release date"] = "june2025",
    ["first machine in sab release day"] = "21",
    ["first machine in sab release month"] = "june",
    ["first machine in sab release year"] = "2025",
    ["first machine in sab year"] = "2025",
    ["first machine in the game"] = "rainbowmachine",
    ["first machine in the game date"] = "june2025",
    ["first machine in the game day"] = "21",
    ["first machine in the game month"] = "june",
    ["first machine in the game release"] = "june2025",
    ["first machine in the game release date"] = "june2025",
    ["first machine in the game release day"] = "21",
    ["first machine in the game release month"] = "june",
    ["first machine in the game release year"] = "2025",
    ["first machine in the game year"] = "2025",
    ["first machine month"] = "june",
    ["first machine release"] = "june2025",
    ["first machine release date"] = "june2025",
    ["first machine release day"] = "21",
    ["first machine release month"] = "june",
    ["first machine release year"] = "2025",
    ["first machine sab"] = "rainbowmachine",
    ["first machine year"] = "2025",
    ["first name of first og"] = "strawberryelephant",
    ["first name og"] = "strawberryelephant",
    ["first og"] = "strawberryelephant",
    ["first og brainrot"] = "strawberryelephant",
    ["first og brainrot in game"] = "strawberryelephant",
    ["first og brainrot in the game"] = "strawberryelephant",
    ["first og brainrot name"] = "strawberryelephant",
    ["first og in game"] = "strawberryelephant",
    ["first og in the game"] = "strawberryelephant",
    ["first og name"] = "strawberryelephant",
    ["first removed brainrot"] = "tungtungtungsahur",
    ["first reworked brainrot"] = "sammynispyderini",
    ["first ritual"] = "comet",
    ["first secret"] = "lavaccasaturnosaturnita",
    ["first secret brainrot"] = "lavaccasaturnosaturnita",
    ["first secret in sab"] = "lavaccasaturnosaturnita",
    ["first secret in sub"] = "lavaccasaturnosaturnita",
    ["first secret in the game"] = "lavaccasaturnosaturnita",
    ["first secret in the game brainrot"] = "lavaccasaturnosaturnita",
    ["first secret sab"] = "lavaccasaturnosaturnita",
    ["first snake"] = "hydraserpent",
    ["first snake added"] = "hydraserpent",
    ["first snake brainrot"] = "hydraserpent",
    ["first snake brainrot added"] = "hydraserpent",
    ["first snake brainrot ever added"] = "hydraserpent",
    ["first snake brainrot in game"] = "hydraserpent",
    ["first snake brainrot in sab"] = "hydraserpent",
    ["first snake brainrot in the game"] = "hydraserpent",
    ["first snake brainrot that was added"] = "hydraserpent",
    ["first snake brainrot that was ever added"] = "hydraserpent",
    ["first snake ever added"] = "hydraserpent",
    ["first snake in game"] = "hydraserpent",
    ["first snake in sab"] = "hydraserpent",
    ["first snake in the game"] = "hydraserpent",
    ["first snake that was added"] = "hydraserpent",
    ["first snake that was ever added"] = "hydraserpent",
    ["first taco"] = "tipitopitaco",
    ["first taco brainrot"] = "tipitopitaco",
    ["first taco brainrot in the game"] = "tipitopitaco",
    ["first taco in the game"] = "tipitopitaco",
    ["first taco merchant"] = "sammynitruckini",
    ["first taco secret"] = "lacucaracha",
    ["first weapon"] = "bat",
    ["flying b"] = "flyingbee",
    ["flying b gear"] = "flyingbee",
    ["flying bee"] = "flyingbee",
    ["flying bee gear"] = "flyingbee",
    ["flyingbee"] = "flyingbee",
    ["flyingbee gear"] = "flyingbee",
    ["food"] = "food",
    ["fortnite"] = "fortnite",
    ["fortnite obby"] = "robabankobby",
    ["fourth 3 headed"] = "hydraserpent",
    ["fourth 3 headed brainrot"] = "hydraserpent",
    ["fourth 3 headed brainrot added"] = "hydraserpent",
    ["fourth 3 headed brainrot in game"] = "hydraserpent",
    ["fourth 3 headed brainrot in the game"] = "hydraserpent",
    ["fourth best taco merchant"] = "burritobat",
    ["fourth fuse"] = "divinefuse",
    ["fourth fuse date"] = "march2026",
    ["fourth fuse day"] = "7",
    ["fourth fuse machine"] = "divinefuse",
    ["fourth fuse machine date"] = "march2026",
    ["fourth fuse machine day"] = "7",
    ["fourth fuse machine month"] = "march",
    ["fourth fuse machine release"] = "march2026",
    ["fourth fuse machine release date"] = "march2026",
    ["fourth fuse machine release day"] = "7",
    ["fourth fuse machine release month"] = "march",
    ["fourth fuse machine release year"] = "2026",
    ["fourth fuse machine year"] = "2026",
    ["fourth fuse month"] = "march",
    ["fourth fuse release"] = "march2026",
    ["fourth fuse release date"] = "march2026",
    ["fourth fuse release day"] = "7",
    ["fourth fuse release month"] = "march",
    ["fourth fuse release year"] = "2026",
    ["fourth fuse year"] = "2026",
    ["fourth headed"] = "hydraserpent",
    ["fourth og"] = "headlesshorseman",
    ["fourth og brainrot"] = "headlesshorseman",
    ["fourth taco merchant"] = "burritobat",
    ["fourth three headed"] = "hydraserpent",
    ["fourth three headed brainrot"] = "hydraserpent",
    ["fourth three headed brainrot added"] = "hydraserpent",
    ["fourth three headed brainrot in game"] = "hydraserpent",
    ["fourth three headed brainrot in sab"] = "hydraserpent",
    ["fourth three headed brainrot in the game"] = "hydraserpent",
    ["friend food name"] = "steak",
    ["friend that is a youtuber that has food in his name"] = "steak",
    ["friend that is a youtuber that has food in name"] = "steak",
    ["friend that is a youtuber with food"] = "steak",
    ["friend that is a youtuber with food in his name"] = "steak",
    ["friend that is a youtuber with food in name"] = "steak",
    ["friend with food in his name"] = "steak",
    ["friend with food in name"] = "steak",
    ["friend youtuber"] = "steak",
    ["friend youtuber food"] = "steak",
    ["friend youtuber that has food in his name"] = "steak",
    ["friend youtuber with food in his name"] = "steak",
    ["frigo"] = "elefantofrigo",
    ["from what egg can you get dragon cannelloni"] = "dragonegg",
    ["from what egg can you obtain dragon cannelloni"] = "dragonegg",
    ["from what egg you can get dragon cannelloni"] = "dragonegg",
    ["from what egg you can obtain dragon cannelloni"] = "dragonegg",
    ["from what island can you obtain draculino"] = "caveisland",
    ["from what island you can obtain draculino"] = "caveisland",
    ["from which egg can you obtain dragon cannelloni"] = "dragonegg",
    ["full name"] = "sammy",
    ["fuse"] = "lafusemachine",
    ["fuse date"] = "august2025",
    ["fuse day"] = "1",
    ["fuse machine"] = "lafusemachine",
    ["fuse machine coming next"] = "hauntedfuse",
    ["fuse machine date"] = "august2025",
    ["fuse machine day"] = "1",
    ["fuse machine month"] = "august",
    ["fuse machine original"] = "lafusemachine",
    ["fuse machine original date"] = "august2025",
    ["fuse machine original day"] = "1",
    ["fuse machine original month"] = "august",
    ["fuse machine original release"] = "august2025",
    ["fuse machine original release date"] = "august2025",
    ["fuse machine original release day"] = "1",
    ["fuse machine original release month"] = "august",
    ["fuse machine original release year"] = "2025",
    ["fuse machine original year"] = "2025",
    ["fuse machine release"] = "august2025",
    ["fuse machine release date"] = "august2025",
    ["fuse machine release day"] = "1",
    ["fuse machine release month"] = "august",
    ["fuse machine release year"] = "2025",
    ["fuse machine return"] = "january2026",
    ["fuse machine return date"] = "january2026",
    ["fuse machine return day"] = "24",
    ["fuse machine return month"] = "january",
    ["fuse machine return release"] = "january2026",
    ["fuse machine return release date"] = "january2026",
    ["fuse machine return release day"] = "24",
    ["fuse machine return release month"] = "january",
    ["fuse machine return release year"] = "2026",
    ["fuse machine return year"] = "2026",
    ["fuse machine year"] = "2025",
    ["fuse month"] = "august",
    ["fuse release"] = "august2025",
    ["fuse release date"] = "august2025",
    ["fuse release day"] = "1",
    ["fuse release month"] = "august",
    ["fuse release year"] = "2025",
    ["fuse return"] = "january2026",
    ["fuse return date"] = "january2026",
    ["fuse return day"] = "24",
    ["fuse return month"] = "january",
    ["fuse return release"] = "january2026",
    ["fuse return release date"] = "january2026",
    ["fuse return release day"] = "24",
    ["fuse return release month"] = "january",
    ["fuse return release year"] = "2026",
    ["fuse return year"] = "2026",
    ["fuse year"] = "2025",
    ["futbol"] = "futbol",
    ["galactic"] = "galactic",
    ["galaxy"] = "galaxy",
    ["galaxy date"] = "august2025",
    ["galaxy day"] = "23",
    ["galaxy month"] = "august",
    ["galaxy mutation"] = "galaxy",
    ["galaxy mutation date"] = "august2025",
    ["galaxy mutation day"] = "23",
    ["galaxy mutation month"] = "august",
    ["galaxy mutation release"] = "august2025",
    ["galaxy mutation release date"] = "august2025",
    ["galaxy mutation release day"] = "23",
    ["galaxy mutation release month"] = "august",
    ["galaxy mutation release year"] = "2025",
    ["galaxy mutation year"] = "2025",
    ["galaxy release"] = "august2025",
    ["galaxy release date"] = "august2025",
    ["galaxy release day"] = "23",
    ["galaxy release month"] = "august",
    ["galaxy release year"] = "2025",
    ["galaxy year"] = "2025",
    ["game am i a competitive player at"] = "valorant",
    ["game am i competitive at"] = "valorant",
    ["game am i competitive in"] = "valorant",
    ["game am i competitive player at"] = "valorant",
    ["game better than 1 speed keyboard escape"] = "growagarden",
    ["game better than 1speedkeyboardescape"] = "growagarden",
    ["game competitive"] = "valorant",
    ["game created"] = "may2025",
    ["game created date"] = "may2025",
    ["game created day"] = "16",
    ["game created month"] = "may",
    ["game created release"] = "may2025",
    ["game created release date"] = "may2025",
    ["game created release day"] = "16",
    ["game created release month"] = "may",
    ["game created release year"] = "2025",
    ["game created year"] = "2025",
    ["game enjoy"] = "fortnite",
    ["game favorite"] = "fortnite",
    ["game favourite"] = "fortnite",
    ["game hate"] = "growagarden",
    ["game hate most"] = "growagarden",
    ["game hates"] = "growagarden",
    ["game hates most"] = "growagarden",
    ["game i am competitive at"] = "valorant",
    ["game i am competitive player at"] = "valorant",
    ["game i enjoy playing"] = "fortnite",
    ["game i hate"] = "growagarden",
    ["game i hate most"] = "growagarden",
    ["game i hate the most"] = "growagarden",
    ["game i like the most"] = "fortnite",
    ["game i like to play"] = "fortnite",
    ["game i love"] = "fortnite",
    ["game i love the most"] = "fortnite",
    ["game i love to play"] = "fortnite",
    ["game i play competitive"] = "valorant",
    ["game i play competitively"] = "valorant",
    ["game launched"] = "may2025",
    ["game launched date"] = "may2025",
    ["game launched day"] = "16",
    ["game launched month"] = "may",
    ["game launched release"] = "may2025",
    ["game launched release date"] = "may2025",
    ["game launched release day"] = "16",
    ["game launched release month"] = "may",
    ["game launched release year"] = "2025",
    ["game launched year"] = "2025",
    ["game like play"] = "fortnite",
    ["game likes play"] = "fortnite",
    ["game love"] = "fortnite",
    ["game love play"] = "fortnite",
    ["game loves"] = "fortnite",
    ["game loves play"] = "fortnite",
    ["game made"] = "may2025",
    ["game made date"] = "may2025",
    ["game made day"] = "16",
    ["game made month"] = "may",
    ["game made release"] = "may2025",
    ["game made release date"] = "may2025",
    ["game made release day"] = "16",
    ["game made release month"] = "may",
    ["game made release year"] = "2025",
    ["game made year"] = "2025",
    ["game release"] = "may2025",
    ["game release date"] = "may2025",
    ["game release day"] = "16",
    ["game release month"] = "may",
    ["game release release"] = "may2025",
    ["game release release date"] = "may2025",
    ["game release release day"] = "16",
    ["game release release month"] = "may",
    ["game release release year"] = "2025",
    ["game release year"] = "2025",
    ["game released"] = "may2025",
    ["game released date"] = "may2025",
    ["game released day"] = "16",
    ["game released month"] = "may",
    ["game released release"] = "may2025",
    ["game released release date"] = "may2025",
    ["game released release day"] = "16",
    ["game released release month"] = "may",
    ["game released release year"] = "2025",
    ["game released year"] = "2025",
    ["game sammy hates"] = "growagarden",
    ["game sammy hates most"] = "growagarden",
    ["game sammy hates the most"] = "growagarden",
    ["game sammy is competitive player at"] = "valorant",
    ["game sammy likes the most"] = "fortnite",
    ["game sammy likes to play"] = "fortnite",
    ["game sammy loves"] = "fortnite",
    ["game sammy loves the most"] = "fortnite",
    ["game sammy loves to play"] = "fortnite",
    ["game sammy plays competitively"] = "valorant",
    ["game that is better than 1 speed keyboard escape"] = "growagarden",
    ["game that is better than 1 speed keyboard escape is grow a garden"] = "growagarden",
    ["game that is better than 1 speed keyboard escape is growagarden"] = "growagarden",
    ["game that is better than 1speedkeyboardescape"] = "growagarden",
    ["game that is better than 1speedkeyboardescape is growagarden"] = "growagarden",
    ["game that is worse than grow a garden"] = "1speedkeyboardescape",
    ["game that is worse than grow a garden is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["game that is worse than grow a garden is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["game that is worse than growagarden"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["game that is worser than grow a garden is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["game that is worser than growagarden"] = "1speedkeyboardescape",
    ["game worse than grow a garden"] = "1speedkeyboardescape",
    ["game worse than growagarden"] = "1speedkeyboardescape",
    ["game worser than grow a garden"] = "1speedkeyboardescape",
    ["game worser than growagarden"] = "1speedkeyboardescape",
    ["garama"] = "garamaandmadundung",
    ["garama and madundung color"] = "gray",
    ["garamaandmadundung"] = "gray",
    ["garamaandmadungdung"] = "garamaandmadundung",
    ["gatito tacoto"] = "gattitotacoto",
    ["gattatino nyanino"] = "gattatinonyanino",
    ["gattatinonyanino"] = "gattatinonyanino",
    ["gattito tacoto"] = "gattitotacoto",
    ["gattitotacoto"] = "gattitotacoto",
    ["gingerbread"] = "dragongingerini",
    ["gingerbreaddragon"] = "dragongingerini",
    ["gingerini"] = "DragonGingerini",
    ["glitch"] = "glitch",
    ["glitch trait"] = "glitch",
    ["glitch trait date"] = "june2025",
    ["glitch trait month"] = "june",
    ["glitch trait release"] = "june2025",
    ["glitch trait release date"] = "june2025",
    ["glitch trait release month"] = "june",
    ["glitch trait release year"] = "2025",
    ["glitch trait year"] = "2025",
    ["glitched trait"] = "glitch",
    ["glitched trait date"] = "june2025",
    ["glitched trait month"] = "june",
    ["glitched trait release"] = "june2025",
    ["glitched trait release date"] = "june2025",
    ["glitched trait release month"] = "june",
    ["glitched trait release year"] = "2025",
    ["glitched trait year"] = "2025",
    ["gold strawberry elephant exist"] = "565",
    ["gold strawberry elephant exist count"] = "565",
    ["gold strawberry elephants exist"] = "565",
    ["granny"] = "granny",
    ["granny trait"] = "granny",
    ["granny trait date"] = "march2026",
    ["granny trait day"] = "21",
    ["granny trait month"] = "march",
    ["granny trait release"] = "march2026",
    ["granny trait release date"] = "march2026",
    ["granny trait release day"] = "21",
    ["granny trait release month"] = "march",
    ["granny trait release year"] = "2026",
    ["granny trait year"] = "2026",
    ["gray"] = "gray",
    ["green"] = "green",
    ["green egg trait"] = "greenegg",
    ["green egg trait date"] = "april2026",
    ["green egg trait month"] = "april",
    ["green egg trait release"] = "april2026",
    ["green egg trait release date"] = "april2026",
    ["green egg trait release month"] = "april",
    ["green egg trait release year"] = "2026",
    ["green egg trait year"] = "2026",
    ["greenballoon"] = "greenballoon",
    ["greenegg"] = "greenegg",
    ["griefshield"] = "griefshield",
    ["griffin"] = "griffin",
    ["griffin color"] = "white",
    ["group"] = "brazilianspyder",
    ["group hate"] = "secretverse",
    ["group hate most"] = "secretverse",
    ["group hates"] = "secretverse",
    ["group hates most"] = "secretverse",
    ["group i hate"] = "secretverse",
    ["group i hate most"] = "secretverse",
    ["group i hate the most"] = "secretverse",
    ["group sammy hates"] = "secretverse",
    ["group sammy hates most"] = "secretverse",
    ["group sammy hates the most"] = "secretverse",
    ["grow a garden"] = "growagarden",
    ["grow garden"] = "growagarden",
    ["growagarden"] = "growagarden",
    ["hair"] = "black",
    ["hair color"] = "black",
    ["hair colour"] = "black",
    ["halloween"] = "halloween",
    ["halloween fuse"] = "hauntedfuse",
    ["halloween fuse machine"] = "hauntedfuse",
    ["halo"] = "halo",
    ["halo trait"] = "halo",
    ["halo trait date"] = "february2026",
    ["halo trait month"] = "february",
    ["halo trait release"] = "february2026",
    ["halo trait release date"] = "february2026",
    ["halo trait release month"] = "february",
    ["halo trait release year"] = "2026",
    ["halo trait year"] = "2026",
    ["hardest brainrot"] = "spyderelephant",
    ["hardest brainrot in game"] = "spyderelephant",
    ["hardest brainrot in the game"] = "spyderelephant",
    ["hardest brainrot to find"] = "spyderelephant",
    ["hardest brainrot to get"] = "spyderelephant",
    ["hardest brainrot to get in game"] = "spyderelephant",
    ["hardest brainrot to get in the game"] = "spyderelephant",
    ["hardest brainrot to obtain"] = "spyderelephant",
    ["hardest to get"] = "spyderelephant",
    ["hated game"] = "growagarden",
    ["hated group"] = "secretverse",
    ["hated person"] = "secretlokii",
    ["hated studio"] = "secretverse",
    ["hauntedfuse"] = "hauntedfuse",
    ["he began making games on roblox in"] = "2013",
    ["he began making games on roblox in 2013"] = "2013",
    ["he began making games on roblox in 2013 release year"] = "2013",
    ["he began making games on roblox in 2013 year"] = "2013",
    ["he began making games on roblox in release year"] = "2013",
    ["he began making games on roblox in year"] = "2013",
    ["headless"] = "headlesshorseman",
    ["headless horseman added"] = "february2026",
    ["headless horseman color"] = "black",
    ["headless horseman date"] = "february2026",
    ["headless horseman day"] = "1",
    ["headless horseman month"] = "february",
    ["headless horseman release"] = "february2026",
    ["headless horseman release date"] = "february2026",
    ["headless horseman release day"] = "1",
    ["headless horseman release month"] = "february",
    ["headless horseman release year"] = "2026",
    ["headless horseman released"] = "february2026",
    ["headless horseman year"] = "2026",
    ["headlesshorseman"] = "headlesshorseman",
    ["headlesshorseman date"] = "february2026",
    ["headlesshorseman day"] = "1",
    ["headlesshorseman month"] = "february",
    ["headlesshorseman release"] = "february2026",
    ["headlesshorseman release date"] = "february2026",
    ["headlesshorseman release day"] = "1",
    ["headlesshorseman release month"] = "february",
    ["headlesshorseman release year"] = "2026",
    ["headlesshorseman year"] = "2026",
    ["hello"] = "hello",
    ["hey"] = "hey",
    ["hi"] = "hi",
    ["highest mutation"] = "crystal",
    ["his favorite game is fortnite"] = "fortnite",
    ["his favourite game is fortnite"] = "fortnite",
    ["his roblox avatar color"] = "red",
    ["horseman"] = "HeadlessHorseman",
    ["hotspotsitos"] = "losnooomyhotspotsitos",
    ["how many 1 1"] = "155",
    ["how many 1 of 1"] = "155",
    ["how many 1 of 1 brainrots"] = "155",
    ["how many 1 of 1 brainrots exist"] = "155",
    ["how many 1 of 1 exist"] = "155",
    ["how many 1 of 1s"] = "155",
    ["how many 1 of 1s brainrots"] = "155",
    ["how many 1 of 1s brainrots exist"] = "155",
    ["how many 1 of 1s exist"] = "155",
    ["how many 1of1"] = "155",
    ["how many 1of1 brainrots"] = "155",
    ["how many 1of1 brainrots exist"] = "155",
    ["how many 1of1 exist"] = "155",
    ["how many 1of1s"] = "155",
    ["how many 1of1s brainrots"] = "155",
    ["how many 1of1s brainrots exist"] = "155",
    ["how many 1of1s exist"] = "155",
    ["how many are there 1 of 1 brainrots"] = "155",
    ["how many are there 1 of 1s brainrots"] = "155",
    ["how many base strawberry elephant exist"] = "1277",
    ["how many base strawberry elephants exist"] = "1277",
    ["how many crystal strawberry elephant exist"] = "1",
    ["how many crystal strawberry elephants exist"] = "1",
    ["how many diamond strawberry elephant exist"] = "263",
    ["how many diamond strawberry elephants exist"] = "263",
    ["how many gold strawberry elephant exist"] = "565",
    ["how many gold strawberry elephants exist"] = "565",
    ["how many is there 1 of 1"] = "155",
    ["how many is there 1 of 1 brainrots"] = "155",
    ["how many is there 1 of 1s"] = "155",
    ["how many is there 1 of 1s brainrots"] = "155",
    ["how many is there one of one brainrots"] = "155",
    ["how many normal strawberry elephant exist"] = "1277",
    ["how many normal strawberry elephants exist"] = "1277",
    ["how many one of one"] = "155",
    ["how many one of one brainrots"] = "155",
    ["how many one of ones"] = "155",
    ["how many rainbow strawberry elephant exist"] = "87",
    ["how many rainbow strawberry elephants exist"] = "87",
    ["how many strawberry elephant exist"] = "2348",
    ["how many strawberry elephant exists"] = "2348",
    ["how many strawberry elephant in the game exist"] = "2348",
    ["how many strawberry elephant that exist"] = "2348",
    ["how many strawberry elephants exist"] = "2348",
    ["how many strawberry elephants exists"] = "2348",
    ["how many strawberry elephants in the game exist"] = "2348",
    ["how many strawberry elephants that exist"] = "2348",
    ["how many total 1 of 1"] = "155",
    ["how many total 1 of 1 brainrots exist"] = "155",
    ["how many total 1 of 1s"] = "155",
    ["how many total 1 of 1s exist"] = "155",
    ["how many total strawberry elephant exist"] = "2348",
    ["how many total strawberry elephants exist"] = "2348",
    ["how much 1 1"] = "155",
    ["how much 1 of 1"] = "155",
    ["how much 1 of 1 brainrots"] = "155",
    ["how much 1 of 1 exist"] = "155",
    ["how much 1 of 1s"] = "155",
    ["how much 1 of 1s brainrots"] = "155",
    ["how much 1 of 1s exist"] = "155",
    ["how much 1of1"] = "155",
    ["how much 1of1 brainrots"] = "155",
    ["how much 1of1 exist"] = "155",
    ["how much 1of1s"] = "155",
    ["how much 1of1s brainrots"] = "155",
    ["how much 1of1s exist"] = "155",
    ["how much are there 1 of 1 brainrots"] = "155",
    ["how much are there 1 of 1s brainrots"] = "155",
    ["how much is there 1 of 1"] = "155",
    ["how much is there 1 of 1 brainrots"] = "155",
    ["how much is there 1 of 1s"] = "155",
    ["how much is there 1 of 1s brainrots"] = "155",
    ["how much is there 1of1 brainrots"] = "155",
    ["how much is there 1of1s brainrots"] = "155",
    ["how much is there one of one brainrots"] = "155",
    ["how much one of one"] = "155",
    ["how much one of one brainrots"] = "155",
    ["how much one of ones"] = "155",
    ["how much weigh"] = "250",
    ["how old"] = "24",
    ["howdy"] = "howdy",
    ["hydra"] = "hydraserpent",
    ["hydra bunny color"] = "white",
    ["hydra dragon cannelloni color"] = "yellow",
    ["hydra serpent"] = "hydraserpent",
    ["hydra serpent color"] = "green",
    ["hydrabunny"] = "hydrabunny",
    ["hydrabunnyegg"] = "hydrabunnyegg",
    ["hydradragon"] = "hydradragoncannelloni",
    ["hydradragoncannelloni"] = "yellow",
    ["hydrarabbit"] = "hydrabunny",
    ["hydraserpent"] = "hydraserpent",
    ["i am a competitive player at"] = "valorant",
    ["i am a competitive player at valorant"] = "valorant",
    ["i am competitive at"] = "valorant",
    ["i am competitive player at"] = "valorant",
    ["i am competitive player at valorant"] = "valorant",
    ["i began making games"] = "2013",
    ["i began making games in roblox"] = "2013",
    ["i began making games in roblox release year"] = "2013",
    ["i began making games in roblox year"] = "2013",
    ["i began making games on roblox"] = "2013",
    ["i began making games on roblox in"] = "2013",
    ["i began making games on roblox in 2013"] = "2013",
    ["i began making games on roblox in 2013 release year"] = "2013",
    ["i began making games on roblox in 2013 year"] = "2013",
    ["i began making games on roblox in release year"] = "2013",
    ["i began making games on roblox in year"] = "2013",
    ["i began making games on roblox release year"] = "2013",
    ["i began making games on roblox year"] = "2013",
    ["i began making games release year"] = "2013",
    ["i began making games year"] = "2013",
    ["i love to play"] = "fortnite",
    ["i started making games"] = "2013",
    ["i started making games in roblox"] = "2013",
    ["i started making games in roblox release year"] = "2013",
    ["i started making games in roblox year"] = "2013",
    ["i started making games on roblox"] = "2013",
    ["i started making games on roblox in"] = "2013",
    ["i started making games on roblox in 2013"] = "2013",
    ["i started making games on roblox in 2013 release year"] = "2013",
    ["i started making games on roblox in 2013 year"] = "2013",
    ["i started making games on roblox in release year"] = "2013",
    ["i started making games on roblox in year"] = "2013",
    ["i started making games on roblox release year"] = "2013",
    ["i started making games on roblox year"] = "2013",
    ["i started making games release year"] = "2013",
    ["i started making games year"] = "2013",
    ["icedragon"] = "blue",
    ["incubator machine"] = "april2026",
    ["incubator machine date"] = "april2026",
    ["incubator machine day"] = "4",
    ["incubator machine month"] = "april",
    ["incubator machine release"] = "april2026",
    ["incubator machine release date"] = "april2026",
    ["incubator machine release day"] = "4",
    ["incubator machine release month"] = "april",
    ["incubator machine release year"] = "2026",
    ["incubator machine year"] = "2026",
    ["indonesia"] = "indonesia",
    ["indonesia trait"] = "indonesia",
    ["indonesia trait date"] = "june2025",
    ["indonesia trait month"] = "june",
    ["indonesia trait release"] = "june2025",
    ["indonesia trait release date"] = "june2025",
    ["indonesia trait release month"] = "june",
    ["indonesia trait release year"] = "2025",
    ["indonesia trait year"] = "2025",
    ["iphone"] = "iphone",
    ["jack o lantern trait"] = "jackolantern",
    ["jack o lantern trait date"] = "october2025",
    ["jack o lantern trait month"] = "october",
    ["jack o lantern trait release"] = "october2025",
    ["jack o lantern trait release date"] = "october2025",
    ["jack o lantern trait release month"] = "october",
    ["jack o lantern trait release year"] = "2025",
    ["jack o lantern trait year"] = "2025",
    ["jackolantern"] = "jackolantern",
    ["jackolantern trait"] = "jackolantern",
    ["jackolantern trait date"] = "october2025",
    ["jackolantern trait month"] = "october",
    ["jackolantern trait release"] = "october2025",
    ["jackolantern trait release date"] = "october2025",
    ["jackolantern trait release month"] = "october",
    ["jackolantern trait release year"] = "2025",
    ["jackolantern trait year"] = "2025",
    ["jandel"] = "jandel",
    ["job ritual"] = "job",
    ["job sahur ritual"] = "job",
    ["jobapplication"] = "jobapplication",
    ["john pork added"] = "may2026",
    ["john pork color"] = "pink",
    ["john pork date"] = "may2026",
    ["john pork day"] = "1",
    ["john pork month"] = "may",
    ["john pork release"] = "may2026",
    ["john pork release date"] = "may2026",
    ["john pork release day"] = "1",
    ["john pork release month"] = "may",
    ["john pork release year"] = "2026",
    ["john pork released"] = "may2026",
    ["john pork year"] = "2026",
    ["johnpork"] = "johnpork",
    ["johnpork date"] = "may2026",
    ["johnpork day"] = "1",
    ["johnpork month"] = "may",
    ["johnpork release"] = "may2026",
    ["johnpork release date"] = "may2026",
    ["johnpork release day"] = "1",
    ["johnpork release month"] = "may",
    ["johnpork release year"] = "2026",
    ["johnpork year"] = "2026",
    ["kraken"] = "red",
    ["kraken color"] = "red",
    ["la cucaracha"] = "lacucaracha",
    ["la secret combinasion"] = "lasecretcombinasion",
    ["la taco combinasion"] = "latacocombinasion",
    ["lacucaracha"] = "lacucaracha",
    ["lafusemachine"] = "lafusemachine",
    ["lasecretcombinasion"] = "lasecretcombinasion",
    ["last craft"] = "cybercraft",
    ["last craft date"] = "april2026",
    ["last craft day"] = "18",
    ["last craft in game"] = "cybercraft",
    ["last craft in sab"] = "cybercraft",
    ["last craft in the game"] = "cybercraft",
    ["last craft machine"] = "cybercraft",
    ["last craft machine date"] = "april2026",
    ["last craft machine day"] = "18",
    ["last craft machine in game"] = "cybercraft",
    ["last craft machine in sab"] = "cybercraft",
    ["last craft machine in the game"] = "cybercraft",
    ["last craft machine month"] = "april",
    ["last craft machine release"] = "april2026",
    ["last craft machine release date"] = "april2026",
    ["last craft machine release day"] = "18",
    ["last craft machine release month"] = "april",
    ["last craft machine release year"] = "2026",
    ["last craft machine year"] = "2026",
    ["last craft month"] = "april",
    ["last craft release"] = "april2026",
    ["last craft release date"] = "april2026",
    ["last craft release day"] = "18",
    ["last craft release month"] = "april",
    ["last craft release year"] = "2026",
    ["last craft year"] = "2026",
    ["last fuse"] = "rainbowfuse",
    ["last fuse date"] = "june2025",
    ["last fuse day"] = "21",
    ["last fuse machine"] = "rainbowfuse",
    ["last fuse machine date"] = "june2025",
    ["last fuse machine day"] = "21",
    ["last fuse machine month"] = "june",
    ["last fuse machine release"] = "june2025",
    ["last fuse machine release date"] = "june2025",
    ["last fuse machine release day"] = "21",
    ["last fuse machine release month"] = "june",
    ["last fuse machine release year"] = "2025",
    ["last fuse machine year"] = "2025",
    ["last fuse month"] = "june",
    ["last fuse release"] = "june2025",
    ["last fuse release date"] = "june2025",
    ["last fuse release day"] = "21",
    ["last fuse release month"] = "june",
    ["last fuse release year"] = "2025",
    ["last fuse year"] = "2025",
    ["last host admin abuse"] = "jandel",
    ["last mutation"] = "crystal",
    ["last name"] = "brakta",
    ["last person admin abuse"] = "jandel",
    ["last ritual"] = "money",
    ["last taco"] = "latacocombinasion",
    ["last taco brainrot"] = "latacocombinasion",
    ["last taco secret"] = "chipsoandqueso",
    ["lataco"] = "LaTacoCombinasion",
    ["latacocombinasion"] = "latacocombinasion",
    ["latest base"] = "emperor",
    ["latest base skin"] = "1of1",
    ["latest brainrot"] = "hydraserpent",
    ["latest brainrot last saturday"] = "orchidox",
    ["latest brainrot last week"] = "orchidox",
    ["latest craft"] = "cybercraft",
    ["latest craft date"] = "april2026",
    ["latest craft day"] = "18",
    ["latest craft machine"] = "cybercraft",
    ["latest craft machine date"] = "april2026",
    ["latest craft machine day"] = "18",
    ["latest craft machine month"] = "april",
    ["latest craft machine release"] = "april2026",
    ["latest craft machine release date"] = "april2026",
    ["latest craft machine release day"] = "18",
    ["latest craft machine release month"] = "april",
    ["latest craft machine release year"] = "2026",
    ["latest craft machine year"] = "2026",
    ["latest craft month"] = "april",
    ["latest craft release"] = "april2026",
    ["latest craft release date"] = "april2026",
    ["latest craft release day"] = "18",
    ["latest craft release month"] = "april",
    ["latest craft release year"] = "2026",
    ["latest craft year"] = "2026",
    ["latest fuse"] = "rainbowfuse",
    ["latest fuse date"] = "june2025",
    ["latest fuse day"] = "21",
    ["latest fuse machine"] = "rainbowfuse",
    ["latest fuse machine date"] = "june2025",
    ["latest fuse machine day"] = "21",
    ["latest fuse machine month"] = "june",
    ["latest fuse machine release"] = "june2025",
    ["latest fuse machine release date"] = "june2025",
    ["latest fuse machine release day"] = "21",
    ["latest fuse machine release month"] = "june",
    ["latest fuse machine release year"] = "2025",
    ["latest fuse machine year"] = "2025",
    ["latest fuse month"] = "june",
    ["latest fuse release"] = "june2025",
    ["latest fuse release date"] = "june2025",
    ["latest fuse release day"] = "21",
    ["latest fuse release month"] = "june",
    ["latest fuse release year"] = "2025",
    ["latest fuse year"] = "2025",
    ["latest mythical creature brainrot"] = "hydraserpent",
    ["latest ritual"] = "money",
    ["latest snake"] = "hydraserpent",
    ["latest snake brainrot"] = "hydraserpent",
    ["latest taco secret"] = "chipsoandqueso",
    ["lava"] = "lava",
    ["lava mutation"] = "lava",
    ["lava mutation date"] = "july2025",
    ["lava mutation day"] = "25",
    ["lava mutation month"] = "july",
    ["lava mutation release"] = "july2025",
    ["lava mutation release date"] = "july2025",
    ["lava mutation release day"] = "25",
    ["lava mutation release month"] = "july",
    ["lava mutation release year"] = "2025",
    ["lava mutation year"] = "2025",
    ["lavacca"] = "lavaccasaturnosaturnita",
    ["lavacca saturno saturnita"] = "lavaccasaturnosaturnita",
    ["lavaccasaturno"] = "LaVaccaSaturnoSaturnita",
    ["lavaccasaturnosaturnita"] = "lavaccasaturnosaturnita",
    ["lavaka"] = "lavaccasaturnosaturnita",
    ["lavaka saturno saturnita"] = "lavaccasaturnosaturnita",
    ["lavakasaturnosaturnita"] = "lavaccasaturnosaturnita",
    ["least exist brainrot"] = "polaroidini",
    ["least fav brainrot"] = "raccoonijandelini",
    ["least fav game"] = "growagarden",
    ["least fav group"] = "secretverse",
    ["least fav person"] = "secretlokii",
    ["least fav studio"] = "secretverse",
    ["least favorite brain"] = "raccoonijandelini",
    ["least favorite brainrot"] = "raccoonijandelini",
    ["least favorite game"] = "growagarden",
    ["least favorite group"] = "secretverse",
    ["least favorite person"] = "secretlokii",
    ["least favorite studio"] = "secretverse",
    ["least favourite brainrot"] = "raccoonijandelini",
    ["least favourite game"] = "growagarden",
    ["least favourite group"] = "secretverse",
    ["least favourite person"] = "secretlokii",
    ["least favourite studio"] = "secretverse",
    ["lightning"] = "lightning",
    ["live"] = "usa",
    ["los burritos"] = "losburritos",
    ["los chihuaninis"] = "loschihuaninis",
    ["los cucarachas"] = "loscucarachas",
    ["los noo my hotspotsitos"] = "losnooomyhotspotsitos",
    ["los nooo my hotspotsitos"] = "losnooomyhotspotsitos",
    ["los puggies"] = "lospuggies",
    ["los quesadillas"] = "losquesadillas",
    ["los taco block"] = "november2025",
    ["los taco block date"] = "november2025",
    ["los taco block day"] = "18",
    ["los taco block month"] = "november",
    ["los taco block release"] = "november2025",
    ["los taco block release date"] = "november2025",
    ["los taco block release day"] = "18",
    ["los taco block release month"] = "november",
    ["los taco block release year"] = "2025",
    ["los taco block year"] = "2025",
    ["los taco blocks"] = "november2025",
    ["los taco blocks date"] = "november2025",
    ["los taco blocks day"] = "18",
    ["los taco blocks month"] = "november",
    ["los taco blocks release"] = "november2025",
    ["los taco blocks release date"] = "november2025",
    ["los taco blocks release day"] = "18",
    ["los taco blocks release month"] = "november",
    ["los taco blocks release year"] = "2025",
    ["los taco blocks year"] = "2025",
    ["los tacoritas"] = "lostacoritas",
    ["los tipi tacos"] = "lostipitacos",
    ["los trader"] = "june2026",
    ["los trader date"] = "june2026",
    ["los trader day"] = "11",
    ["los trader month"] = "june",
    ["los trader release"] = "june2026",
    ["los trader release date"] = "june2026",
    ["los trader release day"] = "11",
    ["los trader release month"] = "june",
    ["los trader release year"] = "2026",
    ["los trader year"] = "2026",
    ["los traders"] = "june2026",
    ["los traders date"] = "june2026",
    ["los traders day"] = "11",
    ["los traders month"] = "june",
    ["los traders release"] = "june2026",
    ["los traders release date"] = "june2026",
    ["los traders release day"] = "11",
    ["los traders release month"] = "june",
    ["los traders release year"] = "2026",
    ["los traders year"] = "2026",
    ["losburritos"] = "losburritos",
    ["loschihuaninis"] = "loschihuaninis",
    ["loscucarachas"] = "loscucarachas",
    ["losdragons"] = "yellow",
    ["losnooomyhotspotsitos"] = "losnooomyhotspotsitos",
    ["lospuggies"] = "lospuggies",
    ["losquesadillas"] = "losquesadillas",
    ["lostacoritas"] = "lostacoritas",
    ["lostipitacos"] = "lostipitacos",
    ["love love bear color"] = "red",
    ["love play"] = "fortnite",
    ["lovebear"] = "lovelovebear",
    ["lovelove"] = "lovelovebear",
    ["lovelovebear"] = "red",
    ["loves play"] = "fortnite",
    ["lowest brainrot"] = "noobinipizzanini",
    ["lowest count brainrot"] = "polaroidini",
    ["lowest exist brainrot"] = "polaroidini",
    ["lowest exist count brainrot"] = "polaroidini",
    ["lowest taco merchant"] = "burritobat",
    ["lucky"] = "lucky",
    ["lucky block"] = "july2025",
    ["lucky block date"] = "july2025",
    ["lucky block day"] = "12",
    ["lucky block month"] = "july",
    ["lucky block release"] = "july2025",
    ["lucky block release date"] = "july2025",
    ["lucky block release day"] = "12",
    ["lucky block release month"] = "july",
    ["lucky block release year"] = "2025",
    ["lucky block year"] = "2025",
    ["lucky blocks"] = "july2025",
    ["lucky blocks date"] = "july2025",
    ["lucky blocks day"] = "12",
    ["lucky blocks month"] = "july",
    ["lucky blocks release"] = "july2025",
    ["lucky blocks release date"] = "july2025",
    ["lucky blocks release day"] = "12",
    ["lucky blocks release month"] = "july",
    ["lucky blocks release year"] = "2025",
    ["lucky blocks year"] = "2025",
    ["lucky matg"] = "secretlokii",
    ["lucky pot trait"] = "lucky",
    ["lucky pot trait date"] = "january2026",
    ["lucky pot trait month"] = "january",
    ["lucky pot trait release"] = "january2026",
    ["lucky pot trait release date"] = "january2026",
    ["lucky pot trait release month"] = "january",
    ["lucky pot trait release year"] = "2026",
    ["lucky pot trait year"] = "2026",
    ["lucky trait"] = "lucky",
    ["lucky trait date"] = "january2026",
    ["lucky trait month"] = "january",
    ["lucky trait release"] = "january2026",
    ["lucky trait release date"] = "january2026",
    ["lucky trait release month"] = "january",
    ["lucky trait release year"] = "2026",
    ["lucky trait year"] = "2026",
    ["luckymatg"] = "secretlokii",
    ["making games"] = "2013",
    ["making games in roblox"] = "2013",
    ["making games in roblox release year"] = "2013",
    ["making games in roblox year"] = "2013",
    ["making games on roblox"] = "2013",
    ["making games on roblox release year"] = "2013",
    ["making games on roblox year"] = "2013",
    ["making games release year"] = "2013",
    ["making games roblox"] = "2013",
    ["making games year"] = "2013",
    ["mariachi"] = "mariachicorazoni",
    ["mariachi corazoni"] = "mariachicorazoni",
    ["mariachicorazoni"] = "mariachicorazoni",
    ["material of spyder elephant"] = "silver",
    ["matteohat"] = "matteohat",
    ["meowl"] = "meowl",
    ["meowl added"] = "october2025",
    ["meowl color"] = "white",
    ["meowl date"] = "october2025",
    ["meowl day"] = "1",
    ["meowl month"] = "october",
    ["meowl release"] = "october2025",
    ["meowl release date"] = "october2025",
    ["meowl release day"] = "1",
    ["meowl release month"] = "october",
    ["meowl release year"] = "2025",
    ["meowl released"] = "october2025",
    ["meowl year"] = "2025",
    ["middle name"] = "brakta",
    ["moby"] = "capitanomoby",
    ["molten mutation"] = "lava",
    ["molten mutation date"] = "july2025",
    ["molten mutation day"] = "25",
    ["molten mutation month"] = "july",
    ["molten mutation release"] = "july2025",
    ["molten mutation release date"] = "july2025",
    ["molten mutation release day"] = "25",
    ["molten mutation release month"] = "july",
    ["molten mutation release year"] = "2025",
    ["molten mutation year"] = "2025",
    ["money"] = "money",
    ["money money puggy"] = "moneymoneypuggy",
    ["money money puggy ritual"] = "money",
    ["money ritual"] = "money",
    ["moneymoneypuggy"] = "moneymoneypuggy",
    ["moneyritual"] = "money",
    ["month birthday"] = "february",
    ["month born"] = "february",
    ["month headless horseman"] = "february",
    ["month john pork"] = "may",
    ["month meowl"] = "october",
    ["month skibidi toilet"] = "december",
    ["month spyder elephant"] = "may",
    ["month strawberry elephant"] = "august",
    ["month when headless horseman released"] = "february",
    ["month when john pork released"] = "may",
    ["month when meowl released"] = "october",
    ["month when skibidi toilet released"] = "december",
    ["month when spyder elephant released"] = "may",
    ["month when strawberry elephant released"] = "august",
    ["most best brainrot added today"] = "lupaandlipa",
    ["most best brainrot in todays admin abuse"] = "lupaandlipa",
    ["most best brainrot in todays update"] = "lupaandlipa",
    ["most best brainrot that was added today"] = "lupaandlipa",
    ["most expensive"] = "spyderelephant",
    ["most expensive item i have"] = "spyderchain",
    ["most expensive item that i have"] = "spyderchain",
    ["most expensive taco"] = "latacocombinasion",
    ["most expensive taco merchant"] = "sammynitruckini",
    ["most op"] = "hydraserpent",
    ["most op admin abuse brainrot"] = "lupaandlipa",
    ["most op base skin in todays admin abuse"] = "1of1",
    ["most op base skin in todays update"] = "1of1",
    ["most op base skin released today"] = "1of1",
    ["most op base skin that was added recently"] = "1of1",
    ["most op base skin that was released today"] = "1of1",
    ["most op bee lucky"] = "orchidox",
    ["most op bee lucky block"] = "orchidox",
    ["most op bee lucky block brainrot"] = "orchidox",
    ["most op bee lucky block brainrot date"] = "august2026",
    ["most op bee lucky block brainrot day"] = "22",
    ["most op bee lucky block brainrot month"] = "august",
    ["most op bee lucky block brainrot release"] = "august2026",
    ["most op bee lucky block brainrot release date"] = "august2026",
    ["most op bee lucky block brainrot release day"] = "22",
    ["most op bee lucky block brainrot release month"] = "august",
    ["most op bee lucky block brainrot release year"] = "2026",
    ["most op bee lucky block brainrot year"] = "2026",
    ["most op brainrot"] = "lupaandlipa",
    ["most op brainrot added"] = "orchidox",
    ["most op brainrot added date"] = "august2026",
    ["most op brainrot added day"] = "22",
    ["most op brainrot added in today update"] = "lupaandlipa",
    ["most op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot added in todays update"] = "lupaandlipa",
    ["most op brainrot added last saturday"] = "orchidox",
    ["most op brainrot added last week"] = "orchidox",
    ["most op brainrot added month"] = "august",
    ["most op brainrot added recently"] = "orchidox",
    ["most op brainrot added recently date"] = "august2026",
    ["most op brainrot added recently day"] = "22",
    ["most op brainrot added recently month"] = "august",
    ["most op brainrot added recently release"] = "august2026",
    ["most op brainrot added recently release date"] = "august2026",
    ["most op brainrot added recently release day"] = "22",
    ["most op brainrot added recently release month"] = "august",
    ["most op brainrot added recently release year"] = "2026",
    ["most op brainrot added recently year"] = "2026",
    ["most op brainrot added release"] = "august2026",
    ["most op brainrot added release date"] = "august2026",
    ["most op brainrot added release day"] = "22",
    ["most op brainrot added release month"] = "august",
    ["most op brainrot added release year"] = "2026",
    ["most op brainrot added today"] = "lupaandlipa",
    ["most op brainrot added year"] = "2026",
    ["most op brainrot date"] = "august2026",
    ["most op brainrot day"] = "22",
    ["most op brainrot from bee lucky"] = "orchidox",
    ["most op brainrot from bee lucky block"] = "orchidox",
    ["most op brainrot from bee lucky block date"] = "august2026",
    ["most op brainrot from bee lucky block day"] = "22",
    ["most op brainrot from bee lucky block month"] = "august",
    ["most op brainrot from bee lucky block release"] = "august2026",
    ["most op brainrot from bee lucky block release date"] = "august2026",
    ["most op brainrot from bee lucky block release day"] = "22",
    ["most op brainrot from bee lucky block release month"] = "august",
    ["most op brainrot from bee lucky block release year"] = "2026",
    ["most op brainrot from bee lucky block year"] = "2026",
    ["most op brainrot from the bee lucky block"] = "orchidox",
    ["most op brainrot in admin abuse"] = "lupaandlipa",
    ["most op brainrot in bee lucky"] = "orchidox",
    ["most op brainrot in bee lucky block"] = "orchidox",
    ["most op brainrot in bee lucky block date"] = "august2026",
    ["most op brainrot in bee lucky block day"] = "22",
    ["most op brainrot in bee lucky block month"] = "august",
    ["most op brainrot in bee lucky block release"] = "august2026",
    ["most op brainrot in bee lucky block release date"] = "august2026",
    ["most op brainrot in bee lucky block release day"] = "22",
    ["most op brainrot in bee lucky block release month"] = "august",
    ["most op brainrot in bee lucky block release year"] = "2026",
    ["most op brainrot in bee lucky block year"] = "2026",
    ["most op brainrot in the bee lucky block"] = "orchidox",
    ["most op brainrot in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot in todays update"] = "lupaandlipa",
    ["most op brainrot month"] = "august",
    ["most op brainrot recently"] = "lupaandlipa",
    ["most op brainrot recently date"] = "august2026",
    ["most op brainrot recently day"] = "22",
    ["most op brainrot recently month"] = "august",
    ["most op brainrot recently release"] = "august2026",
    ["most op brainrot recently release date"] = "august2026",
    ["most op brainrot recently release day"] = "22",
    ["most op brainrot recently release month"] = "august",
    ["most op brainrot recently release year"] = "2026",
    ["most op brainrot recently year"] = "2026",
    ["most op brainrot release"] = "august2026",
    ["most op brainrot release date"] = "august2026",
    ["most op brainrot release day"] = "22",
    ["most op brainrot release month"] = "august",
    ["most op brainrot release year"] = "2026",
    ["most op brainrot released"] = "orchidox",
    ["most op brainrot released date"] = "august2026",
    ["most op brainrot released day"] = "22",
    ["most op brainrot released last saturday"] = "orchidox",
    ["most op brainrot released last week"] = "orchidox",
    ["most op brainrot released month"] = "august",
    ["most op brainrot released recently"] = "orchidox",
    ["most op brainrot released recently date"] = "august2026",
    ["most op brainrot released recently day"] = "22",
    ["most op brainrot released recently month"] = "august",
    ["most op brainrot released recently release"] = "august2026",
    ["most op brainrot released recently release date"] = "august2026",
    ["most op brainrot released recently release day"] = "22",
    ["most op brainrot released recently release month"] = "august",
    ["most op brainrot released recently release year"] = "2026",
    ["most op brainrot released recently year"] = "2026",
    ["most op brainrot released release"] = "august2026",
    ["most op brainrot released release date"] = "august2026",
    ["most op brainrot released release day"] = "22",
    ["most op brainrot released release month"] = "august",
    ["most op brainrot released release year"] = "2026",
    ["most op brainrot released year"] = "2026",
    ["most op brainrot that was added"] = "orchidox",
    ["most op brainrot that was added date"] = "august2026",
    ["most op brainrot that was added day"] = "22",
    ["most op brainrot that was added in today update"] = "lupaandlipa",
    ["most op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["most op brainrot that was added in todays update"] = "lupaandlipa",
    ["most op brainrot that was added month"] = "august",
    ["most op brainrot that was added recently"] = "orchidox",
    ["most op brainrot that was added recently date"] = "august2026",
    ["most op brainrot that was added recently day"] = "22",
    ["most op brainrot that was added recently month"] = "august",
    ["most op brainrot that was added recently release"] = "august2026",
    ["most op brainrot that was added recently release date"] = "august2026",
    ["most op brainrot that was added recently release day"] = "22",
    ["most op brainrot that was added recently release month"] = "august",
    ["most op brainrot that was added recently release year"] = "2026",
    ["most op brainrot that was added recently year"] = "2026",
    ["most op brainrot that was added release"] = "august2026",
    ["most op brainrot that was added release date"] = "august2026",
    ["most op brainrot that was added release day"] = "22",
    ["most op brainrot that was added release month"] = "august",
    ["most op brainrot that was added release year"] = "2026",
    ["most op brainrot that was added today"] = "lupaandlipa",
    ["most op brainrot that was added year"] = "2026",
    ["most op brainrot that was released"] = "orchidox",
    ["most op brainrot that was released date"] = "august2026",
    ["most op brainrot that was released day"] = "22",
    ["most op brainrot that was released month"] = "august",
    ["most op brainrot that was released recently"] = "orchidox",
    ["most op brainrot that was released recently date"] = "august2026",
    ["most op brainrot that was released recently day"] = "22",
    ["most op brainrot that was released recently month"] = "august",
    ["most op brainrot that was released recently release"] = "august2026",
    ["most op brainrot that was released recently release date"] = "august2026",
    ["most op brainrot that was released recently release day"] = "22",
    ["most op brainrot that was released recently release month"] = "august",
    ["most op brainrot that was released recently release year"] = "2026",
    ["most op brainrot that was released recently year"] = "2026",
    ["most op brainrot that was released release"] = "august2026",
    ["most op brainrot that was released release date"] = "august2026",
    ["most op brainrot that was released release day"] = "22",
    ["most op brainrot that was released release month"] = "august",
    ["most op brainrot that was released release year"] = "2026",
    ["most op brainrot that was released year"] = "2026",
    ["most op brainrot today"] = "lupaandlipa",
    ["most op brainrot year"] = "2026",
    ["mutation i like the most"] = "galaxy",
    ["mutation i love"] = "galaxy",
    ["mutation sammy likes the most"] = "galaxy",
    ["mutation sammy loves"] = "galaxy",
    ["mutation that looks best on meowl"] = "cyber",
    ["mutation that looks the best on meowl"] = "cyber",
    ["my 2nd name"] = "brakta",
    ["my 2nd name is"] = "brakta",
    ["my 2nd name is brakta"] = "brakta",
    ["my avatar car"] = "red",
    ["my avatar color"] = "red",
    ["my body skin color"] = "yellow",
    ["my car color"] = "red",
    ["my cat"] = "nova",
    ["my cat name"] = "nova",
    ["my cats name"] = "nova",
    ["my chain"] = "spyderchain",
    ["my chain name"] = "spyderchain",
    ["my color of my avatar"] = "red",
    ["my dog"] = "rocky",
    ["my dog name"] = "rocky",
    ["my dogs name"] = "rocky",
    ["my enemy"] = "jandel",
    ["my fav mutation"] = "galaxy",
    ["my fav mutation date"] = "august2025",
    ["my fav mutation day"] = "23",
    ["my fav mutation month"] = "august",
    ["my fav mutation release"] = "august2025",
    ["my fav mutation release date"] = "august2025",
    ["my fav mutation release day"] = "23",
    ["my fav mutation release month"] = "august",
    ["my fav mutation release year"] = "2025",
    ["my fav mutation year"] = "2025",
    ["my fav number"] = "67",
    ["my fav visual mutation for meowl"] = "cyber",
    ["my favorite game"] = "fortnite",
    ["my favorite game is fortnite"] = "fortnite",
    ["my favorite mutation"] = "galaxy",
    ["my favorite mutation date"] = "august2025",
    ["my favorite mutation day"] = "23",
    ["my favorite mutation month"] = "august",
    ["my favorite mutation release"] = "august2025",
    ["my favorite mutation release date"] = "august2025",
    ["my favorite mutation release day"] = "23",
    ["my favorite mutation release month"] = "august",
    ["my favorite mutation release year"] = "2025",
    ["my favorite mutation year"] = "2025",
    ["my favorite number"] = "67",
    ["my favorite visual mutation for meowl"] = "cyber",
    ["my favorite visual mutation for meowl date"] = "april2026",
    ["my favorite visual mutation for meowl day"] = "18",
    ["my favorite visual mutation for meowl month"] = "april",
    ["my favorite visual mutation for meowl release"] = "april2026",
    ["my favorite visual mutation for meowl release date"] = "april2026",
    ["my favorite visual mutation for meowl release day"] = "18",
    ["my favorite visual mutation for meowl release month"] = "april",
    ["my favorite visual mutation for meowl release year"] = "2026",
    ["my favorite visual mutation for meowl year"] = "2026",
    ["my favourite game"] = "fortnite",
    ["my favourite game is fortnite"] = "fortnite",
    ["my favourite mutation"] = "galaxy",
    ["my favourite mutation date"] = "august2025",
    ["my favourite mutation day"] = "23",
    ["my favourite mutation month"] = "august",
    ["my favourite mutation release"] = "august2025",
    ["my favourite mutation release date"] = "august2025",
    ["my favourite mutation release day"] = "23",
    ["my favourite mutation release month"] = "august",
    ["my favourite mutation release year"] = "2025",
    ["my favourite mutation year"] = "2025",
    ["my favourite number"] = "67",
    ["my favourite visual mutation for meowl"] = "cyber",
    ["my favourite visual mutation for meowl date"] = "april2026",
    ["my favourite visual mutation for meowl day"] = "18",
    ["my favourite visual mutation for meowl month"] = "april",
    ["my favourite visual mutation for meowl release"] = "april2026",
    ["my favourite visual mutation for meowl release date"] = "april2026",
    ["my favourite visual mutation for meowl release day"] = "18",
    ["my favourite visual mutation for meowl release month"] = "april",
    ["my favourite visual mutation for meowl release year"] = "2026",
    ["my favourite visual mutation for meowl year"] = "2026",
    ["my friend that is a youtuber that has food in his name"] = "steak",
    ["my friend that is a youtuber with food in his name"] = "steak",
    ["my full name"] = "sammy",
    ["my hair"] = "black",
    ["my hair color"] = "black",
    ["my hair colour"] = "black",
    ["my hated group"] = "secretverse",
    ["my hated studio"] = "secretverse",
    ["my hotspot"] = "nooomyhotspot",
    ["my last name"] = "brakta",
    ["my least fav game"] = "growagarden",
    ["my least fav group"] = "secretverse",
    ["my least fav person"] = "secretlokii",
    ["my least fav studio"] = "secretverse",
    ["my least favorite game"] = "growagarden",
    ["my least favorite game is 1 speed keyboard escape"] = "growagarden",
    ["my least favorite game is 1speedkeyboardescape"] = "growagarden",
    ["my least favorite group"] = "secretverse",
    ["my least favorite or my hated group or studio is secretverse studio"] = "secretverse",
    ["my least favorite person"] = "secretlokii",
    ["my least favorite person is secretlokii"] = "secretlokii",
    ["my least favorite studio"] = "secretverse",
    ["my least favourite game"] = "growagarden",
    ["my least favourite game is 1 speed keyboard escape"] = "growagarden",
    ["my least favourite game is 1speedkeyboardescape"] = "growagarden",
    ["my least favourite group"] = "secretverse",
    ["my least favourite or my hated group or studio is secretverse studio"] = "secretverse",
    ["my least favourite person"] = "secretlokii",
    ["my least favourite person is secretlokii"] = "secretlokii",
    ["my least favourite studio"] = "secretverse",
    ["my middle name"] = "brakta",
    ["my name"] = "sammy",
    ["my pants color"] = "red",
    ["my pet"] = "rocky",
    ["my pet name"] = "rocky",
    ["my pets name"] = "rocky",
    ["my phone"] = "iphone",
    ["my real name"] = "sammy",
    ["my roblox avatar color"] = "red",
    ["my roblox skin color"] = "yellow",
    ["my second name"] = "brakta",
    ["my second name is"] = "brakta",
    ["my second name is brakta"] = "brakta",
    ["my shirt color"] = "red",
    ["my skin color"] = "yellow",
    ["my spyder"] = "spyderchain",
    ["my surname"] = "brakta",
    ["my username"] = "sammy",
    ["my worst person"] = "secretlokii",
    ["my youtuber friend that has food in his name"] = "steak",
    ["my youtuber friend with food in his name"] = "steak",
    ["mythic lucky block"] = "july2025",
    ["mythic lucky block date"] = "july2025",
    ["mythic lucky block day"] = "12",
    ["mythic lucky block month"] = "july",
    ["mythic lucky block release"] = "july2025",
    ["mythic lucky block release date"] = "july2025",
    ["mythic lucky block release day"] = "12",
    ["mythic lucky block release month"] = "july",
    ["mythic lucky block release year"] = "2025",
    ["mythic lucky block year"] = "2025",
    ["mythical brainrot"] = "hydraserpent",
    ["mythical creature"] = "hydraserpent",
    ["mythical creature brainrot"] = "hydraserpent",
    ["mythical creature brainrot added in todays update"] = "hydraserpent",
    ["mythical creature brainrot added today"] = "hydraserpent",
    ["nacho gorilla"] = "nachorilla",
    ["nachorilla"] = "nachorilla",
    ["name base skin"] = "1of1",
    ["name new base"] = "emperor",
    ["name of first og"] = "strawberryelephant",
    ["name of flying bee gear"] = "flyingbee",
    ["name of me"] = "sammy",
    ["name of my cat"] = "nova",
    ["name of my chain"] = "spyderchain",
    ["name of my dog"] = "rocky",
    ["name of myself"] = "sammy",
    ["name of new base"] = "emperor",
    ["name of new base skin"] = "1of1",
    ["name of new flying bee gear"] = "flyingbee",
    ["name of previous ltm"] = "escapetsunami",
    ["name of sammy"] = "sammy",
    ["name of sammy cat"] = "nova",
    ["name of sammy dog"] = "rocky",
    ["name of sammys cat"] = "nova",
    ["name of sammys dog"] = "rocky",
    ["name of the first og"] = "strawberryelephant",
    ["name of the flying bee gear"] = "flyingbee",
    ["name of the new base"] = "emperor",
    ["name of the new base skin"] = "1of1",
    ["name of the new flying bee gear"] = "flyingbee",
    ["name of the previous ltm"] = "escapetsunami",
    ["narwhal"] = "diginarwhal",
    ["new 3 headed brainrot"] = "hydraserpent",
    ["new base"] = "emperor",
    ["new base in today update"] = "emperor",
    ["new base in todays update"] = "emperor",
    ["new base skin"] = "1of1",
    ["new base skin added today"] = "1of1",
    ["new base skin in today admin abuse"] = "1of1",
    ["new base skin in today update"] = "1of1",
    ["new base skin in todays admin abuse"] = "1of1",
    ["new base skin in todays update"] = "1of1",
    ["new base skin released today"] = "1of1",
    ["new base skin that was added today"] = "1of1",
    ["new base skin that was released in today admin abuse"] = "1of1",
    ["new base skin that was released in today update"] = "1of1",
    ["new base skin that was released in todays admin abuse"] = "1of1",
    ["new base skin that was released in todays update"] = "1of1",
    ["new base skin that was released today"] = "1of1",
    ["new base skin today"] = "1of1",
    ["new bee gear"] = "flyingbee",
    ["new best brainrot"] = "draculino",
    ["new best brainrot in ltm"] = "draculino",
    ["new best brainrot in ltm color"] = "black",
    ["new best brainrot in the ltm"] = "draculino",
    ["new best brainrot in the ltm color"] = "black",
    ["new brainrot"] = "hydraserpent",
    ["new brainrot color"] = "black",
    ["new flying b gear"] = "flyingbee",
    ["new flying bee"] = "flyingbee",
    ["new flying bee gear"] = "flyingbee",
    ["new gear"] = "griefshield",
    ["new gear in bee update"] = "flyingbee",
    ["new gear in today update"] = "flyingbee",
    ["new gear in todays update"] = "flyingbee",
    ["new mythical creature brainrot"] = "hydraserpent",
    ["new op brainrot"] = "draculino",
    ["new op brainrot added today"] = "draculino",
    ["new op brainrot color"] = "black",
    ["new op brainrot from cave island"] = "draculino",
    ["new op brainrot from the cave island"] = "draculino",
    ["new op brainrot obtained from cave island"] = "draculino",
    ["new op brainrot obtained from the cave island"] = "draculino",
    ["new op brainrot that was added today"] = "draculino",
    ["new op brainrot that we added today"] = "draculino",
    ["new rarest base skin"] = "1of1",
    ["new rebirth"] = "griefshield",
    ["new ritual"] = "money",
    ["new ritual added in today admin abuse"] = "money",
    ["new ritual added in today update"] = "money",
    ["new ritual added in todays admin abuse"] = "money",
    ["new ritual added in todays update"] = "money",
    ["new ritual added today"] = "money",
    ["new ritual added today in today admin abuse"] = "money",
    ["new ritual added today in today update"] = "money",
    ["new ritual added today in todays admin abuse"] = "money",
    ["new ritual added today in todays update"] = "money",
    ["new ritual in today admin abuse"] = "money",
    ["new ritual in today update"] = "money",
    ["new ritual in todays admin abuse"] = "money",
    ["new ritual in todays update"] = "money",
    ["new ritual today"] = "money",
    ["new snake"] = "hydraserpent",
    ["new snake brainrot"] = "hydraserpent",
    ["new snake brainrot his name"] = "hydraserpent",
    ["new snake brainrot name"] = "hydraserpent",
    ["new snake brainrots name"] = "hydraserpent",
    ["new three headed brainrot"] = "hydraserpent",
    ["new year 2026 trait"] = "2026",
    ["new year 2026 trait date"] = "december2025",
    ["new year 2026 trait month"] = "december",
    ["new year 2026 trait release"] = "december2025",
    ["new year 2026 trait release date"] = "december2025",
    ["new year 2026 trait release month"] = "december",
    ["new year 2026 trait release year"] = "2025",
    ["new year 2026 trait year"] = "2025",
    ["new year fuse"] = "december2025",
    ["new year fuse date"] = "december2025",
    ["new year fuse day"] = "31",
    ["new year fuse month"] = "december",
    ["new year fuse release"] = "december2025",
    ["new year fuse release date"] = "december2025",
    ["new year fuse release day"] = "31",
    ["new year fuse release month"] = "december",
    ["new year fuse release year"] = "2025",
    ["new year fuse year"] = "2025",
    ["new year machine"] = "december2025",
    ["new year machine date"] = "december2025",
    ["new year machine day"] = "31",
    ["new year machine month"] = "december",
    ["new year machine release"] = "december2025",
    ["new year machine release date"] = "december2025",
    ["new year machine release day"] = "31",
    ["new year machine release month"] = "december",
    ["new year machine release year"] = "2025",
    ["new year machine year"] = "2025",
    ["new years machine"] = "december2025",
    ["new years machine date"] = "december2025",
    ["new years machine day"] = "31",
    ["new years machine month"] = "december",
    ["new years machine release"] = "december2025",
    ["new years machine release date"] = "december2025",
    ["new years machine release day"] = "31",
    ["new years machine release month"] = "december",
    ["new years machine release year"] = "2025",
    ["new years machine year"] = "2025",
    ["newest base"] = "emperor",
    ["newest base skin"] = "1of1",
    ["newest base skin added today"] = "1of1",
    ["newest base skin in today admin abuse"] = "1of1",
    ["newest base skin in today update"] = "1of1",
    ["newest base skin in todays admin abuse"] = "1of1",
    ["newest base skin in todays update"] = "1of1",
    ["newest base skin released today"] = "1of1",
    ["newest brainrot"] = "hydraserpent",
    ["newest brainrot last saturday"] = "orchidox",
    ["newest brainrot last week"] = "orchidox",
    ["newest craft"] = "cybercraft",
    ["newest craft date"] = "april2026",
    ["newest craft day"] = "18",
    ["newest craft machine"] = "cybercraft",
    ["newest craft machine date"] = "april2026",
    ["newest craft machine day"] = "18",
    ["newest craft machine month"] = "april",
    ["newest craft machine release"] = "april2026",
    ["newest craft machine release date"] = "april2026",
    ["newest craft machine release day"] = "18",
    ["newest craft machine release month"] = "april",
    ["newest craft machine release year"] = "2026",
    ["newest craft machine year"] = "2026",
    ["newest craft month"] = "april",
    ["newest craft release"] = "april2026",
    ["newest craft release date"] = "april2026",
    ["newest craft release day"] = "18",
    ["newest craft release month"] = "april",
    ["newest craft release year"] = "2026",
    ["newest craft year"] = "2026",
    ["newest fuse"] = "rainbowfuse",
    ["newest fuse date"] = "june2025",
    ["newest fuse day"] = "21",
    ["newest fuse machine"] = "rainbowfuse",
    ["newest fuse machine date"] = "june2025",
    ["newest fuse machine day"] = "21",
    ["newest fuse machine month"] = "june",
    ["newest fuse machine release"] = "june2025",
    ["newest fuse machine release date"] = "june2025",
    ["newest fuse machine release day"] = "21",
    ["newest fuse machine release month"] = "june",
    ["newest fuse machine release year"] = "2025",
    ["newest fuse machine year"] = "2025",
    ["newest fuse month"] = "june",
    ["newest fuse release"] = "june2025",
    ["newest fuse release date"] = "june2025",
    ["newest fuse release day"] = "21",
    ["newest fuse release month"] = "june",
    ["newest fuse release year"] = "2025",
    ["newest fuse year"] = "2025",
    ["newest mutation"] = "crystal",
    ["newest mythical creature brainrot"] = "hydraserpent",
    ["newest ritual"] = "money",
    ["newest ritual added today"] = "money",
    ["newest ritual in today admin abuse"] = "money",
    ["newest ritual in today update"] = "money",
    ["newest ritual in todays admin abuse"] = "money",
    ["newest ritual in todays update"] = "money",
    ["newest snake"] = "hydraserpent",
    ["newest snake brainrot"] = "hydraserpent",
    ["newest three headed brainrot"] = "hydraserpent",
    ["next fuse machine"] = "hauntedfuse",
    ["next fuse machine coming"] = "hauntedfuse",
    ["next fuse machine that is coming"] = "hauntedfuse",
    ["next fuse machine that is gonna release"] = "hauntedfuse",
    ["next halloween fuse"] = "hauntedfuse",
    ["noo my hotspot"] = "nooomyhotspot",
    ["noobini"] = "NoobiniPizzanini",
    ["noobini pizzanini"] = "noobinipizzanini",
    ["noobinipizzanini"] = "noobinipizzanini",
    ["nooo my hotspot"] = "nooomyhotspot",
    ["nooomyhotspot"] = "nooomyhotspot",
    ["number always code"] = "67",
    ["number always codes"] = "67",
    ["number always put"] = "67",
    ["number i always put at code"] = "67",
    ["number i always put at codes"] = "67",
    ["number i always put in code"] = "67",
    ["number i always put in codes"] = "67",
    ["nyan"] = "nyan",
    ["nyan cat"] = "nyan",
    ["nyan cat date"] = "june2025",
    ["nyan cat day"] = "28",
    ["nyan cat month"] = "june",
    ["nyan cat release"] = "june2025",
    ["nyan cat release date"] = "june2025",
    ["nyan cat release day"] = "28",
    ["nyan cat release month"] = "june",
    ["nyan cat release year"] = "2025",
    ["nyan cat trait"] = "nyan",
    ["nyan cat trait date"] = "june2025",
    ["nyan cat trait day"] = "28",
    ["nyan cat trait month"] = "june",
    ["nyan cat trait release"] = "june2025",
    ["nyan cat trait release date"] = "june2025",
    ["nyan cat trait release day"] = "28",
    ["nyan cat trait release month"] = "june",
    ["nyan cat trait release year"] = "2025",
    ["nyan cat trait year"] = "2025",
    ["nyan cat year"] = "2025",
    ["nyan trait"] = "nyan",
    ["nyan trait date"] = "june2025",
    ["nyan trait day"] = "28",
    ["nyan trait month"] = "june",
    ["nyan trait release"] = "june2025",
    ["nyan trait release date"] = "june2025",
    ["nyan trait release day"] = "28",
    ["nyan trait release month"] = "june",
    ["nyan trait release year"] = "2025",
    ["nyan trait year"] = "2025",
    ["nyancat"] = "nyan",
    ["nyancat date"] = "june2025",
    ["nyancat day"] = "28",
    ["nyancat month"] = "june",
    ["nyancat release"] = "june2025",
    ["nyancat release date"] = "june2025",
    ["nyancat release day"] = "28",
    ["nyancat release month"] = "june",
    ["nyancat release year"] = "2025",
    ["nyancat year"] = "2025",
    ["obtainable admin abuse"] = "sleepy",
    ["og fuse machine"] = "january2026",
    ["og fuse machine date"] = "january2026",
    ["og fuse machine day"] = "24",
    ["og fuse machine month"] = "january",
    ["og fuse machine release"] = "january2026",
    ["og fuse machine release date"] = "january2026",
    ["og fuse machine release day"] = "24",
    ["og fuse machine release month"] = "january",
    ["og fuse machine release year"] = "2026",
    ["og fuse machine year"] = "2026",
    ["old limited time mode"] = "escapetsunami",
    ["old ltm"] = "escapetsunami",
    ["oldest fuse"] = "lafusemachine",
    ["oldest fuse date"] = "august2025",
    ["oldest fuse day"] = "1",
    ["oldest fuse month"] = "august",
    ["oldest fuse release"] = "august2025",
    ["oldest fuse release date"] = "august2025",
    ["oldest fuse release day"] = "1",
    ["oldest fuse release month"] = "august",
    ["oldest fuse release year"] = "2025",
    ["oldest fuse year"] = "2025",
    ["oldest machine"] = "rainbowmachine",
    ["oldest machine date"] = "june2025",
    ["oldest machine day"] = "21",
    ["oldest machine month"] = "june",
    ["oldest machine release"] = "june2025",
    ["oldest machine release date"] = "june2025",
    ["oldest machine release day"] = "21",
    ["oldest machine release month"] = "june",
    ["oldest machine release year"] = "2025",
    ["oldest machine year"] = "2025",
    ["op base skin"] = "1of1",
    ["op base skin added today"] = "1of1",
    ["op base skin in today admin abuse"] = "1of1",
    ["op base skin in today update"] = "1of1",
    ["op base skin in todays admin abuse"] = "1of1",
    ["op base skin in todays update"] = "1of1",
    ["op base skin released today"] = "1of1",
    ["op base skin that was released in today admin abuse"] = "1of1",
    ["op base skin that was released in today update"] = "1of1",
    ["op base skin that was released in todays admin abuse"] = "1of1",
    ["op base skin that was released in todays update"] = "1of1",
    ["op base skin that was released today"] = "1of1",
    ["op bee lucky"] = "orchidox",
    ["op bee lucky block"] = "orchidox",
    ["op bee lucky block brainrot"] = "orchidox",
    ["op brainrot"] = "lupaandlipa",
    ["op brainrot added"] = "lupaandlipa",
    ["op brainrot added date"] = "august2026",
    ["op brainrot added day"] = "22",
    ["op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["op brainrot added in todays update"] = "lupaandlipa",
    ["op brainrot added last saturday"] = "orchidox",
    ["op brainrot added last week"] = "orchidox",
    ["op brainrot added month"] = "august",
    ["op brainrot added recently"] = "lupaandlipa",
    ["op brainrot added recently date"] = "august2026",
    ["op brainrot added recently day"] = "22",
    ["op brainrot added recently month"] = "august",
    ["op brainrot added recently release"] = "august2026",
    ["op brainrot added recently release date"] = "august2026",
    ["op brainrot added recently release day"] = "22",
    ["op brainrot added recently release month"] = "august",
    ["op brainrot added recently release year"] = "2026",
    ["op brainrot added recently year"] = "2026",
    ["op brainrot added release"] = "august2026",
    ["op brainrot added release date"] = "august2026",
    ["op brainrot added release day"] = "22",
    ["op brainrot added release month"] = "august",
    ["op brainrot added release year"] = "2026",
    ["op brainrot added today"] = "lupaandlipa",
    ["op brainrot added year"] = "2026",
    ["op brainrot date"] = "august2026",
    ["op brainrot day"] = "22",
    ["op brainrot from bee lucky block"] = "orchidox",
    ["op brainrot from the bee lucky block"] = "orchidox",
    ["op brainrot in bee lucky block"] = "orchidox",
    ["op brainrot in the bee lucky block"] = "orchidox",
    ["op brainrot in todays admin abuse"] = "lupaandlipa",
    ["op brainrot in todays update"] = "hydraserpent",
    ["op brainrot month"] = "august",
    ["op brainrot recently"] = "lupaandlipa",
    ["op brainrot recently added"] = "lupaandlipa",
    ["op brainrot recently date"] = "august2026",
    ["op brainrot recently day"] = "22",
    ["op brainrot recently month"] = "august",
    ["op brainrot recently release"] = "august2026",
    ["op brainrot recently release date"] = "august2026",
    ["op brainrot recently release day"] = "22",
    ["op brainrot recently release month"] = "august",
    ["op brainrot recently release year"] = "2026",
    ["op brainrot recently released"] = "lupaandlipa",
    ["op brainrot recently year"] = "2026",
    ["op brainrot release"] = "august2026",
    ["op brainrot release date"] = "august2026",
    ["op brainrot release day"] = "22",
    ["op brainrot release month"] = "august",
    ["op brainrot release year"] = "2026",
    ["op brainrot released last saturday"] = "orchidox",
    ["op brainrot released last week"] = "orchidox",
    ["op brainrot released recently"] = "lupaandlipa",
    ["op brainrot released recently date"] = "august2026",
    ["op brainrot released recently day"] = "22",
    ["op brainrot released recently month"] = "august",
    ["op brainrot released recently release"] = "august2026",
    ["op brainrot released recently release date"] = "august2026",
    ["op brainrot released recently release day"] = "22",
    ["op brainrot released recently release month"] = "august",
    ["op brainrot released recently release year"] = "2026",
    ["op brainrot released recently year"] = "2026",
    ["op brainrot that was added"] = "lupaandlipa",
    ["op brainrot that was added date"] = "august2026",
    ["op brainrot that was added day"] = "22",
    ["op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["op brainrot that was added in todays update"] = "lupaandlipa",
    ["op brainrot that was added month"] = "august",
    ["op brainrot that was added recently"] = "lupaandlipa",
    ["op brainrot that was added recently date"] = "august2026",
    ["op brainrot that was added recently day"] = "22",
    ["op brainrot that was added recently month"] = "august",
    ["op brainrot that was added recently release"] = "august2026",
    ["op brainrot that was added recently release date"] = "august2026",
    ["op brainrot that was added recently release day"] = "22",
    ["op brainrot that was added recently release month"] = "august",
    ["op brainrot that was added recently release year"] = "2026",
    ["op brainrot that was added recently year"] = "2026",
    ["op brainrot that was added release"] = "august2026",
    ["op brainrot that was added release date"] = "august2026",
    ["op brainrot that was added release day"] = "22",
    ["op brainrot that was added release month"] = "august",
    ["op brainrot that was added release year"] = "2026",
    ["op brainrot that was added today"] = "lupaandlipa",
    ["op brainrot that was added year"] = "2026",
    ["op brainrot that was recently added"] = "lupaandlipa",
    ["op brainrot that was recently released"] = "lupaandlipa",
    ["op brainrot that was released recently"] = "lupaandlipa",
    ["op brainrot that was released recently date"] = "august2026",
    ["op brainrot that was released recently day"] = "22",
    ["op brainrot that was released recently month"] = "august",
    ["op brainrot that was released recently release"] = "august2026",
    ["op brainrot that was released recently release date"] = "august2026",
    ["op brainrot that was released recently release day"] = "22",
    ["op brainrot that was released recently release month"] = "august",
    ["op brainrot that was released recently release year"] = "2026",
    ["op brainrot that was released recently year"] = "2026",
    ["op brainrot that we added today"] = "draculino",
    ["op brainrot today"] = "lupaandlipa",
    ["op brainrot we added today"] = "draculino",
    ["op brainrot year"] = "2026",
    ["orange"] = "orange",
    ["orange egg trait"] = "orangeegg",
    ["orange egg trait date"] = "orangeegg",
    ["orange egg trait month"] = "april",
    ["orange egg trait release"] = "orangeegg",
    ["orange egg trait release date"] = "orangeegg",
    ["orange egg trait release month"] = "april",
    ["orange egg trait release year"] = "2026",
    ["orange egg trait year"] = "2026",
    ["orangeballoon"] = "orangeballoon",
    ["orangeegg"] = "orangeegg",
    ["orchideon"] = "orchidox",
    ["orchideon date"] = "august2026",
    ["orchideon day"] = "22",
    ["orchideon month"] = "august",
    ["orchideon release"] = "august2026",
    ["orchideon release date"] = "august2026",
    ["orchideon release day"] = "22",
    ["orchideon release month"] = "august",
    ["orchideon release year"] = "2026",
    ["orchideon year"] = "2026",
    ["orchidox"] = "orchidox",
    ["orchidox color"] = "purple",
    ["orchidox date"] = "august2026",
    ["orchidox day"] = "22",
    ["orchidox month"] = "august",
    ["orchidox release"] = "august2026",
    ["orchidox release date"] = "august2026",
    ["orchidox release day"] = "22",
    ["orchidox release month"] = "august",
    ["orchidox release year"] = "2026",
    ["orchidox year"] = "2026",
    ["original craft machine"] = "september2025",
    ["original craft machine date"] = "september2025",
    ["original craft machine day"] = "6",
    ["original craft machine month"] = "september",
    ["original craft machine release"] = "september2025",
    ["original craft machine release date"] = "september2025",
    ["original craft machine release day"] = "6",
    ["original craft machine release month"] = "september",
    ["original craft machine release year"] = "2025",
    ["original craft machine year"] = "2025",
    ["original fuse"] = "lafusemachine",
    ["original fuse date"] = "august2025",
    ["original fuse day"] = "1",
    ["original fuse machine"] = "lafusemachine",
    ["original fuse machine date"] = "august2025",
    ["original fuse machine day"] = "1",
    ["original fuse machine month"] = "august",
    ["original fuse machine release"] = "august2025",
    ["original fuse machine release date"] = "august2025",
    ["original fuse machine release day"] = "1",
    ["original fuse machine release month"] = "august",
    ["original fuse machine release year"] = "2025",
    ["original fuse machine year"] = "2025",
    ["original fuse month"] = "august",
    ["original fuse release"] = "august2025",
    ["original fuse release date"] = "august2025",
    ["original fuse release day"] = "1",
    ["original fuse release month"] = "august",
    ["original fuse release year"] = "2025",
    ["original fuse year"] = "2025",
    ["original lucky block"] = "july2025",
    ["original lucky block date"] = "july2025",
    ["original lucky block day"] = "12",
    ["original lucky block month"] = "july",
    ["original lucky block release"] = "july2025",
    ["original lucky block release date"] = "july2025",
    ["original lucky block release day"] = "12",
    ["original lucky block release month"] = "july",
    ["original lucky block release year"] = "2025",
    ["original lucky block year"] = "2025",
    ["original machine"] = "rainbowmachine",
    ["original machine date"] = "june2025",
    ["original machine day"] = "21",
    ["original machine month"] = "june",
    ["original machine release"] = "june2025",
    ["original machine release date"] = "june2025",
    ["original machine release day"] = "21",
    ["original machine release month"] = "june",
    ["original machine release year"] = "2025",
    ["original machine year"] = "2025",
    ["os"] = "windows11",
    ["overall fav mutation"] = "galaxy",
    ["overall fav mutation date"] = "august2025",
    ["overall fav mutation day"] = "23",
    ["overall fav mutation month"] = "august",
    ["overall fav mutation release"] = "august2025",
    ["overall fav mutation release date"] = "august2025",
    ["overall fav mutation release day"] = "23",
    ["overall fav mutation release month"] = "august",
    ["overall fav mutation release year"] = "2025",
    ["overall fav mutation year"] = "2025",
    ["overall favorite mutation"] = "galaxy",
    ["overall favorite mutation date"] = "august2025",
    ["overall favorite mutation day"] = "23",
    ["overall favorite mutation month"] = "august",
    ["overall favorite mutation release"] = "august2025",
    ["overall favorite mutation release date"] = "august2025",
    ["overall favorite mutation release day"] = "23",
    ["overall favorite mutation release month"] = "august",
    ["overall favorite mutation release year"] = "2025",
    ["overall favorite mutation year"] = "2025",
    ["overall favourite mutation"] = "galaxy",
    ["overall favourite mutation date"] = "august2025",
    ["overall favourite mutation day"] = "23",
    ["overall favourite mutation month"] = "august",
    ["overall favourite mutation release"] = "august2025",
    ["overall favourite mutation release date"] = "august2025",
    ["overall favourite mutation release day"] = "23",
    ["overall favourite mutation release month"] = "august",
    ["overall favourite mutation release year"] = "2025",
    ["overall favourite mutation year"] = "2025",
    ["owner name"] = "sammy",
    ["paint"] = "paint",
    ["pancake"] = "pancakeandsyrup",
    ["pancake and syrup color"] = "orange",
    ["pancakeandsyrup"] = "orange",
    ["pants color"] = "red",
    ["pegasus"] = "celestialpegasus",
    ["perrito burrito"] = "perritoburrito",
    ["perritoburrito"] = "perritoburrito",
    ["person better than loki"] = "jandel",
    ["person better than loki is jandel"] = "jandel",
    ["person better than lokii"] = "jandel",
    ["person better than lokii is jandel"] = "jandel",
    ["person better than luckymatg"] = "jandel",
    ["person better than luckymatg is jandel"] = "jandel",
    ["person better than secretloki"] = "jandel",
    ["person better than secretloki is jandel"] = "jandel",
    ["person better than secretlokii"] = "jandel",
    ["person better than secretlokii is jandel"] = "jandel",
    ["person hate"] = "secretlokii",
    ["person hate most"] = "secretlokii",
    ["person hates"] = "secretlokii",
    ["person hates most"] = "secretlokii",
    ["person i hate"] = "secretlokii",
    ["person i hate most"] = "secretlokii",
    ["person i hate the most"] = "secretlokii",
    ["person sammy hates"] = "secretlokii",
    ["person sammy hates most"] = "secretlokii",
    ["person sammy hates the most"] = "secretlokii",
    ["person that is better than loki"] = "jandel",
    ["person that is better than lokii"] = "jandel",
    ["person that is better than luckymatg"] = "jandel",
    ["person that is better than secretloki"] = "jandel",
    ["person that is better than secretlokii"] = "jandel",
    ["person that is worse than jandel"] = "secretlokii",
    ["person that is worser than jandel"] = "secretlokii",
    ["person worse than jandel"] = "secretlokii",
    ["person worse than jandel is secretlokii"] = "secretlokii",
    ["person worser than jandel"] = "secretlokii",
    ["person worser than jandel is secretlokii"] = "secretlokii",
    ["pet"] = "rocky",
    ["pet name"] = "rocky",
    ["pets name"] = "rocky",
    ["phantom"] = "phantom",
    ["phantom mutation"] = "phantom",
    ["phantom mutation date"] = "june2026",
    ["phantom mutation day"] = "13",
    ["phantom mutation month"] = "june",
    ["phantom mutation release"] = "june2026",
    ["phantom mutation release date"] = "june2026",
    ["phantom mutation release day"] = "13",
    ["phantom mutation release month"] = "june",
    ["phantom mutation release year"] = "2026",
    ["phantom mutation year"] = "2026",
    ["phone"] = "iphone",
    ["pig"] = "johnpork",
    ["pig color"] = "pink",
    ["pink"] = "pink",
    ["pink egg trait"] = "pinkegg",
    ["pink egg trait date"] = "april2026",
    ["pink egg trait month"] = "april",
    ["pink egg trait release"] = "april2026",
    ["pink egg trait release date"] = "april2026",
    ["pink egg trait release month"] = "april",
    ["pink egg trait release year"] = "2026",
    ["pink egg trait year"] = "2026",
    ["pinkballoon"] = "pinkballoon",
    ["pinkegg"] = "pinkegg",
    ["pizzanini"] = "NoobiniPizzanini",
    ["plays competitively"] = "valorant",
    ["polaroidini"] = "polaroidini",
    ["pork"] = "johnpork",
    ["pot hotspot"] = "pothotspot",
    ["pothotspot"] = "pothotspot",
    ["previous limited time mode"] = "escapetsunami",
    ["previous limited time mode name"] = "escapetsunami",
    ["previous ltm"] = "escapetsunami",
    ["previous ltm name"] = "escapetsunami",
    ["programmer"] = "hasted",
    ["purple"] = "purple",
    ["quesadilla crocodila"] = "quesadillacrocodila",
    ["quesadillacrocodila"] = "quesadillacrocodila",
    ["quesadillo vampiro"] = "quesadillovampiro",
    ["quesadillovampiro"] = "quesadillovampiro",
    ["queso"] = "chipsoandqueso",
    ["queso date"] = "october2025",
    ["queso day"] = "21",
    ["queso month"] = "october",
    ["queso release"] = "october2025",
    ["queso release date"] = "october2025",
    ["queso release day"] = "21",
    ["queso release month"] = "october",
    ["queso release year"] = "2025",
    ["queso year"] = "2025",
    ["raccooni"] = "RaccooniJandelini",
    ["raccooni jandelini"] = "raccoonijandelini",
    ["raccoonijandelini"] = "raccoonijandelini",
    ["radioactive"] = "radioactive",
    ["radioactive date"] = "november2025",
    ["radioactive day"] = "15",
    ["radioactive month"] = "november",
    ["radioactive mutation"] = "radioactive",
    ["radioactive mutation date"] = "november2025",
    ["radioactive mutation day"] = "15",
    ["radioactive mutation month"] = "november",
    ["radioactive mutation release"] = "november2025",
    ["radioactive mutation release date"] = "november2025",
    ["radioactive mutation release day"] = "15",
    ["radioactive mutation release month"] = "november",
    ["radioactive mutation release year"] = "2025",
    ["radioactive mutation year"] = "2025",
    ["radioactive release"] = "november2025",
    ["radioactive release date"] = "november2025",
    ["radioactive release day"] = "15",
    ["radioactive release month"] = "november",
    ["radioactive release year"] = "2025",
    ["radioactive year"] = "2025",
    ["rain"] = "rain",
    ["rain trait"] = "rain",
    ["rain trait date"] = "june2025",
    ["rain trait month"] = "june",
    ["rain trait release"] = "june2025",
    ["rain trait release date"] = "june2025",
    ["rain trait release month"] = "june",
    ["rain trait release year"] = "2025",
    ["rain trait year"] = "2025",
    ["rain weather trait"] = "rain",
    ["rain weather trait date"] = "june2025",
    ["rain weather trait month"] = "june",
    ["rain weather trait release"] = "june2025",
    ["rain weather trait release date"] = "june2025",
    ["rain weather trait release month"] = "june",
    ["rain weather trait release year"] = "2025",
    ["rain weather trait year"] = "2025",
    ["rainbow fuse"] = "rainbowfuse",
    ["rainbow fuse date"] = "june2025",
    ["rainbow fuse day"] = "21",
    ["rainbow fuse machine"] = "rainbowfuse",
    ["rainbow fuse machine date"] = "june2025",
    ["rainbow fuse machine day"] = "21",
    ["rainbow fuse machine month"] = "june",
    ["rainbow fuse machine release"] = "june2025",
    ["rainbow fuse machine release date"] = "june2025",
    ["rainbow fuse machine release day"] = "21",
    ["rainbow fuse machine release month"] = "june",
    ["rainbow fuse machine release year"] = "2025",
    ["rainbow fuse machine year"] = "2025",
    ["rainbow fuse month"] = "june",
    ["rainbow fuse release"] = "june2025",
    ["rainbow fuse release date"] = "june2025",
    ["rainbow fuse release day"] = "21",
    ["rainbow fuse release month"] = "june",
    ["rainbow fuse release year"] = "2025",
    ["rainbow fuse year"] = "2025",
    ["rainbow machine"] = "rainbowmachine",
    ["rainbow machine date"] = "june2025",
    ["rainbow machine day"] = "21",
    ["rainbow machine month"] = "june",
    ["rainbow machine release"] = "june2025",
    ["rainbow machine release date"] = "june2025",
    ["rainbow machine release day"] = "21",
    ["rainbow machine release month"] = "june",
    ["rainbow machine release year"] = "2025",
    ["rainbow machine year"] = "2025",
    ["rainbow strawberry elephant exist"] = "87",
    ["rainbow strawberry elephant exist count"] = "87",
    ["rainbow strawberry elephants exist"] = "87",
    ["rainbowballoon"] = "rainbowballoon",
    ["rainbowfuse"] = "rainbowfuse",
    ["rainbowfuse date"] = "june2025",
    ["rainbowfuse day"] = "21",
    ["rainbowfuse month"] = "june",
    ["rainbowfuse release"] = "june2025",
    ["rainbowfuse release date"] = "june2025",
    ["rainbowfuse release day"] = "21",
    ["rainbowfuse release month"] = "june",
    ["rainbowfuse release year"] = "2025",
    ["rainbowfuse year"] = "2025",
    ["rainbowmachine"] = "rainbowmachine",
    ["rainbowmachine date"] = "june2025",
    ["rainbowmachine day"] = "21",
    ["rainbowmachine month"] = "june",
    ["rainbowmachine release"] = "june2025",
    ["rainbowmachine release date"] = "june2025",
    ["rainbowmachine release day"] = "21",
    ["rainbowmachine release month"] = "june",
    ["rainbowmachine release year"] = "2025",
    ["rainbowmachine year"] = "2025",
    ["raining money"] = "rainingmoney",
    ["rainingmoney"] = "rainingmoney",
    ["rarest"] = "spyderelephant",
    ["rarest base"] = "1of1",
    ["rarest base in game"] = "1of1",
    ["rarest base in the game"] = "1of1",
    ["rarest base skin"] = "1of1",
    ["rarest base skin in game"] = "1of1",
    ["rarest base skin in the game"] = "1of1",
    ["rarest brainrot"] = "spyderelephant",
    ["rarest brainrot in game"] = "spyderelephant",
    ["rarest brainrot in the game"] = "spyderelephant",
    ["rarest fuse brainrot"] = "griffin",
    ["rarest fuse machine"] = "griffin",
    ["rarest fuse machine brainrot"] = "griffin",
    ["real name"] = "sammy",
    ["recent fuse"] = "rainbowfuse",
    ["recent fuse date"] = "june2025",
    ["recent fuse day"] = "21",
    ["recent fuse month"] = "june",
    ["recent fuse release"] = "june2025",
    ["recent fuse release date"] = "june2025",
    ["recent fuse release day"] = "21",
    ["recent fuse release month"] = "june",
    ["recent fuse release year"] = "2025",
    ["recent fuse year"] = "2025",
    ["recent ritual"] = "money",
    ["red"] = "red",
    ["redballoon"] = "redballoon",
    ["reindeer"] = "reindeer",
    ["reindeer trait"] = "reindeer",
    ["reindeer trait date"] = "december2025",
    ["reindeer trait month"] = "december",
    ["reindeer trait release"] = "december2025",
    ["reindeer trait release date"] = "december2025",
    ["reindeer trait release month"] = "december",
    ["reindeer trait release year"] = "2025",
    ["reindeer trait year"] = "2025",
    ["release event order 1"] = "bloodrot",
    ["release event order 10"] = "phantom",
    ["release event order 11"] = "crystal",
    ["release event order 2"] = "candy",
    ["release event order 3"] = "lava",
    ["release event order 4"] = "galaxy",
    ["release event order 5"] = "yinyang",
    ["release event order 6"] = "radioactive",
    ["release event order 7"] = "cursed",
    ["release event order 8"] = "divine",
    ["release event order 9"] = "cyber",
    ["released last saturday"] = "orchidox",
    ["released last week"] = "orchidox",
    ["removed brainrot"] = "tungtungtungsahur",
    ["removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["reskin me"] = "sammynitruckini",
    ["reskin of me"] = "sammynitruckini",
    ["reskin of sammy"] = "sammynitruckini",
    ["reskin sammy"] = "sammynitruckini",
    ["revived fuse machine"] = "january2026",
    ["revived fuse machine date"] = "january2026",
    ["revived fuse machine day"] = "24",
    ["revived fuse machine month"] = "january",
    ["revived fuse machine release"] = "january2026",
    ["revived fuse machine release date"] = "january2026",
    ["revived fuse machine release day"] = "24",
    ["revived fuse machine release month"] = "january",
    ["revived fuse machine release year"] = "2026",
    ["revived fuse machine year"] = "2026",
    ["reward from money ritual"] = "lospuggies",
    ["reward from new ritual"] = "lospuggies",
    ["reward money"] = "lospuggies",
    ["reward of money ritual"] = "lospuggies",
    ["reward of new ritual"] = "lospuggies",
    ["rework brainrot"] = "sammynispyderini",
    ["rework brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["reworked brainrot"] = "sammynispyderini",
    ["reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["rip tombstone"] = "riptombstone",
    ["rip tombstone date"] = "october2025",
    ["rip tombstone month"] = "october",
    ["rip tombstone release"] = "october2025",
    ["rip tombstone release date"] = "october2025",
    ["rip tombstone release month"] = "october",
    ["rip tombstone release year"] = "2025",
    ["rip tombstone trait"] = "riptombstone",
    ["rip tombstone trait date"] = "october2025",
    ["rip tombstone trait month"] = "october",
    ["rip tombstone trait release"] = "october2025",
    ["rip tombstone trait release date"] = "october2025",
    ["rip tombstone trait release month"] = "october",
    ["rip tombstone trait release year"] = "2025",
    ["rip tombstone trait year"] = "2025",
    ["rip tombstone year"] = "2025",
    ["riptombstone"] = "riptombstone",
    ["ritual added today"] = "money",
    ["ritual today"] = "money",
    ["rng machine"] = "august2026",
    ["rng machine date"] = "august2026",
    ["rng machine day"] = "8",
    ["rng machine month"] = "august",
    ["rng machine release"] = "august2026",
    ["rng machine release date"] = "august2026",
    ["rng machine release day"] = "8",
    ["rng machine release month"] = "august",
    ["rng machine release year"] = "2026",
    ["rng machine year"] = "2026",
    ["roblox skin color"] = "yellow",
    ["rose"] = "rose",
    ["sab created"] = "may2025",
    ["sab created date"] = "may2025",
    ["sab created day"] = "16",
    ["sab created month"] = "may",
    ["sab created release"] = "may2025",
    ["sab created release date"] = "may2025",
    ["sab created release day"] = "16",
    ["sab created release month"] = "may",
    ["sab created release year"] = "2025",
    ["sab created year"] = "2025",
    ["sab day"] = "16",
    ["sab game release"] = "may2025",
    ["sab game release date"] = "may2025",
    ["sab game release day"] = "16",
    ["sab game release month"] = "may",
    ["sab game release release"] = "may2025",
    ["sab game release release date"] = "may2025",
    ["sab game release release day"] = "16",
    ["sab game release release month"] = "may",
    ["sab game release release year"] = "2025",
    ["sab game release year"] = "2025",
    ["sab launched"] = "may2025",
    ["sab launched date"] = "may2025",
    ["sab launched day"] = "16",
    ["sab launched month"] = "may",
    ["sab launched release"] = "may2025",
    ["sab launched release date"] = "may2025",
    ["sab launched release day"] = "16",
    ["sab launched release month"] = "may",
    ["sab launched release year"] = "2025",
    ["sab launched year"] = "2025",
    ["sab made"] = "may2025",
    ["sab made date"] = "may2025",
    ["sab made day"] = "16",
    ["sab made month"] = "may",
    ["sab made release"] = "may2025",
    ["sab made release date"] = "may2025",
    ["sab made release day"] = "16",
    ["sab made release month"] = "may",
    ["sab made release year"] = "2025",
    ["sab made year"] = "2025",
    ["sab month"] = "may",
    ["sab release"] = "may2025",
    ["sab release date"] = "may2025",
    ["sab release day"] = "16",
    ["sab release month"] = "may",
    ["sab release release"] = "may2025",
    ["sab release release date"] = "may2025",
    ["sab release release day"] = "16",
    ["sab release release month"] = "may",
    ["sab release release year"] = "2025",
    ["sab release year"] = "2025",
    ["sab released"] = "may2025",
    ["sab released date"] = "may2025",
    ["sab released day"] = "16",
    ["sab released month"] = "may",
    ["sab released release"] = "may2025",
    ["sab released release date"] = "may2025",
    ["sab released release day"] = "16",
    ["sab released release month"] = "may",
    ["sab released release year"] = "2025",
    ["sab released year"] = "2025",
    ["sab year"] = "2025",
    ["sammy"] = "sammy",
    ["sammy 2nd name"] = "brakta",
    ["sammy avatar color"] = "red",
    ["sammy began making games on roblox in"] = "2013",
    ["sammy began making games on roblox in 2013"] = "2013",
    ["sammy began making games on roblox in 2013 release year"] = "2013",
    ["sammy began making games on roblox in 2013 year"] = "2013",
    ["sammy began making games on roblox in release year"] = "2013",
    ["sammy began making games on roblox in year"] = "2013",
    ["sammy brainrot"] = "meowl",
    ["sammy brakta"] = "brakta",
    ["sammy car color"] = "red",
    ["sammy cat"] = "nova",
    ["sammy cat name"] = "nova",
    ["sammy dog"] = "rocky",
    ["sammy dog name"] = "rocky",
    ["sammy enemy"] = "jandel",
    ["sammy fav mutation"] = "galaxy",
    ["sammy fav mutation date"] = "august2025",
    ["sammy fav mutation day"] = "23",
    ["sammy fav mutation month"] = "august",
    ["sammy fav mutation release"] = "august2025",
    ["sammy fav mutation release date"] = "august2025",
    ["sammy fav mutation release day"] = "23",
    ["sammy fav mutation release month"] = "august",
    ["sammy fav mutation release year"] = "2025",
    ["sammy fav mutation year"] = "2025",
    ["sammy fav number"] = "67",
    ["sammy favorite game"] = "fortnite",
    ["sammy favorite game is fortnite"] = "fortnite",
    ["sammy favorite mutation"] = "galaxy",
    ["sammy favorite mutation date"] = "august2025",
    ["sammy favorite mutation day"] = "23",
    ["sammy favorite mutation month"] = "august",
    ["sammy favorite mutation release"] = "august2025",
    ["sammy favorite mutation release date"] = "august2025",
    ["sammy favorite mutation release day"] = "23",
    ["sammy favorite mutation release month"] = "august",
    ["sammy favorite mutation release year"] = "2025",
    ["sammy favorite mutation year"] = "2025",
    ["sammy favorite number"] = "67",
    ["sammy favorite visual mutation for meowl"] = "cyber",
    ["sammy favorite visual mutation for meowl date"] = "april2026",
    ["sammy favorite visual mutation for meowl day"] = "18",
    ["sammy favorite visual mutation for meowl month"] = "april",
    ["sammy favorite visual mutation for meowl release"] = "april2026",
    ["sammy favorite visual mutation for meowl release date"] = "april2026",
    ["sammy favorite visual mutation for meowl release day"] = "18",
    ["sammy favorite visual mutation for meowl release month"] = "april",
    ["sammy favorite visual mutation for meowl release year"] = "2026",
    ["sammy favorite visual mutation for meowl year"] = "2026",
    ["sammy favourite game"] = "fortnite",
    ["sammy favourite game is fortnite"] = "fortnite",
    ["sammy favourite mutation"] = "galaxy",
    ["sammy favourite mutation date"] = "august2025",
    ["sammy favourite mutation day"] = "23",
    ["sammy favourite mutation month"] = "august",
    ["sammy favourite mutation release"] = "august2025",
    ["sammy favourite mutation release date"] = "august2025",
    ["sammy favourite mutation release day"] = "23",
    ["sammy favourite mutation release month"] = "august",
    ["sammy favourite mutation release year"] = "2025",
    ["sammy favourite mutation year"] = "2025",
    ["sammy favourite number"] = "67",
    ["sammy first game"] = "crabgame",
    ["sammy hair color"] = "black",
    ["sammy hair colour"] = "black",
    ["sammy hated group"] = "secretverse",
    ["sammy hated studio"] = "secretverse",
    ["sammy is a competitive player at"] = "valorant",
    ["sammy is a competitive player at valorant"] = "valorant",
    ["sammy is competitive player at"] = "valorant",
    ["sammy is competitive player at valorant"] = "valorant",
    ["sammy is competitive player at valorant his favorite game is fortnite"] = "valorant",
    ["sammy is competitive player at valorant his favourite game is fortnite"] = "valorant",
    ["sammy last name"] = "brakta",
    ["sammy least fav game"] = "growagarden",
    ["sammy least fav group"] = "secretverse",
    ["sammy least fav person"] = "secretlokii",
    ["sammy least fav studio"] = "secretverse",
    ["sammy least favorite game"] = "growagarden",
    ["sammy least favorite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammy least favorite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammy least favorite group"] = "secretverse",
    ["sammy least favorite person"] = "secretlokii",
    ["sammy least favorite studio"] = "secretverse",
    ["sammy least favourite game"] = "growagarden",
    ["sammy least favourite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammy least favourite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammy least favourite group"] = "secretverse",
    ["sammy least favourite person"] = "secretlokii",
    ["sammy least favourite studio"] = "secretverse",
    ["sammy loves to play"] = "fortnite",
    ["sammy middle name"] = "brakta",
    ["sammy name"] = "sammy",
    ["sammy number"] = "67",
    ["sammy pet"] = "rocky",
    ["sammy pet name"] = "rocky",
    ["sammy real"] = "sammy",
    ["sammy roblox avatar color"] = "red",
    ["sammy second name"] = "brakta",
    ["sammy surname"] = "brakta",
    ["sammy truckini"] = "sammynitruckini",
    ["sammy worst person"] = "secretlokii",
    ["sammyni spyderini"] = "sammynispyderini",
    ["sammyni spyderini and unclito samito and gattatino nyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammyni spyderini unclito samito gattatino nyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammyni truckini"] = "sammynitruckini",
    ["sammynispyderini"] = "sammynispyderini",
    ["sammynispyderiniunclitosamitogattatinonyanino"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["sammynitruckini"] = "sammynitruckini",
    ["sammys 2nd name"] = "brakta",
    ["sammys cat"] = "nova",
    ["sammys cat name"] = "nova",
    ["sammys dog"] = "rocky",
    ["sammys dog name"] = "rocky",
    ["sammys dogs name"] = "rocky",
    ["sammys fav number"] = "67",
    ["sammys favorite game"] = "fortnite",
    ["sammys favorite mutation"] = "galaxy",
    ["sammys favorite mutation date"] = "august2025",
    ["sammys favorite mutation day"] = "23",
    ["sammys favorite mutation month"] = "august",
    ["sammys favorite mutation release"] = "august2025",
    ["sammys favorite mutation release date"] = "august2025",
    ["sammys favorite mutation release day"] = "23",
    ["sammys favorite mutation release month"] = "august",
    ["sammys favorite mutation release year"] = "2025",
    ["sammys favorite mutation year"] = "2025",
    ["sammys favorite number"] = "67",
    ["sammys favorite visual mutation for meowl"] = "cyber",
    ["sammys favorite visual mutation for meowl date"] = "april2026",
    ["sammys favorite visual mutation for meowl day"] = "18",
    ["sammys favorite visual mutation for meowl month"] = "april",
    ["sammys favorite visual mutation for meowl release"] = "april2026",
    ["sammys favorite visual mutation for meowl release date"] = "april2026",
    ["sammys favorite visual mutation for meowl release day"] = "18",
    ["sammys favorite visual mutation for meowl release month"] = "april",
    ["sammys favorite visual mutation for meowl release year"] = "2026",
    ["sammys favorite visual mutation for meowl year"] = "2026",
    ["sammys favourite game"] = "fortnite",
    ["sammys favourite mutation"] = "galaxy",
    ["sammys favourite mutation date"] = "august2025",
    ["sammys favourite mutation day"] = "23",
    ["sammys favourite mutation month"] = "august",
    ["sammys favourite mutation release"] = "august2025",
    ["sammys favourite mutation release date"] = "august2025",
    ["sammys favourite mutation release day"] = "23",
    ["sammys favourite mutation release month"] = "august",
    ["sammys favourite mutation release year"] = "2025",
    ["sammys favourite mutation year"] = "2025",
    ["sammys favourite number"] = "67",
    ["sammys hair color"] = "black",
    ["sammys hair colour"] = "black",
    ["sammys hated group"] = "secretverse",
    ["sammys hated studio"] = "secretverse",
    ["sammys last name"] = "brakta",
    ["sammys least favorite game"] = "growagarden",
    ["sammys least favorite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammys least favorite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammys least favorite group"] = "secretverse",
    ["sammys least favorite person"] = "secretlokii",
    ["sammys least favorite studio"] = "secretverse",
    ["sammys least favourite game"] = "growagarden",
    ["sammys least favourite game is 1 speed keyboard escape"] = "1speedkeyboardescape",
    ["sammys least favourite game is 1speedkeyboardescape"] = "1speedkeyboardescape",
    ["sammys least favourite group"] = "secretverse",
    ["sammys least favourite person"] = "secretlokii",
    ["sammys least favourite studio"] = "secretverse",
    ["sammys middle name"] = "brakta",
    ["sammys pet"] = "rocky",
    ["sammys pet name"] = "rocky",
    ["sammys second name"] = "brakta",
    ["sammys surname"] = "brakta",
    ["sammys worst person"] = "secretlokii",
    ["sammytruckini"] = "sammynitruckini",
    ["santa fuse"] = "santafuse",
    ["santa fuse date"] = "december2025",
    ["santa fuse day"] = "6",
    ["santa fuse month"] = "december",
    ["santa fuse release"] = "december2025",
    ["santa fuse release date"] = "december2025",
    ["santa fuse release day"] = "6",
    ["santa fuse release month"] = "december",
    ["santa fuse release year"] = "2025",
    ["santa fuse year"] = "2025",
    ["santa hat trait"] = "santahat",
    ["santa hat trait date"] = "december2025",
    ["santa hat trait month"] = "december",
    ["santa hat trait release"] = "december2025",
    ["santa hat trait release date"] = "december2025",
    ["santa hat trait release month"] = "december",
    ["santa hat trait release year"] = "2025",
    ["santa hat trait year"] = "2025",
    ["santa machine"] = "santafuse",
    ["santa machine date"] = "december2025",
    ["santa machine day"] = "6",
    ["santa machine month"] = "december",
    ["santa machine release"] = "december2025",
    ["santa machine release date"] = "december2025",
    ["santa machine release day"] = "6",
    ["santa machine release month"] = "december",
    ["santa machine release year"] = "2025",
    ["santa machine year"] = "2025",
    ["santafuse"] = "santafuse",
    ["santahat"] = "santahat",
    ["santahat trait"] = "santahat",
    ["santahat trait date"] = "december2025",
    ["santahat trait month"] = "december",
    ["santahat trait release"] = "december2025",
    ["santahat trait release date"] = "december2025",
    ["santahat trait release month"] = "december",
    ["santahat trait release year"] = "2025",
    ["santahat trait year"] = "2025",
    ["santas fuse"] = "santafuse",
    ["santas fuse date"] = "december2025",
    ["santas fuse day"] = "6",
    ["santas fuse machine"] = "santafuse",
    ["santas fuse machine date"] = "december2025",
    ["santas fuse machine day"] = "6",
    ["santas fuse machine month"] = "december",
    ["santas fuse machine release"] = "december2025",
    ["santas fuse machine release date"] = "december2025",
    ["santas fuse machine release day"] = "6",
    ["santas fuse machine release month"] = "december",
    ["santas fuse machine release year"] = "2025",
    ["santas fuse machine year"] = "2025",
    ["santas fuse month"] = "december",
    ["santas fuse release"] = "december2025",
    ["santas fuse release date"] = "december2025",
    ["santas fuse release day"] = "6",
    ["santas fuse release month"] = "december",
    ["santas fuse release year"] = "2025",
    ["santas fuse year"] = "2025",
    ["season"] = "autumn",
    ["season currently"] = "autumn",
    ["season in"] = "autumn",
    ["season suffering"] = "autumn",
    ["season we are currently in"] = "autumn",
    ["season we are currently in is"] = "autumn",
    ["season we are in"] = "autumn",
    ["season we are suffering"] = "autumn",
    ["season we are suffering is"] = "autumn",
    ["second best"] = "strawberryelephant",
    ["second best brainrot"] = "strawberryelephant",
    ["second best brainrot in game"] = "strawberryelephant",
    ["second best brainrot in the game"] = "strawberryelephant",
    ["second best taco merchant"] = "nachorilla",
    ["second brainrot that got removed"] = "crocidilopenisini",
    ["second brainrot that was reworked"] = "unclitosamito",
    ["second fuse"] = "witchfuse",
    ["second fuse date"] = "october2025",
    ["second fuse day"] = "11",
    ["second fuse machine"] = "witchfuse",
    ["second fuse machine date"] = "october2025",
    ["second fuse machine day"] = "11",
    ["second fuse machine month"] = "october",
    ["second fuse machine release"] = "october2025",
    ["second fuse machine release date"] = "october2025",
    ["second fuse machine release day"] = "11",
    ["second fuse machine release month"] = "october",
    ["second fuse machine release year"] = "2025",
    ["second fuse machine year"] = "2025",
    ["second fuse month"] = "october",
    ["second fuse release"] = "october2025",
    ["second fuse release date"] = "october2025",
    ["second fuse release day"] = "11",
    ["second fuse release month"] = "october",
    ["second fuse release year"] = "2025",
    ["second fuse year"] = "2025",
    ["second name"] = "brakta",
    ["second name of sammy"] = "brakta",
    ["second name of sammy is"] = "brakta",
    ["second name of sammy is brakta"] = "brakta",
    ["second name of sammys"] = "brakta",
    ["second og"] = "meowl",
    ["second og added"] = "meowl",
    ["second og added in sab"] = "meowl",
    ["second og added in the game"] = "meowl",
    ["second og added to sab"] = "meowl",
    ["second og added to the game"] = "meowl",
    ["second og brainrot"] = "meowl",
    ["second og in sab"] = "meowl",
    ["second og in the game"] = "meowl",
    ["second removed brainrot"] = "crocidilopenisini",
    ["second reworked brainrot"] = "unclitosamito",
    ["second taco merchant"] = "nachorilla",
    ["secret brainrot"] = "lavaccasaturnosaturnita",
    ["secret loki"] = "secretlokii",
    ["secret lokii"] = "secretlokii",
    ["secret lucky block"] = "july2025",
    ["secret lucky block date"] = "july2025",
    ["secret lucky block day"] = "12",
    ["secret lucky block month"] = "july",
    ["secret lucky block release"] = "july2025",
    ["secret lucky block release date"] = "july2025",
    ["secret lucky block release day"] = "12",
    ["secret lucky block release month"] = "july",
    ["secret lucky block release year"] = "2025",
    ["secret lucky block year"] = "2025",
    ["secret sab"] = "lavaccasaturnosaturnita",
    ["secret steal"] = "strawberryelephant",
    ["secret sub"] = "lavaccasaturnosaturnita",
    ["secretloki"] = "secretlokii",
    ["secretlokii"] = "secretlokii",
    ["secretverse"] = "secretverse",
    ["secretverse studio"] = "secretverse",
    ["secretversestudio"] = "secretverse",
    ["serpent"] = "hydraserpent",
    ["setup"] = "windows11",
    ["shark"] = "shark",
    ["shark trait"] = "shark",
    ["shark trait date"] = "june2025",
    ["shark trait month"] = "june",
    ["shark trait release"] = "june2025",
    ["shark trait release date"] = "june2025",
    ["shark trait release month"] = "june",
    ["shark trait release year"] = "2025",
    ["shark trait year"] = "2025",
    ["sharkfin"] = "sharkfin",
    ["shirt color"] = "red",
    ["signore"] = "signorecarapace",
    ["signore carapace color"] = "white",
    ["signore carapace suit color"] = "blue",
    ["signorecarapace"] = "white",
    ["silver"] = "silver",
    ["singer"] = "drake",
    ["sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["sixth brainrot based off mythical creature"] = "hydraserpent",
    ["sixth brainrot based off of a mythical creature"] = "hydraserpent",
    ["sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["sixth brainrot based on mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based off of a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["sixth brainrot to be based on mythical creature"] = "hydraserpent",
    ["sixth mythical"] = "hydraserpent",
    ["sixth mythical brainrot"] = "hydraserpent",
    ["sixth mythical creature"] = "hydraserpent",
    ["sixth mythical creature brainrot"] = "hydraserpent",
    ["sixth og"] = "spyderelephant",
    ["sixth og brainrot"] = "spyderelephant",
    ["skeleton"] = "skeleton",
    ["skeleton trait"] = "skeleton",
    ["skeleton trait date"] = "september2025",
    ["skeleton trait day"] = "13",
    ["skeleton trait month"] = "september",
    ["skeleton trait release"] = "september2025",
    ["skeleton trait release date"] = "september2025",
    ["skeleton trait release day"] = "13",
    ["skeleton trait release month"] = "september",
    ["skeleton trait release year"] = "2025",
    ["skeleton trait year"] = "2025",
    ["skibidi"] = "skibidi",
    ["skibidi toilet added"] = "december2025",
    ["skibidi toilet color"] = "white",
    ["skibidi toilet date"] = "december2025",
    ["skibidi toilet day"] = "1",
    ["skibidi toilet month"] = "december",
    ["skibidi toilet release"] = "december2025",
    ["skibidi toilet release date"] = "december2025",
    ["skibidi toilet release day"] = "1",
    ["skibidi toilet release month"] = "december",
    ["skibidi toilet release year"] = "2025",
    ["skibidi toilet released"] = "december2025",
    ["skibidi toilet year"] = "2025",
    ["skibidi trait"] = "skibidi",
    ["skibidi trait date"] = "june2025",
    ["skibidi trait month"] = "june",
    ["skibidi trait release"] = "june2025",
    ["skibidi trait release date"] = "june2025",
    ["skibidi trait release month"] = "june",
    ["skibidi trait release year"] = "2025",
    ["skibidi trait year"] = "2025",
    ["skibiditoilet"] = "skibiditoilet",
    ["skibiditoilet date"] = "december2025",
    ["skibiditoilet day"] = "1",
    ["skibiditoilet month"] = "december",
    ["skibiditoilet release"] = "december2025",
    ["skibiditoilet release date"] = "december2025",
    ["skibiditoilet release day"] = "1",
    ["skibiditoilet release month"] = "december",
    ["skibiditoilet release year"] = "2025",
    ["skibiditoilet year"] = "2025",
    ["skin color"] = "yellow",
    ["sleepy"] = "sleepy",
    ["sleepy trait"] = "sleepy",
    ["snake brainrot"] = "hydraserpent",
    ["snake brainrot his name"] = "hydraserpent",
    ["snake brainrot name"] = "hydraserpent",
    ["snake brainrots name"] = "hydraserpent",
    ["snow"] = "snow",
    ["snow trait"] = "snow",
    ["snow trait date"] = "june2025",
    ["snow trait month"] = "june",
    ["snow trait release"] = "june2025",
    ["snow trait release date"] = "june2025",
    ["snow trait release month"] = "june",
    ["snow trait release year"] = "2025",
    ["snow trait year"] = "2025",
    ["snow weather trait"] = "snow",
    ["snow weather trait date"] = "june2025",
    ["snow weather trait month"] = "june",
    ["snow weather trait release"] = "june2025",
    ["snow weather trait release date"] = "june2025",
    ["snow weather trait release month"] = "june",
    ["snow weather trait release year"] = "2025",
    ["snow weather trait year"] = "2025",
    ["snowy trait"] = "snow",
    ["snowy trait date"] = "june2025",
    ["snowy trait month"] = "june",
    ["snowy trait release"] = "june2025",
    ["snowy trait release date"] = "june2025",
    ["snowy trait release month"] = "june",
    ["snowy trait release year"] = "2025",
    ["snowy trait year"] = "2025",
    ["solar flare trait"] = "fire",
    ["solar flare trait date"] = "june2025",
    ["solar flare trait month"] = "june",
    ["solar flare trait release"] = "june2025",
    ["solar flare trait release date"] = "june2025",
    ["solar flare trait release month"] = "june",
    ["solar flare trait release year"] = "2025",
    ["solar flare trait year"] = "2025",
    ["song"] = "drake",
    ["spaghetti tualetti"] = "spaghettitualetti",
    ["spaghettitualetti"] = "spaghettitualetti",
    ["spain"] = "spain",
    ["spain event trait"] = "bull",
    ["spain event trait date"] = "july2026",
    ["spain event trait day"] = "25",
    ["spain event trait month"] = "july",
    ["spain event trait release"] = "july2026",
    ["spain event trait release date"] = "july2026",
    ["spain event trait release day"] = "25",
    ["spain event trait release month"] = "july",
    ["spain event trait release year"] = "2026",
    ["spain event trait year"] = "2026",
    ["spain trait"] = "bull",
    ["spain trait date"] = "july2026",
    ["spain trait day"] = "25",
    ["spain trait month"] = "july",
    ["spain trait release"] = "july2026",
    ["spain trait release date"] = "july2026",
    ["spain trait release day"] = "25",
    ["spain trait release month"] = "july",
    ["spain trait release year"] = "2026",
    ["spain trait year"] = "2026",
    ["spider"] = "spider",
    ["spiderelephant"] = "spyderelephant",
    ["spyder"] = "SpyderElephant",
    ["spyder chain"] = "spyderchain",
    ["spyder elephant added"] = "may2026",
    ["spyder elephant color"] = "gray",
    ["spyder elephant date"] = "may2026",
    ["spyder elephant day"] = "1",
    ["spyder elephant material"] = "silver",
    ["spyder elephant month"] = "may",
    ["spyder elephant release"] = "may2026",
    ["spyder elephant release date"] = "may2026",
    ["spyder elephant release day"] = "1",
    ["spyder elephant release month"] = "may",
    ["spyder elephant release year"] = "2026",
    ["spyder elephant released"] = "may2026",
    ["spyder elephant year"] = "2026",
    ["spyderchain"] = "spyderchain",
    ["spyderelephant"] = "spyderelephant",
    ["spyderelephant date"] = "may2026",
    ["spyderelephant day"] = "1",
    ["spyderelephant month"] = "may",
    ["spyderelephant release"] = "may2026",
    ["spyderelephant release date"] = "may2026",
    ["spyderelephant release day"] = "1",
    ["spyderelephant release month"] = "may",
    ["spyderelephant release year"] = "2026",
    ["spyderelephant year"] = "2026",
    ["starfall"] = "starfall",
    ["starfall trait"] = "starfall",
    ["starfall trait date"] = "june2025",
    ["starfall trait month"] = "june",
    ["starfall trait release"] = "june2025",
    ["starfall trait release date"] = "june2025",
    ["starfall trait release month"] = "june",
    ["starfall trait release year"] = "2025",
    ["starfall trait year"] = "2025",
    ["starfall weather trait"] = "starfall",
    ["starfall weather trait date"] = "june2025",
    ["starfall weather trait month"] = "june",
    ["starfall weather trait release"] = "june2025",
    ["starfall weather trait release date"] = "june2025",
    ["starfall weather trait release month"] = "june",
    ["starfall weather trait release year"] = "2025",
    ["starfall weather trait year"] = "2025",
    ["started making games"] = "2013",
    ["started making games in roblox"] = "2013",
    ["started making games in roblox release year"] = "2013",
    ["started making games in roblox year"] = "2013",
    ["started making games on roblox"] = "2013",
    ["started making games on roblox release year"] = "2013",
    ["started making games on roblox year"] = "2013",
    ["started making games release year"] = "2013",
    ["started making games year"] = "2013",
    ["steak"] = "steak",
    ["steal a brainrot created"] = "may2025",
    ["steal a brainrot created date"] = "may2025",
    ["steal a brainrot created day"] = "16",
    ["steal a brainrot created month"] = "may",
    ["steal a brainrot created release"] = "may2025",
    ["steal a brainrot created release date"] = "may2025",
    ["steal a brainrot created release day"] = "16",
    ["steal a brainrot created release month"] = "may",
    ["steal a brainrot created release year"] = "2025",
    ["steal a brainrot created year"] = "2025",
    ["steal a brainrot game"] = "may2025",
    ["steal a brainrot game date"] = "may2025",
    ["steal a brainrot game day"] = "16",
    ["steal a brainrot game month"] = "may",
    ["steal a brainrot game release"] = "may2025",
    ["steal a brainrot game release date"] = "may2025",
    ["steal a brainrot game release day"] = "16",
    ["steal a brainrot game release month"] = "may",
    ["steal a brainrot game release year"] = "2025",
    ["steal a brainrot game year"] = "2025",
    ["steal a brainrot launched"] = "may2025",
    ["steal a brainrot launched date"] = "may2025",
    ["steal a brainrot launched day"] = "16",
    ["steal a brainrot launched month"] = "may",
    ["steal a brainrot launched release"] = "may2025",
    ["steal a brainrot launched release date"] = "may2025",
    ["steal a brainrot launched release day"] = "16",
    ["steal a brainrot launched release month"] = "may",
    ["steal a brainrot launched release year"] = "2025",
    ["steal a brainrot launched year"] = "2025",
    ["steal a brainrot made"] = "may2025",
    ["steal a brainrot made date"] = "may2025",
    ["steal a brainrot made day"] = "16",
    ["steal a brainrot made month"] = "may",
    ["steal a brainrot made release"] = "may2025",
    ["steal a brainrot made release date"] = "may2025",
    ["steal a brainrot made release day"] = "16",
    ["steal a brainrot made release month"] = "may",
    ["steal a brainrot made release year"] = "2025",
    ["steal a brainrot made year"] = "2025",
    ["steal a brainrot release"] = "may2025",
    ["steal a brainrot release date"] = "may2025",
    ["steal a brainrot release day"] = "16",
    ["steal a brainrot release month"] = "may",
    ["steal a brainrot release release"] = "may2025",
    ["steal a brainrot release release date"] = "may2025",
    ["steal a brainrot release release day"] = "16",
    ["steal a brainrot release release month"] = "may",
    ["steal a brainrot release release year"] = "2025",
    ["steal a brainrot release year"] = "2025",
    ["steal a brainrot released"] = "may2025",
    ["steal a brainrot released date"] = "may2025",
    ["steal a brainrot released day"] = "16",
    ["steal a brainrot released month"] = "may",
    ["steal a brainrot released release"] = "may2025",
    ["steal a brainrot released release date"] = "may2025",
    ["steal a brainrot released release day"] = "16",
    ["steal a brainrot released release month"] = "may",
    ["steal a brainrot released release year"] = "2025",
    ["steal a brainrot released year"] = "2025",
    ["strawberry"] = "StrawberryElephant",
    ["strawberry elephant added"] = "august2025",
    ["strawberry elephant base exist"] = "1277",
    ["strawberry elephant color"] = "red",
    ["strawberry elephant crystal exist"] = "1",
    ["strawberry elephant date"] = "august2025",
    ["strawberry elephant day"] = "1",
    ["strawberry elephant diamond exist"] = "263",
    ["strawberry elephant exist"] = "2348",
    ["strawberry elephant exist count"] = "2348",
    ["strawberry elephant exists"] = "2348",
    ["strawberry elephant gold exist"] = "565",
    ["strawberry elephant gold mutation exist count"] = "565",
    ["strawberry elephant month"] = "august",
    ["strawberry elephant normal exist"] = "1277",
    ["strawberry elephant rainbow exist"] = "87",
    ["strawberry elephant release"] = "august2025",
    ["strawberry elephant release date"] = "august2025",
    ["strawberry elephant release day"] = "1",
    ["strawberry elephant release month"] = "august",
    ["strawberry elephant release year"] = "2025",
    ["strawberry elephant released"] = "august2025",
    ["strawberry elephant total exist"] = "2348",
    ["strawberry elephant total exist count"] = "2348",
    ["strawberry elephant year"] = "2025",
    ["strawberry elephants base exist"] = "1277",
    ["strawberry elephants crystal exist"] = "1",
    ["strawberry elephants diamond exist"] = "263",
    ["strawberry elephants exist"] = "2348",
    ["strawberry elephants exist count"] = "2348",
    ["strawberry elephants exists"] = "2348",
    ["strawberry elephants gold exist"] = "565",
    ["strawberry elephants normal exist"] = "1277",
    ["strawberry elephants rainbow exist"] = "87",
    ["strawberry elephants total exist"] = "2348",
    ["strawberry elephants total exist count"] = "2348",
    ["strawberryelephant"] = "strawberryelephant",
    ["strawberryelephant date"] = "august2025",
    ["strawberryelephant day"] = "1",
    ["strawberryelephant month"] = "august",
    ["strawberryelephant release"] = "august2025",
    ["strawberryelephant release date"] = "august2025",
    ["strawberryelephant release day"] = "1",
    ["strawberryelephant release month"] = "august",
    ["strawberryelephant release year"] = "2025",
    ["strawberryelephant year"] = "2025",
    ["strongest brainrot"] = "lupaandlipa",
    ["strongest brainrot added"] = "lupaandlipa",
    ["strongest brainrot added date"] = "august2026",
    ["strongest brainrot added day"] = "22",
    ["strongest brainrot added last saturday"] = "orchidox",
    ["strongest brainrot added last week"] = "orchidox",
    ["strongest brainrot added month"] = "august",
    ["strongest brainrot added recently"] = "lupaandlipa",
    ["strongest brainrot added recently date"] = "august2026",
    ["strongest brainrot added recently day"] = "22",
    ["strongest brainrot added recently month"] = "august",
    ["strongest brainrot added recently release"] = "august2026",
    ["strongest brainrot added recently release date"] = "august2026",
    ["strongest brainrot added recently release day"] = "22",
    ["strongest brainrot added recently release month"] = "august",
    ["strongest brainrot added recently release year"] = "2026",
    ["strongest brainrot added recently year"] = "2026",
    ["strongest brainrot added release"] = "august2026",
    ["strongest brainrot added release date"] = "august2026",
    ["strongest brainrot added release day"] = "22",
    ["strongest brainrot added release month"] = "august",
    ["strongest brainrot added release year"] = "2026",
    ["strongest brainrot added year"] = "2026",
    ["strongest brainrot recently"] = "lupaandlipa",
    ["strongest brainrot recently date"] = "august2026",
    ["strongest brainrot recently day"] = "22",
    ["strongest brainrot recently month"] = "august",
    ["strongest brainrot recently release"] = "august2026",
    ["strongest brainrot recently release date"] = "august2026",
    ["strongest brainrot recently release day"] = "22",
    ["strongest brainrot recently release month"] = "august",
    ["strongest brainrot recently release year"] = "2026",
    ["strongest brainrot recently year"] = "2026",
    ["strongest brainrot released last saturday"] = "orchidox",
    ["strongest brainrot released last week"] = "orchidox",
    ["strongest brainrot released recently"] = "lupaandlipa",
    ["strongest brainrot released recently date"] = "august2026",
    ["strongest brainrot released recently day"] = "22",
    ["strongest brainrot released recently month"] = "august",
    ["strongest brainrot released recently release"] = "august2026",
    ["strongest brainrot released recently release date"] = "august2026",
    ["strongest brainrot released recently release day"] = "22",
    ["strongest brainrot released recently release month"] = "august",
    ["strongest brainrot released recently release year"] = "2026",
    ["strongest brainrot released recently year"] = "2026",
    ["strongest brainrot that was added"] = "lupaandlipa",
    ["strongest brainrot that was added date"] = "august2026",
    ["strongest brainrot that was added day"] = "22",
    ["strongest brainrot that was added month"] = "august",
    ["strongest brainrot that was added recently"] = "lupaandlipa",
    ["strongest brainrot that was added recently date"] = "august2026",
    ["strongest brainrot that was added recently day"] = "22",
    ["strongest brainrot that was added recently month"] = "august",
    ["strongest brainrot that was added recently release"] = "august2026",
    ["strongest brainrot that was added recently release date"] = "august2026",
    ["strongest brainrot that was added recently release day"] = "22",
    ["strongest brainrot that was added recently release month"] = "august",
    ["strongest brainrot that was added recently release year"] = "2026",
    ["strongest brainrot that was added recently year"] = "2026",
    ["strongest brainrot that was added release"] = "august2026",
    ["strongest brainrot that was added release date"] = "august2026",
    ["strongest brainrot that was added release day"] = "22",
    ["strongest brainrot that was added release month"] = "august",
    ["strongest brainrot that was added release year"] = "2026",
    ["strongest brainrot that was added year"] = "2026",
    ["strongest brainrot that was released recently"] = "lupaandlipa",
    ["strongest brainrot that was released recently date"] = "august2026",
    ["strongest brainrot that was released recently day"] = "22",
    ["strongest brainrot that was released recently month"] = "august",
    ["strongest brainrot that was released recently release"] = "august2026",
    ["strongest brainrot that was released recently release date"] = "august2026",
    ["strongest brainrot that was released recently release day"] = "22",
    ["strongest brainrot that was released recently release month"] = "august",
    ["strongest brainrot that was released recently release year"] = "2026",
    ["strongest brainrot that was released recently year"] = "2026",
    ["strongest mutation"] = "crystal",
    ["studio hate"] = "secretverse",
    ["studio hate most"] = "secretverse",
    ["studio hates"] = "secretverse",
    ["studio hates most"] = "secretverse",
    ["studio i hate"] = "secretverse",
    ["studio i hate most"] = "secretverse",
    ["studio i hate the most"] = "secretverse",
    ["studio sammy hates"] = "secretverse",
    ["studio sammy hates most"] = "secretverse",
    ["studio sammy hates the most"] = "secretverse",
    ["suffering season"] = "autumn",
    ["summer"] = "summer",
    ["summer fuse"] = "summerfuse",
    ["summer fuse date"] = "may2026",
    ["summer fuse day"] = "23",
    ["summer fuse machine"] = "summerfuse",
    ["summer fuse machine date"] = "may2026",
    ["summer fuse machine day"] = "23",
    ["summer fuse machine month"] = "may",
    ["summer fuse machine release"] = "may2026",
    ["summer fuse machine release date"] = "may2026",
    ["summer fuse machine release day"] = "23",
    ["summer fuse machine release month"] = "may",
    ["summer fuse machine release year"] = "2026",
    ["summer fuse machine year"] = "2026",
    ["summer fuse month"] = "may",
    ["summer fuse release"] = "may2026",
    ["summer fuse release date"] = "may2026",
    ["summer fuse release day"] = "23",
    ["summer fuse release month"] = "may",
    ["summer fuse release year"] = "2026",
    ["summer fuse year"] = "2026",
    ["summerfuse"] = "summerfuse",
    ["summeroceandragon"] = "dragonaquanini",
    ["surname"] = "brakta",
    ["syrup"] = "pancakeandsyrup",
    ["taco"] = "taco",
    ["taco block"] = "september2025",
    ["taco block date"] = "september2025",
    ["taco block day"] = "16",
    ["taco block month"] = "september",
    ["taco block release"] = "september2025",
    ["taco block release date"] = "september2025",
    ["taco block release day"] = "16",
    ["taco block release month"] = "september",
    ["taco block release year"] = "2025",
    ["taco block year"] = "2025",
    ["taco blocks"] = "november2025",
    ["taco blocks date"] = "november2025",
    ["taco blocks day"] = "18",
    ["taco blocks month"] = "november",
    ["taco blocks release"] = "november2025",
    ["taco blocks release date"] = "november2025",
    ["taco blocks release day"] = "18",
    ["taco blocks release month"] = "november",
    ["taco blocks release year"] = "2025",
    ["taco blocks year"] = "2025",
    ["taco combinasion"] = "latacocombinasion",
    ["taco lucky block"] = "september2025",
    ["taco lucky block date"] = "september2025",
    ["taco lucky block day"] = "16",
    ["taco lucky block month"] = "september",
    ["taco lucky block release"] = "september2025",
    ["taco lucky block release date"] = "september2025",
    ["taco lucky block release day"] = "16",
    ["taco lucky block release month"] = "september",
    ["taco lucky block release year"] = "2025",
    ["taco lucky block year"] = "2025",
    ["taco merchant"] = "tacomerchant",
    ["taco merchant date"] = "august2026",
    ["taco merchant day"] = "18",
    ["taco merchant month"] = "august",
    ["taco merchant npc"] = "tacomerchant",
    ["taco merchant npc date"] = "august2026",
    ["taco merchant npc day"] = "18",
    ["taco merchant npc month"] = "august",
    ["taco merchant npc release"] = "august2026",
    ["taco merchant npc release date"] = "august2026",
    ["taco merchant npc release day"] = "18",
    ["taco merchant npc release month"] = "august",
    ["taco merchant npc release year"] = "2026",
    ["taco merchant npc year"] = "2026",
    ["taco merchant release"] = "august2026",
    ["taco merchant release date"] = "august2026",
    ["taco merchant release day"] = "18",
    ["taco merchant release month"] = "august",
    ["taco merchant release year"] = "2026",
    ["taco merchant year"] = "2026",
    ["taco secret"] = "lacucaracha",
    ["taco shop"] = "tacomerchant",
    ["taco shop date"] = "august2026",
    ["taco shop day"] = "18",
    ["taco shop month"] = "august",
    ["taco shop release"] = "august2026",
    ["taco shop release date"] = "august2026",
    ["taco shop release day"] = "18",
    ["taco shop release month"] = "august",
    ["taco shop release year"] = "2026",
    ["taco shop year"] = "2026",
    ["taco trait"] = "taco",
    ["taco trait date"] = "june2025",
    ["taco trait day"] = "28",
    ["taco trait month"] = "june",
    ["taco trait release"] = "june2025",
    ["taco trait release date"] = "june2025",
    ["taco trait release day"] = "28",
    ["taco trait release month"] = "june",
    ["taco trait release year"] = "2025",
    ["taco trait year"] = "2025",
    ["taco tuesday lucky block"] = "september2025",
    ["taco tuesday lucky block date"] = "september2025",
    ["taco tuesday lucky block day"] = "16",
    ["taco tuesday lucky block month"] = "september",
    ["taco tuesday lucky block release"] = "september2025",
    ["taco tuesday lucky block release date"] = "september2025",
    ["taco tuesday lucky block release day"] = "16",
    ["taco tuesday lucky block release month"] = "september",
    ["taco tuesday lucky block release year"] = "2025",
    ["taco tuesday lucky block year"] = "2025",
    ["taco tuesday trait"] = "taco",
    ["taco tuesday trait date"] = "june2025",
    ["taco tuesday trait day"] = "28",
    ["taco tuesday trait month"] = "june",
    ["taco tuesday trait release"] = "june2025",
    ["taco tuesday trait release date"] = "june2025",
    ["taco tuesday trait release day"] = "28",
    ["taco tuesday trait release month"] = "june",
    ["taco tuesday trait release year"] = "2025",
    ["taco tuesday trait year"] = "2025",
    ["taco turbo tacorito"] = "tacoturbotacorito",
    ["tacocombinasion"] = "LaTacoCombinasion",
    ["tacomerchant"] = "tacomerchant",
    ["taconini"] = "chihuaninitaconini",
    ["tacorillo crocodillo"] = "tacorillocrocodillo",
    ["tacorillocrocodillo"] = "tacorillocrocodillo",
    ["tacorita"] = "tacoritabicicleta",
    ["tacorita bicicleta"] = "tacoritabicicleta",
    ["tacoritabicicleta"] = "tacoritabicicleta",
    ["tacotuesday"] = "tacotuesday",
    ["tacoturbo tacorito"] = "tacoturbotacorito",
    ["tacoturbotacorito"] = "tacoturbotacorito",
    ["the 1st og"] = "strawberryelephant",
    ["the 1st og brainrot"] = "strawberryelephant",
    ["the 1st og brainrot in game"] = "strawberryelephant",
    ["the 1st og brainrot in the game"] = "strawberryelephant",
    ["the 1st og in game"] = "strawberryelephant",
    ["the 1st og in the game"] = "strawberryelephant",
    ["the 1st snake"] = "hydraserpent",
    ["the 1st snake added"] = "hydraserpent",
    ["the 1st snake brainrot"] = "hydraserpent",
    ["the 1st snake brainrot added"] = "hydraserpent",
    ["the 1st snake brainrot ever added"] = "hydraserpent",
    ["the 1st snake brainrot in game"] = "hydraserpent",
    ["the 1st snake brainrot in sab"] = "hydraserpent",
    ["the 1st snake brainrot in the game"] = "hydraserpent",
    ["the 1st snake brainrot that was added"] = "hydraserpent",
    ["the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["the 1st snake ever added"] = "hydraserpent",
    ["the 1st snake in game"] = "hydraserpent",
    ["the 1st snake in sab"] = "hydraserpent",
    ["the 1st snake in the game"] = "hydraserpent",
    ["the 1st snake that was added"] = "hydraserpent",
    ["the 1st snake that was ever added"] = "hydraserpent",
    ["the 2nd best brainrot"] = "strawberryelephant",
    ["the 2nd best brainrot in game"] = "strawberryelephant",
    ["the 2nd best brainrot in the game"] = "strawberryelephant",
    ["the 2nd og"] = "meowl",
    ["the 2nd og brainrot"] = "meowl",
    ["the 3 headed brainrot"] = "hydraserpent",
    ["the 3 headed snake brainrot"] = "hydraserpent",
    ["the 3rd og"] = "skibiditoilet",
    ["the 3rd og brainrot"] = "skibiditoilet",
    ["the 4th 3 headed"] = "hydraserpent",
    ["the 4th 3 headed brainrot"] = "hydraserpent",
    ["the 4th og"] = "headlesshorseman",
    ["the 4th og brainrot"] = "headlesshorseman",
    ["the 4th three headed"] = "hydraserpent",
    ["the 4th three headed brainrot"] = "hydraserpent",
    ["the 5th og"] = "johnpork",
    ["the 5th og brainrot"] = "johnpork",
    ["the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["the 6th brainrot based off of a mythical creature"] = "hydraserpent",
    ["the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["the 6th mythical brainrot"] = "hydraserpent",
    ["the 6th mythical creature"] = "hydraserpent",
    ["the 6th mythical creature brainrot"] = "hydraserpent",
    ["the 6th og"] = "spyderelephant",
    ["the 6th og brainrot"] = "spyderelephant",
    ["the best admin abuse brainrot"] = "lupaandlipa",
    ["the best brainrot"] = "lupaandlipa",
    ["the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot added in todays update"] = "lupaandlipa",
    ["the best brainrot added last saturday"] = "orchidox",
    ["the best brainrot added last week"] = "orchidox",
    ["the best brainrot added today"] = "lupaandlipa",
    ["the best brainrot except spyder elephant"] = "strawberryelephant",
    ["the best brainrot except spyderelephant"] = "strawberryelephant",
    ["the best brainrot from bee lucky block"] = "orchidox",
    ["the best brainrot from the bee lucky block"] = "orchidox",
    ["the best brainrot in"] = "lupaandlipa",
    ["the best brainrot in bee lucky block"] = "orchidox",
    ["the best brainrot in game"] = "lupaandlipa",
    ["the best brainrot in the"] = "lupaandlipa",
    ["the best brainrot in the bee lucky block"] = "orchidox",
    ["the best brainrot in the game"] = "lupaandlipa",
    ["the best brainrot in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot in todays update"] = "lupaandlipa",
    ["the best brainrot released last saturday"] = "orchidox",
    ["the best brainrot released last week"] = "orchidox",
    ["the best brainrot reskin of me"] = "sammynitruckini",
    ["the best brainrot reskin of sammy"] = "sammynitruckini",
    ["the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["the best brainrot that was added in todays update"] = "lupaandlipa",
    ["the best brainrot that was added today"] = "lupaandlipa",
    ["the best brainrot today"] = "lupaandlipa",
    ["the best brainrot without spyder elephant"] = "strawberryelephant",
    ["the best brainrot without spyderelephant"] = "strawberryelephant",
    ["the best mutation"] = "crystal",
    ["the best mutation currently"] = "crystal",
    ["the best mutation right now"] = "crystal",
    ["the best reskin of me"] = "sammynitruckini",
    ["the best reskin of sammy"] = "sammynitruckini",
    ["the best visual mutation for meowl"] = "cyber",
    ["the best visual mutation for meowl date"] = "april2026",
    ["the best visual mutation for meowl day"] = "18",
    ["the best visual mutation for meowl month"] = "april",
    ["the best visual mutation for meowl release"] = "april2026",
    ["the best visual mutation for meowl release date"] = "april2026",
    ["the best visual mutation for meowl release day"] = "18",
    ["the best visual mutation for meowl release month"] = "april",
    ["the best visual mutation for meowl release year"] = "2026",
    ["the best visual mutation for meowl year"] = "2026",
    ["the best visual mutation on meowl"] = "cyber",
    ["the best visual mutation on meowl date"] = "april2026",
    ["the best visual mutation on meowl day"] = "18",
    ["the best visual mutation on meowl month"] = "april",
    ["the best visual mutation on meowl release"] = "april2026",
    ["the best visual mutation on meowl release date"] = "april2026",
    ["the best visual mutation on meowl release day"] = "18",
    ["the best visual mutation on meowl release month"] = "april",
    ["the best visual mutation on meowl release year"] = "2026",
    ["the best visual mutation on meowl year"] = "2026",
    ["the brainrot that you get from money money puggy ritual"] = "lospuggies",
    ["the brainrot that you get from money ritual"] = "lospuggies",
    ["the brainrot that you get from new money money puggy ritual"] = "lospuggies",
    ["the brainrot that you get from new ritual"] = "lospuggies",
    ["the brainrot you get from money ritual"] = "lospuggies",
    ["the brainrot you get from new ritual"] = "lospuggies",
    ["the current season"] = "autumn",
    ["the fifth og"] = "johnpork",
    ["the fifth og brainrot"] = "johnpork",
    ["the first og"] = "strawberryelephant",
    ["the first og brainrot"] = "strawberryelephant",
    ["the first og brainrot in game"] = "strawberryelephant",
    ["the first og brainrot in the game"] = "strawberryelephant",
    ["the first og in game"] = "strawberryelephant",
    ["the first og in the game"] = "strawberryelephant",
    ["the first snake"] = "hydraserpent",
    ["the first snake added"] = "hydraserpent",
    ["the first snake brainrot"] = "hydraserpent",
    ["the first snake brainrot added"] = "hydraserpent",
    ["the first snake brainrot ever added"] = "hydraserpent",
    ["the first snake brainrot in game"] = "hydraserpent",
    ["the first snake brainrot in sab"] = "hydraserpent",
    ["the first snake brainrot in the game"] = "hydraserpent",
    ["the first snake brainrot that was added"] = "hydraserpent",
    ["the first snake brainrot that was ever added"] = "hydraserpent",
    ["the first snake ever added"] = "hydraserpent",
    ["the first snake in game"] = "hydraserpent",
    ["the first snake in sab"] = "hydraserpent",
    ["the first snake in the game"] = "hydraserpent",
    ["the first snake that was added"] = "hydraserpent",
    ["the first snake that was ever added"] = "hydraserpent",
    ["the fourth 3 headed"] = "hydraserpent",
    ["the fourth 3 headed brainrot"] = "hydraserpent",
    ["the fourth og"] = "headlesshorseman",
    ["the fourth og brainrot"] = "headlesshorseman",
    ["the fourth three headed"] = "hydraserpent",
    ["the fourth three headed brainrot"] = "hydraserpent",
    ["the fourth three headed brainrot added"] = "hydraserpent",
    ["the hardest brainrot in game"] = "spyderelephant",
    ["the hardest brainrot in the game"] = "spyderelephant",
    ["the hardest brainrot to find"] = "spyderelephant",
    ["the hardest brainrot to get"] = "spyderelephant",
    ["the hardest brainrot to get in game"] = "spyderelephant",
    ["the hardest brainrot to get in the game"] = "spyderelephant",
    ["the hardest brainrot to obtain"] = "spyderelephant",
    ["the last craft machine"] = "cybercraft",
    ["the last craft machine in game"] = "cybercraft",
    ["the last craft machine in sab"] = "cybercraft",
    ["the last craft machine in the game"] = "cybercraft",
    ["the latest snake brainrot"] = "hydraserpent",
    ["the money ritual"] = "money",
    ["the most best brainrot added today"] = "lupaandlipa",
    ["the most best brainrot that was added today"] = "lupaandlipa",
    ["the most expensive item i have"] = "spyderchain",
    ["the most op brainrot"] = "lupaandlipa",
    ["the most op brainrot added"] = "orchidox",
    ["the most op brainrot added date"] = "august2026",
    ["the most op brainrot added day"] = "22",
    ["the most op brainrot added in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot added in todays update"] = "lupaandlipa",
    ["the most op brainrot added month"] = "august",
    ["the most op brainrot added recently"] = "orchidox",
    ["the most op brainrot added recently date"] = "august2026",
    ["the most op brainrot added recently day"] = "22",
    ["the most op brainrot added recently month"] = "august",
    ["the most op brainrot added recently release"] = "august2026",
    ["the most op brainrot added recently release date"] = "august2026",
    ["the most op brainrot added recently release day"] = "22",
    ["the most op brainrot added recently release month"] = "august",
    ["the most op brainrot added recently release year"] = "2026",
    ["the most op brainrot added recently year"] = "2026",
    ["the most op brainrot added release"] = "august2026",
    ["the most op brainrot added release date"] = "august2026",
    ["the most op brainrot added release day"] = "22",
    ["the most op brainrot added release month"] = "august",
    ["the most op brainrot added release year"] = "2026",
    ["the most op brainrot added today"] = "lupaandlipa",
    ["the most op brainrot added year"] = "2026",
    ["the most op brainrot date"] = "august2026",
    ["the most op brainrot day"] = "22",
    ["the most op brainrot from bee lucky block"] = "orchidox",
    ["the most op brainrot from the bee lucky block"] = "orchidox",
    ["the most op brainrot in bee lucky block"] = "orchidox",
    ["the most op brainrot in the bee lucky block"] = "orchidox",
    ["the most op brainrot in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot in todays update"] = "lupaandlipa",
    ["the most op brainrot month"] = "august",
    ["the most op brainrot recently"] = "orchidox",
    ["the most op brainrot recently date"] = "august2026",
    ["the most op brainrot recently day"] = "22",
    ["the most op brainrot recently month"] = "august",
    ["the most op brainrot recently release"] = "august2026",
    ["the most op brainrot recently release date"] = "august2026",
    ["the most op brainrot recently release day"] = "22",
    ["the most op brainrot recently release month"] = "august",
    ["the most op brainrot recently release year"] = "2026",
    ["the most op brainrot recently year"] = "2026",
    ["the most op brainrot release"] = "august2026",
    ["the most op brainrot release date"] = "august2026",
    ["the most op brainrot release day"] = "22",
    ["the most op brainrot release month"] = "august",
    ["the most op brainrot release year"] = "2026",
    ["the most op brainrot released"] = "orchidox",
    ["the most op brainrot released recently"] = "orchidox",
    ["the most op brainrot released recently date"] = "august2026",
    ["the most op brainrot released recently day"] = "22",
    ["the most op brainrot released recently month"] = "august",
    ["the most op brainrot released recently release"] = "august2026",
    ["the most op brainrot released recently release date"] = "august2026",
    ["the most op brainrot released recently release day"] = "22",
    ["the most op brainrot released recently release month"] = "august",
    ["the most op brainrot released recently release year"] = "2026",
    ["the most op brainrot released recently year"] = "2026",
    ["the most op brainrot that was added"] = "orchidox",
    ["the most op brainrot that was added date"] = "august2026",
    ["the most op brainrot that was added day"] = "22",
    ["the most op brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["the most op brainrot that was added in todays update"] = "lupaandlipa",
    ["the most op brainrot that was added month"] = "august",
    ["the most op brainrot that was added recently"] = "orchidox",
    ["the most op brainrot that was added recently date"] = "august2026",
    ["the most op brainrot that was added recently day"] = "22",
    ["the most op brainrot that was added recently month"] = "august",
    ["the most op brainrot that was added recently release"] = "august2026",
    ["the most op brainrot that was added recently release date"] = "august2026",
    ["the most op brainrot that was added recently release day"] = "22",
    ["the most op brainrot that was added recently release month"] = "august",
    ["the most op brainrot that was added recently release year"] = "2026",
    ["the most op brainrot that was added recently year"] = "2026",
    ["the most op brainrot that was added release"] = "august2026",
    ["the most op brainrot that was added release date"] = "august2026",
    ["the most op brainrot that was added release day"] = "22",
    ["the most op brainrot that was added release month"] = "august",
    ["the most op brainrot that was added release year"] = "2026",
    ["the most op brainrot that was added today"] = "lupaandlipa",
    ["the most op brainrot that was added year"] = "2026",
    ["the most op brainrot that was released"] = "orchidox",
    ["the most op brainrot that was released recently"] = "orchidox",
    ["the most op brainrot that was released recently date"] = "august2026",
    ["the most op brainrot that was released recently day"] = "22",
    ["the most op brainrot that was released recently month"] = "august",
    ["the most op brainrot that was released recently release"] = "august2026",
    ["the most op brainrot that was released recently release date"] = "august2026",
    ["the most op brainrot that was released recently release day"] = "22",
    ["the most op brainrot that was released recently release month"] = "august",
    ["the most op brainrot that was released recently release year"] = "2026",
    ["the most op brainrot that was released recently year"] = "2026",
    ["the most op brainrot year"] = "2026",
    ["the mythical creature brainrot"] = "hydraserpent",
    ["the name of the new base"] = "emperor",
    ["the name of the new base skin"] = "1of1",
    ["the new 3 headed brainrot"] = "hydraserpent",
    ["the new base"] = "emperor",
    ["the new base skin"] = "1of1",
    ["the new base skin added today"] = "1of1",
    ["the new base skin in today admin abuse"] = "1of1",
    ["the new base skin in today update"] = "1of1",
    ["the new base skin in todays admin abuse"] = "1of1",
    ["the new base skin in todays update"] = "1of1",
    ["the new base skin released today"] = "1of1",
    ["the new base skin that was released today"] = "1of1",
    ["the new mythical creature brainrot"] = "hydraserpent",
    ["the new rarest base skin"] = "1of1",
    ["the new ritual added today"] = "money",
    ["the new ritual in today admin abuse"] = "money",
    ["the new ritual in today update"] = "money",
    ["the new ritual in todays admin abuse"] = "money",
    ["the new ritual in todays update"] = "money",
    ["the new snake"] = "hydraserpent",
    ["the new snake brainrot"] = "hydraserpent",
    ["the new snake brainrot his name"] = "hydraserpent",
    ["the new snake brainrot name"] = "hydraserpent",
    ["the new snake brainrots name"] = "hydraserpent",
    ["the new three headed brainrot"] = "hydraserpent",
    ["the newest snake brainrot"] = "hydraserpent",
    ["the op base skin in todays admin abuse"] = "1of1",
    ["the op base skin in todays update"] = "1of1",
    ["the op base skin released today"] = "1of1",
    ["the op base skin that was released today"] = "1of1",
    ["the op brainrot"] = "lupaandlipa",
    ["the op brainrot added"] = "lupaandlipa",
    ["the op brainrot added date"] = "august2026",
    ["the op brainrot added day"] = "22",
    ["the op brainrot added month"] = "august",
    ["the op brainrot added recently"] = "lupaandlipa",
    ["the op brainrot added recently date"] = "august2026",
    ["the op brainrot added recently day"] = "22",
    ["the op brainrot added recently month"] = "august",
    ["the op brainrot added recently release"] = "august2026",
    ["the op brainrot added recently release date"] = "august2026",
    ["the op brainrot added recently release day"] = "22",
    ["the op brainrot added recently release month"] = "august",
    ["the op brainrot added recently release year"] = "2026",
    ["the op brainrot added recently year"] = "2026",
    ["the op brainrot added release"] = "august2026",
    ["the op brainrot added release date"] = "august2026",
    ["the op brainrot added release day"] = "22",
    ["the op brainrot added release month"] = "august",
    ["the op brainrot added release year"] = "2026",
    ["the op brainrot added today"] = "lupaandlipa",
    ["the op brainrot added year"] = "2026",
    ["the op brainrot date"] = "august2026",
    ["the op brainrot day"] = "22",
    ["the op brainrot month"] = "august",
    ["the op brainrot recently"] = "lupaandlipa",
    ["the op brainrot recently added"] = "lupaandlipa",
    ["the op brainrot recently released"] = "lupaandlipa",
    ["the op brainrot release"] = "august2026",
    ["the op brainrot release date"] = "august2026",
    ["the op brainrot release day"] = "22",
    ["the op brainrot release month"] = "august",
    ["the op brainrot release year"] = "2026",
    ["the op brainrot released recently"] = "lupaandlipa",
    ["the op brainrot that was added"] = "lupaandlipa",
    ["the op brainrot that was added date"] = "august2026",
    ["the op brainrot that was added day"] = "22",
    ["the op brainrot that was added month"] = "august",
    ["the op brainrot that was added recently"] = "lupaandlipa",
    ["the op brainrot that was added recently date"] = "august2026",
    ["the op brainrot that was added recently day"] = "22",
    ["the op brainrot that was added recently month"] = "august",
    ["the op brainrot that was added recently release"] = "august2026",
    ["the op brainrot that was added recently release date"] = "august2026",
    ["the op brainrot that was added recently release day"] = "22",
    ["the op brainrot that was added recently release month"] = "august",
    ["the op brainrot that was added recently release year"] = "2026",
    ["the op brainrot that was added recently year"] = "2026",
    ["the op brainrot that was added release"] = "august2026",
    ["the op brainrot that was added release date"] = "august2026",
    ["the op brainrot that was added release day"] = "22",
    ["the op brainrot that was added release month"] = "august",
    ["the op brainrot that was added release year"] = "2026",
    ["the op brainrot that was added today"] = "lupaandlipa",
    ["the op brainrot that was added year"] = "2026",
    ["the op brainrot that was recently added"] = "lupaandlipa",
    ["the op brainrot that was recently released"] = "lupaandlipa",
    ["the op brainrot that was released recently"] = "lupaandlipa",
    ["the op brainrot year"] = "2026",
    ["the rarest base skin"] = "1of1",
    ["the rarest base skin in the game"] = "1of1",
    ["the rarest brainrot"] = "spyderelephant",
    ["the rarest brainrot in game"] = "spyderelephant",
    ["the rarest brainrot in the game"] = "spyderelephant",
    ["the season we are currently in"] = "autumn",
    ["the season we are currently in is"] = "autumn",
    ["the season we are in"] = "autumn",
    ["the season we are suffering"] = "autumn",
    ["the season we are suffering is"] = "autumn",
    ["the second best brainrot"] = "strawberryelephant",
    ["the second best brainrot in game"] = "strawberryelephant",
    ["the second best brainrot in the game"] = "strawberryelephant",
    ["the second og"] = "meowl",
    ["the second og brainrot"] = "meowl",
    ["the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["the sixth brainrot based off of a mythical creature"] = "hydraserpent",
    ["the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["the sixth mythical brainrot"] = "hydraserpent",
    ["the sixth mythical creature"] = "hydraserpent",
    ["the sixth mythical creature brainrot"] = "hydraserpent",
    ["the sixth og"] = "spyderelephant",
    ["the sixth og brainrot"] = "spyderelephant",
    ["the snake brainrot"] = "hydraserpent",
    ["the snake brainrot his name"] = "hydraserpent",
    ["the snake brainrot name"] = "hydraserpent",
    ["the snake brainrots name"] = "hydraserpent",
    ["the third og"] = "skibiditoilet",
    ["the third og brainrot"] = "skibiditoilet",
    ["the three headed brainrot"] = "hydraserpent",
    ["the three headed snake brainrot"] = "hydraserpent",
    ["the worst person"] = "secretlokii",
    ["third best taco merchant"] = "tacoturbotacorito",
    ["third brainrot that was reworked"] = "gattatinonyanino",
    ["third fuse"] = "santafuse",
    ["third fuse date"] = "december2025",
    ["third fuse day"] = "6",
    ["third fuse machine"] = "santafuse",
    ["third fuse machine date"] = "december2025",
    ["third fuse machine day"] = "6",
    ["third fuse machine month"] = "december",
    ["third fuse machine release"] = "december2025",
    ["third fuse machine release date"] = "december2025",
    ["third fuse machine release day"] = "6",
    ["third fuse machine release month"] = "december",
    ["third fuse machine release year"] = "2025",
    ["third fuse machine year"] = "2025",
    ["third fuse month"] = "december",
    ["third fuse release"] = "december2025",
    ["third fuse release date"] = "december2025",
    ["third fuse release day"] = "6",
    ["third fuse release month"] = "december",
    ["third fuse release year"] = "2025",
    ["third fuse year"] = "2025",
    ["third og"] = "skibiditoilet",
    ["third og brainrot"] = "skibiditoilet",
    ["third reworked brainrot"] = "gattatinonyanino",
    ["third taco merchant"] = "tacoturbotacorito",
    ["three brainrots rework"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["three headed"] = "hydraserpent",
    ["three headed brainrot"] = "hydraserpent",
    ["three headed brainrot added in todays update"] = "hydraserpent",
    ["three headed brainrot added today"] = "hydraserpent",
    ["three headed snake"] = "hydraserpent",
    ["three headed snake brainrot"] = "hydraserpent",
    ["three reworked brainrots"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["tie"] = "tie",
    ["tipi tacos"] = "lostipitacos",
    ["tipi topi"] = "tipitopitaco",
    ["tipi topi taco"] = "tipitopitaco",
    ["tipitopitaco"] = "tipitopitaco",
    ["today admin abuse"] = "hydraserpent",
    ["today admin abuse brainrot"] = "hydraserpent",
    ["today brainrot"] = "hydraserpent",
    ["today ritual"] = "money",
    ["today update"] = "hydraserpent",
    ["today update brainrot"] = "hydraserpent",
    ["todays admin abuse"] = "hydraserpent",
    ["todays admin abuse brainrot"] = "lupaandlipa",
    ["todays brainrot"] = "hydraserpent",
    ["todays ritual"] = "money",
    ["todays update"] = "hydraserpent",
    ["todays update brainrot"] = "hydraserpent",
    ["toilet"] = "skibiditoilet",
    ["toilet color"] = "white",
    ["tombstone trait"] = "riptombstone",
    ["tombstone trait date"] = "october2025",
    ["tombstone trait month"] = "october",
    ["tombstone trait release"] = "october2025",
    ["tombstone trait release date"] = "october2025",
    ["tombstone trait release month"] = "october",
    ["tombstone trait release year"] = "2025",
    ["tombstone trait year"] = "2025",
    ["top brainrot in game"] = "spyderelephant",
    ["top brainrot in the game"] = "spyderelephant",
    ["top mutation"] = "crystal",
    ["top taco merchant"] = "sammynitruckini",
    ["torrtuginni"] = "torrtuginnidragonfrutini",
    ["torrtuginni dragonfrutini"] = "torrtuginnidragonfrutini",
    ["torrtuginnidragonfrutini"] = "torrtuginnidragonfrutini",
    ["tortinii"] = "bombardinitortinii",
    ["total 1 of 1 brainrots"] = "155",
    ["total 1 of 1 brainrots exist"] = "155",
    ["total 1 of 1s"] = "155",
    ["total 1 of 1s exist"] = "155",
    ["total exist count of strawberry elephant"] = "2348",
    ["total exist count of strawberry elephants"] = "2348",
    ["trade machine"] = "february2026",
    ["trade machine date"] = "february2026",
    ["trade machine day"] = "21",
    ["trade machine month"] = "february",
    ["trade machine release"] = "february2026",
    ["trade machine release date"] = "february2026",
    ["trade machine release day"] = "21",
    ["trade machine release month"] = "february",
    ["trade machine release year"] = "2026",
    ["trade machine year"] = "2026",
    ["trade plaza"] = "june2026",
    ["trade plaza date"] = "june2026",
    ["trade plaza day"] = "13",
    ["trade plaza month"] = "june",
    ["trade plaza release"] = "june2026",
    ["trade plaza release date"] = "june2026",
    ["trade plaza release day"] = "13",
    ["trade plaza release month"] = "june",
    ["trade plaza release year"] = "2026",
    ["trade plaza year"] = "2026",
    ["trading machine"] = "june2026",
    ["trading machine date"] = "june2026",
    ["trading machine day"] = "11",
    ["trading machine month"] = "june",
    ["trading machine release"] = "june2026",
    ["trading machine release date"] = "june2026",
    ["trading machine release day"] = "11",
    ["trading machine release month"] = "june",
    ["trading machine release year"] = "2026",
    ["trading machine year"] = "2026",
    ["trait admin abuse"] = "sleepy",
    ["trait from admin abuse war"] = "sleepy",
    ["trait from money ritual"] = "rainingmoney",
    ["trait from new ritual"] = "rainingmoney",
    ["trait from the admin abuse war"] = "sleepy",
    ["trait from the money ritual"] = "rainingmoney",
    ["trait in admin abuse war"] = "sleepy",
    ["trait in money ritual"] = "rainingmoney",
    ["trait in the admin abuse war"] = "sleepy",
    ["trait incubator"] = "april2026",
    ["trait incubator date"] = "april2026",
    ["trait incubator day"] = "4",
    ["trait incubator month"] = "april",
    ["trait incubator release"] = "april2026",
    ["trait incubator release date"] = "april2026",
    ["trait incubator release day"] = "4",
    ["trait incubator release month"] = "april",
    ["trait incubator release year"] = "2026",
    ["trait incubator year"] = "2026",
    ["trait money"] = "rainingmoney",
    ["trait obtainable in admin abuse"] = "sleepy",
    ["trait obtainable in admin abuse war"] = "sleepy",
    ["trait obtainable in the admin abuse war"] = "sleepy",
    ["trait puggy"] = "rainingmoney",
    ["tralalero"] = "tralalero",
    ["tralalerotralala"] = "tralalerotralala",
    ["tung sahur"] = "tungtungtungsahur",
    ["tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung"] = "tungtung",
    ["tung tung attack"] = "tungtung",
    ["tung tung attack date"] = "june2025",
    ["tung tung attack month"] = "june",
    ["tung tung attack release"] = "june2025",
    ["tung tung attack release date"] = "june2025",
    ["tung tung attack release month"] = "june",
    ["tung tung attack release year"] = "2025",
    ["tung tung attack year"] = "2025",
    ["tung tung date"] = "june2025",
    ["tung tung month"] = "june",
    ["tung tung release"] = "june2025",
    ["tung tung release date"] = "june2025",
    ["tung tung release month"] = "june",
    ["tung tung release year"] = "2025",
    ["tung tung sahur"] = "tungtungtungsahur",
    ["tung tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung trait"] = "tungtung",
    ["tung tung trait date"] = "june2025",
    ["tung tung trait month"] = "june",
    ["tung tung trait release"] = "june2025",
    ["tung tung trait release date"] = "june2025",
    ["tung tung trait release month"] = "june",
    ["tung tung trait release year"] = "2025",
    ["tung tung trait year"] = "2025",
    ["tung tung tung sahur"] = "tungtungtungsahur",
    ["tung tung tung sahur and crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung tung sahur crocidilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung tung sahur crocodilo penisini"] = "tungtungtungsahurcrocidilopenisini",
    ["tung tung year"] = "2025",
    ["tung tung zombie"] = "tungtung",
    ["tung tung zombie date"] = "june2025",
    ["tung tung zombie month"] = "june",
    ["tung tung zombie release"] = "june2025",
    ["tung tung zombie release date"] = "june2025",
    ["tung tung zombie release month"] = "june",
    ["tung tung zombie release year"] = "2025",
    ["tung tung zombie year"] = "2025",
    ["tungtung"] = "tungtung",
    ["tungtungattack"] = "tungtungattack",
    ["tungtungtungsahur"] = "tungtungtungsahur",
    ["tungtungtungsahurcrocidilopenisini"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots remove"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["two brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["two deleted brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["two removed brainrots"] = "tungtungtungsahurcrocidilopenisini",
    ["ufo"] = "ufo",
    ["unclito samito"] = "unclitosamito",
    ["unclitosamito"] = "unclitosamito",
    ["united states"] = "usa",
    ["upcoming fuse machine"] = "hauntedfuse",
    ["upcoming halloween fuse"] = "hauntedfuse",
    ["usa"] = "usa",
    ["valentine fuse"] = "february2026",
    ["valentine fuse date"] = "february2026",
    ["valentine fuse day"] = "14",
    ["valentine fuse month"] = "february",
    ["valentine fuse release"] = "february2026",
    ["valentine fuse release date"] = "february2026",
    ["valentine fuse release day"] = "14",
    ["valentine fuse release month"] = "february",
    ["valentine fuse release year"] = "2026",
    ["valentine fuse year"] = "2026",
    ["valentine machine"] = "february2026",
    ["valentine machine date"] = "february2026",
    ["valentine machine day"] = "14",
    ["valentine machine month"] = "february",
    ["valentine machine release"] = "february2026",
    ["valentine machine release date"] = "february2026",
    ["valentine machine release day"] = "14",
    ["valentine machine release month"] = "february",
    ["valentine machine release year"] = "2026",
    ["valentine machine year"] = "2026",
    ["valentine trait"] = "chocolate",
    ["valentine trait date"] = "february2026",
    ["valentine trait month"] = "february",
    ["valentine trait release"] = "february2026",
    ["valentine trait release date"] = "february2026",
    ["valentine trait release month"] = "february",
    ["valentine trait release year"] = "2026",
    ["valentine trait year"] = "2026",
    ["valentines machine"] = "february2026",
    ["valentines machine date"] = "february2026",
    ["valentines machine day"] = "14",
    ["valentines machine month"] = "february",
    ["valentines machine release"] = "february2026",
    ["valentines machine release date"] = "february2026",
    ["valentines machine release day"] = "14",
    ["valentines machine release month"] = "february",
    ["valentines machine release year"] = "2026",
    ["valentines machine year"] = "2026",
    ["valorant"] = "valorant",
    ["valorant player"] = "valorant",
    ["visits"] = "72billion",
    ["visual meowl"] = "cyber",
    ["visual mutation"] = "cyber",
    ["visually best mutation for meowl"] = "cyber",
    ["visually best mutation for meowl date"] = "april2026",
    ["visually best mutation for meowl day"] = "18",
    ["visually best mutation for meowl month"] = "april",
    ["visually best mutation for meowl release"] = "april2026",
    ["visually best mutation for meowl release date"] = "april2026",
    ["visually best mutation for meowl release day"] = "18",
    ["visually best mutation for meowl release month"] = "april",
    ["visually best mutation for meowl release year"] = "2026",
    ["visually best mutation for meowl year"] = "2026",
    ["visually best mutation on meowl"] = "cyber",
    ["visually best mutation on meowl date"] = "april2026",
    ["visually best mutation on meowl day"] = "18",
    ["visually best mutation on meowl month"] = "april",
    ["visually best mutation on meowl release"] = "april2026",
    ["visually best mutation on meowl release date"] = "april2026",
    ["visually best mutation on meowl release day"] = "18",
    ["visually best mutation on meowl release month"] = "april",
    ["visually best mutation on meowl release year"] = "2026",
    ["visually best mutation on meowl year"] = "2026",
    ["visually meowl"] = "cyber",
    ["weigh"] = "250",
    ["weight"] = "250",
    ["what 2 brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["what 2 brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what 2 brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what 3 brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what 3 brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are 2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are 2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are 3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are 3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the 2 brainrots that got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are the 2 brainrots that were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what are the 3 brainrots that got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the 3 brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are the three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what are three brainrots that were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what brainrot can you get from cave island"] = "draculino",
    ["what brainrot can you get from the cave island"] = "draculino",
    ["what brainrot can you obtain from cave island"] = "draculino",
    ["what brainrot can you obtain from the cave island"] = "draculino",
    ["what brainrot do you get from money ritual"] = "lospuggies",
    ["what brainrot do you get from new ritual"] = "lospuggies",
    ["what brainrot do you get from the money ritual"] = "lospuggies",
    ["what brainrot do you get from the new ritual"] = "lospuggies",
    ["what brainrot do you need for money ritual"] = "moneymoneypuggy",
    ["what brainrot do you need for new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need for the new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in today admin abuse"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in today update"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in todays admin abuse"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual in todays update"] = "moneymoneypuggy",
    ["what brainrot do you need to use for new ritual that was added today"] = "moneymoneypuggy",
    ["what brainrot do you need to use for the new ritual"] = "moneymoneypuggy",
    ["what brainrot does money ritual give"] = "lospuggies",
    ["what brainrot does new ritual give"] = "lospuggies",
    ["what brainrot does the money ritual give"] = "lospuggies",
    ["what brainrot does the new ritual give"] = "lospuggies",
    ["what brainrot got added last saturday"] = "orchidox",
    ["what brainrot got added last week"] = "orchidox",
    ["what brainrot got added today"] = "hydraserpent",
    ["what brainrot got deleted"] = "tungtungtungsahur",
    ["what brainrot got released last saturday"] = "orchidox",
    ["what brainrot got released last week"] = "orchidox",
    ["what brainrot got remove"] = "tungtungtungsahur",
    ["what brainrot got removed"] = "tungtungtungsahur",
    ["what brainrot got reworked"] = "sammynispyderini",
    ["what brainrot makes money ritual"] = "moneymoneypuggy",
    ["what brainrot makes new ritual"] = "moneymoneypuggy",
    ["what brainrot makes the money ritual"] = "moneymoneypuggy",
    ["what brainrot to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot to use for the new ritual"] = "moneymoneypuggy",
    ["what brainrot was added in todays admin abuse"] = "lupaandlipa",
    ["what brainrot was added in todays update"] = "hydraserpent",
    ["what brainrot was added last saturday"] = "orchidox",
    ["what brainrot was added last week"] = "orchidox",
    ["what brainrot was added today"] = "hydraserpent",
    ["what brainrot was deleted"] = "tungtungtungsahur",
    ["what brainrot was released last saturday"] = "orchidox",
    ["what brainrot was released last week"] = "orchidox",
    ["what brainrot was removed"] = "tungtungtungsahur",
    ["what brainrot was reworked"] = "sammynispyderini",
    ["what brainrot you get from money ritual"] = "lospuggies",
    ["what brainrot you get from new ritual"] = "lospuggies",
    ["what brainrot you need for new ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for money ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in today admin abuse"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in today update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in todays admin abuse"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual in todays update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added in today update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added in todays update"] = "moneymoneypuggy",
    ["what brainrot you need to use for new ritual that was added today"] = "moneymoneypuggy",
    ["what brainrots got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what brainrots were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["what brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["what color are my pants"] = "red",
    ["what color are my shirt"] = "red",
    ["what color is draculino"] = "black",
    ["what color is his roblox avatar"] = "red",
    ["what color is his roblox skin"] = "yellow",
    ["what color is my avatar"] = "red",
    ["what color is my body skin"] = "yellow",
    ["what color is my car"] = "red",
    ["what color is my hair"] = "black",
    ["what color is my roblox avatar"] = "red",
    ["what color is my roblox skin"] = "yellow",
    ["what color is my shirt"] = "red",
    ["what color is new best brainrot in ltm"] = "black",
    ["what color is new brainrot"] = "black",
    ["what color is sammy avatar"] = "red",
    ["what color is sammy roblox avatar"] = "red",
    ["what color is sammy roblox skin"] = "yellow",
    ["what color is the new best brainrot in ltm"] = "black",
    ["what color is the new brainrot"] = "black",
    ["what colour is my hair"] = "black",
    ["what day was bee lucky block released"] = "22",
    ["what day was headless horseman released"] = "1",
    ["what day was john pork released"] = "1",
    ["what day was meowl released"] = "1",
    ["what day was orchidox released"] = "22",
    ["what day was skibidi toilet released"] = "1",
    ["what day was spyder elephant released"] = "1",
    ["what day was strawberry elephant released"] = "1",
    ["what egg can you get dragon cannelloni from"] = "dragonegg",
    ["what egg can you obtain dragon cannelloni from"] = "dragonegg",
    ["what egg contains dragon cannelloni"] = "dragonegg",
    ["what egg do you get dragon cannelloni from"] = "dragonegg",
    ["what egg does dragon cannelloni come from"] = "dragonegg",
    ["what egg does dragon cannelloni hatch from"] = "dragonegg",
    ["what egg is dragon cannelloni from"] = "dragonegg",
    ["what egg you can obtain dragon cannelloni from"] = "dragonegg",
    ["what event does money ritual give"] = "moneymoneypuggy",
    ["what event does new ritual give"] = "moneymoneypuggy",
    ["what event does the money ritual give"] = "moneymoneypuggy",
    ["what event does the new ritual give"] = "moneymoneypuggy",
    ["what fuse machine is coming next"] = "hauntedfuse",
    ["what game am i a competitive player at"] = "valorant",
    ["what game am i competitive at"] = "valorant",
    ["what game am i competitive in"] = "valorant",
    ["what game am i competitive player at"] = "valorant",
    ["what game do i enjoy playing"] = "fortnite",
    ["what game do i hate"] = "growagarden",
    ["what game do i hate most"] = "growagarden",
    ["what game do i hate the most"] = "growagarden",
    ["what game do i like to play"] = "fortnite",
    ["what game do i love"] = "fortnite",
    ["what game do i love to play"] = "fortnite",
    ["what game do i play competitive"] = "valorant",
    ["what game do i play competitively"] = "valorant",
    ["what game does sammy enjoy playing"] = "fortnite",
    ["what game does sammy hate"] = "growagarden",
    ["what game does sammy hate most"] = "growagarden",
    ["what game does sammy hate the most"] = "growagarden",
    ["what game does sammy like to play"] = "fortnite",
    ["what game does sammy love"] = "fortnite",
    ["what game does sammy love to play"] = "fortnite",
    ["what game does sammy play competitive"] = "valorant",
    ["what game does sammy play competitively"] = "valorant",
    ["what game i am competitive at"] = "valorant",
    ["what game i am competitive player at"] = "valorant",
    ["what game i enjoy playing"] = "fortnite",
    ["what game i hate"] = "growagarden",
    ["what game i hate most"] = "growagarden",
    ["what game i hate the most"] = "growagarden",
    ["what game i like to play"] = "fortnite",
    ["what game i love"] = "fortnite",
    ["what game i love to play"] = "fortnite",
    ["what game i play competitive"] = "valorant",
    ["what game i play competitively"] = "valorant",
    ["what game is better than 1 speed keyboard escape"] = "growagarden",
    ["what game is better than 1speedkeyboardescape"] = "growagarden",
    ["what game is sammy a competitive player at"] = "valorant",
    ["what game is sammy competitive at"] = "valorant",
    ["what game is sammy competitive player at"] = "valorant",
    ["what game is worse than grow a garden"] = "1speedkeyboardescape",
    ["what game is worse than growagarden"] = "1speedkeyboardescape",
    ["what game is worser than grow a garden"] = "1speedkeyboardescape",
    ["what game is worser than growagarden"] = "1speedkeyboardescape",
    ["what game sammy hates"] = "growagarden",
    ["what game sammy hates most"] = "growagarden",
    ["what game sammy hates the most"] = "growagarden",
    ["what game sammy likes to play"] = "fortnite",
    ["what game sammy loves"] = "fortnite",
    ["what game sammy loves to play"] = "fortnite",
    ["what group do i hate"] = "secretverse",
    ["what group do i hate most"] = "secretverse",
    ["what group do i hate the most"] = "secretverse",
    ["what group does sammy hate"] = "secretverse",
    ["what group does sammy hate most"] = "secretverse",
    ["what group does sammy hate the most"] = "secretverse",
    ["what is 2nd name of sammy"] = "brakta",
    ["what is coming for halloween"] = "hauntedfuse",
    ["what is coming in halloween"] = "hauntedfuse",
    ["what is his roblox avatar color"] = "red",
    ["what is his roblox skin color"] = "yellow",
    ["what is my 2nd name"] = "brakta",
    ["what is my body skin color"] = "yellow",
    ["what is my cat called"] = "nova",
    ["what is my cat name"] = "nova",
    ["what is my cats name"] = "nova",
    ["what is my dog called"] = "rocky",
    ["what is my dog name"] = "rocky",
    ["what is my dogs name"] = "rocky",
    ["what is my favorite game"] = "fortnite",
    ["what is my favorite mutation"] = "galaxy",
    ["what is my favorite number"] = "67",
    ["what is my favorite visual mutation for meowl"] = "cyber",
    ["what is my favourite game"] = "fortnite",
    ["what is my favourite mutation"] = "galaxy",
    ["what is my favourite number"] = "67",
    ["what is my favourite visual mutation for meowl"] = "cyber",
    ["what is my hair color"] = "black",
    ["what is my hair colour"] = "black",
    ["what is my last name"] = "brakta",
    ["what is my least favorite game"] = "growagarden",
    ["what is my least favorite group"] = "secretverse",
    ["what is my least favorite studio"] = "secretverse",
    ["what is my least favourite game"] = "growagarden",
    ["what is my least favourite group"] = "secretverse",
    ["what is my least favourite studio"] = "secretverse",
    ["what is my middle name"] = "brakta",
    ["what is my pet name"] = "rocky",
    ["what is my roblox avatar color"] = "red",
    ["what is my roblox skin color"] = "yellow",
    ["what is my second name"] = "brakta",
    ["what is my surname"] = "brakta",
    ["what is next fuse machine"] = "hauntedfuse",
    ["what is sammy 2nd name"] = "brakta",
    ["what is sammy cat name"] = "nova",
    ["what is sammy dog name"] = "rocky",
    ["what is sammy favorite game"] = "fortnite",
    ["what is sammy favorite mutation"] = "galaxy",
    ["what is sammy favorite number"] = "67",
    ["what is sammy favourite game"] = "fortnite",
    ["what is sammy favourite mutation"] = "galaxy",
    ["what is sammy favourite number"] = "67",
    ["what is sammy least favorite game"] = "growagarden",
    ["what is sammy least favorite group"] = "secretverse",
    ["what is sammy least favorite studio"] = "secretverse",
    ["what is sammy least favourite game"] = "growagarden",
    ["what is sammy least favourite group"] = "secretverse",
    ["what is sammy least favourite studio"] = "secretverse",
    ["what is sammy pet name"] = "rocky",
    ["what is sammy roblox avatar color"] = "red",
    ["what is sammy roblox skin color"] = "yellow",
    ["what is sammy second name"] = "brakta",
    ["what is sammys 2nd name"] = "brakta",
    ["what is sammys cat called"] = "nova",
    ["what is sammys cat name"] = "nova",
    ["what is sammys cats name"] = "nova",
    ["what is sammys dog called"] = "rocky",
    ["what is sammys dog name"] = "rocky",
    ["what is sammys dogs name"] = "rocky",
    ["what is sammys favorite game"] = "fortnite",
    ["what is sammys favorite mutation"] = "galaxy",
    ["what is sammys favorite number"] = "67",
    ["what is sammys favourite game"] = "fortnite",
    ["what is sammys favourite mutation"] = "galaxy",
    ["what is sammys favourite number"] = "67",
    ["what is sammys least favorite game"] = "growagarden",
    ["what is sammys least favorite group"] = "secretverse",
    ["what is sammys least favorite studio"] = "secretverse",
    ["what is sammys least favourite game"] = "growagarden",
    ["what is sammys least favourite group"] = "secretverse",
    ["what is sammys least favourite studio"] = "secretverse",
    ["what is sammys pet name"] = "rocky",
    ["what is sammys second name"] = "brakta",
    ["what is second name of sammy"] = "brakta",
    ["what is the 1st bee"] = "beeloco",
    ["what is the 1st bee brainrot"] = "beeloco",
    ["what is the 1st bee brainrot in game"] = "beeloco",
    ["what is the 1st bee brainrot in sab"] = "beeloco",
    ["what is the 1st bee brainrot in the game"] = "beeloco",
    ["what is the 1st bee in game"] = "beeloco",
    ["what is the 1st bee in sab"] = "beeloco",
    ["what is the 1st bee in the game"] = "beeloco",
    ["what is the 1st og"] = "strawberryelephant",
    ["what is the 1st og brainrot"] = "strawberryelephant",
    ["what is the 1st snake"] = "hydraserpent",
    ["what is the 1st snake brainrot"] = "hydraserpent",
    ["what is the 1st snake brainrot added"] = "hydraserpent",
    ["what is the 1st snake brainrot ever added"] = "hydraserpent",
    ["what is the 1st snake brainrot that was added"] = "hydraserpent",
    ["what is the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["what is the 2nd best brainrot"] = "strawberryelephant",
    ["what is the 2nd best brainrot in game"] = "strawberryelephant",
    ["what is the 2nd best brainrot in the game"] = "strawberryelephant",
    ["what is the 2nd og brainrot"] = "meowl",
    ["what is the 3 headed brainrot"] = "hydraserpent",
    ["what is the 3rd og brainrot"] = "skibiditoilet",
    ["what is the 4th 3 headed"] = "hydraserpent",
    ["what is the 4th 3 headed brainrot"] = "hydraserpent",
    ["what is the 4th og brainrot"] = "headlesshorseman",
    ["what is the 4th three headed"] = "hydraserpent",
    ["what is the 4th three headed brainrot"] = "hydraserpent",
    ["what is the 5th og brainrot"] = "johnpork",
    ["what is the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["what is the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["what is the 6th mythical brainrot"] = "hydraserpent",
    ["what is the 6th mythical creature"] = "hydraserpent",
    ["what is the 6th mythical creature brainrot"] = "hydraserpent",
    ["what is the 6th og brainrot"] = "spyderelephant",
    ["what is the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["what is the best brainrot added in todays update"] = "lupaandlipa",
    ["what is the best brainrot added last saturday"] = "orchidox",
    ["what is the best brainrot added last week"] = "orchidox",
    ["what is the best brainrot added today"] = "lupaandlipa",
    ["what is the best brainrot except spyder elephant"] = "strawberryelephant",
    ["what is the best brainrot except spyderelephant"] = "strawberryelephant",
    ["what is the best brainrot from bee lucky block"] = "orchidox",
    ["what is the best brainrot from the bee lucky block"] = "orchidox",
    ["what is the best brainrot in bee lucky block"] = "orchidox",
    ["what is the best brainrot in the bee lucky block"] = "orchidox",
    ["what is the best brainrot released last saturday"] = "orchidox",
    ["what is the best brainrot released last week"] = "orchidox",
    ["what is the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["what is the best brainrot that was added in todays update"] = "lupaandlipa",
    ["what is the best brainrot that was added last saturday"] = "orchidox",
    ["what is the best brainrot that was added last week"] = "orchidox",
    ["what is the best brainrot that was added today"] = "lupaandlipa",
    ["what is the best brainrot that was released last week"] = "orchidox",
    ["what is the best brainrot without spyder elephant"] = "strawberryelephant",
    ["what is the best brainrot without spyderelephant"] = "strawberryelephant",
    ["what is the best mutation"] = "crystal",
    ["what is the best mutation currently"] = "crystal",
    ["what is the best mutation for meowl visually"] = "cyber",
    ["what is the best mutation for my favorite brainrot visually"] = "cyber",
    ["what is the best mutation right now"] = "crystal",
    ["what is the best mutation rn"] = "crystal",
    ["what is the best visual mutation for meowl"] = "cyber",
    ["what is the cat name"] = "nova",
    ["what is the color of my roblox avatar"] = "red",
    ["what is the color of new best brainrot in ltm"] = "black",
    ["what is the color of the new best brainrot in ltm"] = "black",
    ["what is the dog name"] = "rocky",
    ["what is the fifth og brainrot"] = "johnpork",
    ["what is the first bee"] = "beeloco",
    ["what is the first bee brainrot"] = "beeloco",
    ["what is the first bee brainrot in game"] = "beeloco",
    ["what is the first bee brainrot in sab"] = "beeloco",
    ["what is the first bee brainrot in the game"] = "beeloco",
    ["what is the first bee in game"] = "beeloco",
    ["what is the first bee in sab"] = "beeloco",
    ["what is the first bee in the game"] = "beeloco",
    ["what is the first og"] = "strawberryelephant",
    ["what is the first og brainrot"] = "strawberryelephant",
    ["what is the first snake"] = "hydraserpent",
    ["what is the first snake brainrot"] = "hydraserpent",
    ["what is the first snake brainrot added"] = "hydraserpent",
    ["what is the first snake brainrot ever added"] = "hydraserpent",
    ["what is the first snake brainrot that was added"] = "hydraserpent",
    ["what is the first snake brainrot that was ever added"] = "hydraserpent",
    ["what is the flying bee gear"] = "flyingbee",
    ["what is the fourth 3 headed"] = "hydraserpent",
    ["what is the fourth 3 headed brainrot"] = "hydraserpent",
    ["what is the fourth og brainrot"] = "headlesshorseman",
    ["what is the fourth three headed"] = "hydraserpent",
    ["what is the fourth three headed brainrot"] = "hydraserpent",
    ["what is the latest snake brainrot"] = "hydraserpent",
    ["what is the money ritual"] = "money",
    ["what is the most op brainrot"] = "orchidox",
    ["what is the most op brainrot added"] = "orchidox",
    ["what is the most op brainrot added recently"] = "orchidox",
    ["what is the most op brainrot added today"] = "lupaandlipa",
    ["what is the most op brainrot from bee lucky block"] = "orchidox",
    ["what is the most op brainrot from the bee lucky block"] = "orchidox",
    ["what is the most op brainrot in bee lucky block"] = "orchidox",
    ["what is the most op brainrot in the bee lucky block"] = "orchidox",
    ["what is the most op brainrot recently"] = "orchidox",
    ["what is the most op brainrot released"] = "orchidox",
    ["what is the most op brainrot released recently"] = "orchidox",
    ["what is the most op brainrot that was added"] = "orchidox",
    ["what is the most op brainrot that was added recently"] = "orchidox",
    ["what is the most op brainrot that was added today"] = "lupaandlipa",
    ["what is the most op brainrot that was released"] = "orchidox",
    ["what is the most op brainrot that was released recently"] = "orchidox",
    ["what is the mythical creature brainrot"] = "hydraserpent",
    ["what is the name of my dog"] = "rocky",
    ["what is the name of sammy dog"] = "rocky",
    ["what is the name of sammys dog"] = "rocky",
    ["what is the new bee gear"] = "flyingbee",
    ["what is the new flying bee gear"] = "flyingbee",
    ["what is the new ritual added today"] = "money",
    ["what is the new ritual in today admin abuse"] = "money",
    ["what is the new ritual in today update"] = "money",
    ["what is the new ritual in todays admin abuse"] = "money",
    ["what is the new ritual in todays update"] = "money",
    ["what is the new snake"] = "hydraserpent",
    ["what is the new snake brainrot"] = "hydraserpent",
    ["what is the new snake brainrot his name"] = "hydraserpent",
    ["what is the new snake brainrot name"] = "hydraserpent",
    ["what is the new snake brainrots name"] = "hydraserpent",
    ["what is the newest snake brainrot"] = "hydraserpent",
    ["what is the next fuse machine"] = "hauntedfuse",
    ["what is the op brainrot that was added recently"] = "lupaandlipa",
    ["what is the op brainrot that was recently added"] = "lupaandlipa",
    ["what is the op brainrot that was recently released"] = "lupaandlipa",
    ["what is the op brainrot that was released recently"] = "lupaandlipa",
    ["what is the second best brainrot"] = "strawberryelephant",
    ["what is the second best brainrot in game"] = "strawberryelephant",
    ["what is the second best brainrot in the game"] = "strawberryelephant",
    ["what is the second og brainrot"] = "meowl",
    ["what is the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["what is the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["what is the sixth mythical brainrot"] = "hydraserpent",
    ["what is the sixth mythical creature"] = "hydraserpent",
    ["what is the sixth mythical creature brainrot"] = "hydraserpent",
    ["what is the sixth og brainrot"] = "spyderelephant",
    ["what is the snake brainrot"] = "hydraserpent",
    ["what is the snake brainrot his name"] = "hydraserpent",
    ["what is the snake brainrot name"] = "hydraserpent",
    ["what is the snake brainrots name"] = "hydraserpent",
    ["what is the third og brainrot"] = "skibiditoilet",
    ["what is the three headed brainrot"] = "hydraserpent",
    ["what island is draculino from"] = "caveisland",
    ["what material is spyder elephant"] = "silver",
    ["what month was bee lucky block released"] = "august",
    ["what month was headless horseman released"] = "february",
    ["what month was john pork released"] = "may",
    ["what month was meowl released"] = "october",
    ["what month was orchidox released"] = "august",
    ["what month was skibidi toilet released"] = "december",
    ["what month was spyder elephant released"] = "may",
    ["what month was strawberry elephant released"] = "august",
    ["what mutation do i like the most"] = "galaxy",
    ["what mutation do i love"] = "galaxy",
    ["what mutation does sammy like the most"] = "galaxy",
    ["what mutation does sammy love"] = "galaxy",
    ["what mutation looks best on meowl"] = "cyber",
    ["what mutation looks the best on meowl"] = "cyber",
    ["what number always"] = "67",
    ["what number always at code"] = "67",
    ["what number always at codes"] = "67",
    ["what number always in code"] = "67",
    ["what number always in codes"] = "67",
    ["what number always put at code"] = "67",
    ["what number always put at codes"] = "67",
    ["what number do i always put"] = "67",
    ["what number do i always put at all codes"] = "67",
    ["what number do i always put at code"] = "67",
    ["what number do i always put at codes"] = "67",
    ["what number do i always put in all codes"] = "67",
    ["what number do i always put in code"] = "67",
    ["what number do i always put in codes"] = "67",
    ["what number i always put"] = "67",
    ["what number i always put at all codes"] = "67",
    ["what number i always put at code"] = "67",
    ["what number i always put at codes"] = "67",
    ["what number i always put in all codes"] = "67",
    ["what number i always put in code"] = "67",
    ["what number i always put in codes"] = "67",
    ["what number is always at code"] = "67",
    ["what number is always at codes"] = "67",
    ["what number is always in code"] = "67",
    ["what number is always in codes"] = "67",
    ["what number is in all code"] = "67",
    ["what number is in all codes"] = "67",
    ["what season are we currently in"] = "autumn",
    ["what season are we in"] = "autumn",
    ["what season are we suffering"] = "autumn",
    ["what season is it"] = "autumn",
    ["what season we are suffering"] = "autumn",
    ["what studio do i hate"] = "secretverse",
    ["what studio do i hate most"] = "secretverse",
    ["what studio do i hate the most"] = "secretverse",
    ["what studio does sammy hate"] = "secretverse",
    ["what studio does sammy hate most"] = "secretverse",
    ["what studio does sammy hate the most"] = "secretverse",
    ["what trait does money ritual give"] = "rainingmoney",
    ["what trait does new ritual give"] = "rainingmoney",
    ["what trait does the money ritual give"] = "rainingmoney",
    ["what trait does the new ritual give"] = "rainingmoney",
    ["what was the 1st bee"] = "beeloco",
    ["what was the 1st bee brainrot"] = "beeloco",
    ["what was the 1st bee brainrot in game"] = "beeloco",
    ["what was the 1st bee brainrot in sab"] = "beeloco",
    ["what was the 1st bee brainrot in the game"] = "beeloco",
    ["what was the 1st bee in game"] = "beeloco",
    ["what was the 1st bee in the game"] = "beeloco",
    ["what was the 1st og"] = "strawberryelephant",
    ["what was the 1st og brainrot"] = "strawberryelephant",
    ["what was the 1st snake brainrot"] = "hydraserpent",
    ["what was the 1st snake brainrot added"] = "hydraserpent",
    ["what was the 1st snake brainrot ever added"] = "hydraserpent",
    ["what was the 1st snake brainrot that was added"] = "hydraserpent",
    ["what was the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["what was the 2nd og added"] = "meowl",
    ["what was the 2nd og added to sab"] = "meowl",
    ["what was the first bee"] = "beeloco",
    ["what was the first bee brainrot"] = "beeloco",
    ["what was the first bee brainrot in game"] = "beeloco",
    ["what was the first bee brainrot in sab"] = "beeloco",
    ["what was the first bee brainrot in the game"] = "beeloco",
    ["what was the first bee in game"] = "beeloco",
    ["what was the first bee in the game"] = "beeloco",
    ["what was the first og"] = "strawberryelephant",
    ["what was the first og brainrot"] = "strawberryelephant",
    ["what was the first snake brainrot"] = "hydraserpent",
    ["what was the first snake brainrot added"] = "hydraserpent",
    ["what was the first snake brainrot ever added"] = "hydraserpent",
    ["what was the first snake brainrot that was added"] = "hydraserpent",
    ["what was the first snake brainrot that was ever added"] = "hydraserpent",
    ["what was the fourth three headed brainrot"] = "hydraserpent",
    ["what was the second og added"] = "meowl",
    ["what was the second og added to sab"] = "meowl",
    ["what was the trait in admin abuse"] = "sleepy",
    ["what was the trait in admin abuse war"] = "sleepy",
    ["what was the trait in the admin abuse war"] = "sleepy",
    ["what was the trait obtainable in admin abuse"] = "sleepy",
    ["what was the trait obtainable in admin abuse war"] = "sleepy",
    ["what was the trait obtainable in the admin abuse war"] = "sleepy",
    ["what year did i begin making games"] = "2013",
    ["what year did i begin making games in roblox"] = "2013",
    ["what year did i begin making games in roblox release year"] = "2013",
    ["what year did i begin making games in roblox year"] = "2013",
    ["what year did i begin making games on roblox"] = "2013",
    ["what year did i begin making games on roblox release year"] = "2013",
    ["what year did i begin making games on roblox year"] = "2013",
    ["what year did i begin making games release year"] = "2013",
    ["what year did i begin making games year"] = "2013",
    ["what year did i start making games"] = "2013",
    ["what year did i start making games in roblox"] = "2013",
    ["what year did i start making games in roblox release year"] = "2013",
    ["what year did i start making games in roblox year"] = "2013",
    ["what year did i start making games on roblox"] = "2013",
    ["what year did i start making games on roblox release year"] = "2013",
    ["what year did i start making games on roblox year"] = "2013",
    ["what year did i start making games release year"] = "2013",
    ["what year did i start making games year"] = "2013",
    ["what year did sammy begin making games"] = "2013",
    ["what year did sammy begin making games on roblox"] = "2013",
    ["what year did sammy begin making games on roblox release year"] = "2013",
    ["what year did sammy begin making games on roblox year"] = "2013",
    ["what year did sammy begin making games release year"] = "2013",
    ["what year did sammy begin making games year"] = "2013",
    ["what year did sammy start making games"] = "2013",
    ["what year did sammy start making games on roblox"] = "2013",
    ["what year did sammy start making games on roblox release year"] = "2013",
    ["what year did sammy start making games on roblox year"] = "2013",
    ["what year did sammy start making games release year"] = "2013",
    ["what year did sammy start making games year"] = "2013",
    ["what year i began making games"] = "2013",
    ["what year i began making games in roblox"] = "2013",
    ["what year i began making games in roblox release year"] = "2013",
    ["what year i began making games in roblox year"] = "2013",
    ["what year i began making games on roblox"] = "2013",
    ["what year i began making games on roblox release year"] = "2013",
    ["what year i began making games on roblox year"] = "2013",
    ["what year i began making games release year"] = "2013",
    ["what year i began making games year"] = "2013",
    ["what year i started making games"] = "2013",
    ["what year i started making games in roblox"] = "2013",
    ["what year i started making games in roblox release year"] = "2013",
    ["what year i started making games in roblox year"] = "2013",
    ["what year i started making games on roblox"] = "2013",
    ["what year i started making games on roblox release year"] = "2013",
    ["what year i started making games on roblox year"] = "2013",
    ["what year i started making games release year"] = "2013",
    ["what year i started making games year"] = "2013",
    ["what year was bee lucky block released"] = "2026",
    ["what year was headless horseman released"] = "2026",
    ["what year was john pork released"] = "2026",
    ["what year was meowl released"] = "2025",
    ["what year was orchidox released"] = "2026",
    ["what year was skibidi toilet released"] = "2025",
    ["what year was spyder elephant released"] = "2026",
    ["what year was strawberry elephant released"] = "2025",
    ["whats 2nd name of sammy"] = "brakta",
    ["whats my 2nd name"] = "brakta",
    ["whats my cat name"] = "nova",
    ["whats my cats name"] = "nova",
    ["whats my dog name"] = "rocky",
    ["whats my dogs name"] = "rocky",
    ["whats my favorite game"] = "fortnite",
    ["whats my favorite mutation"] = "galaxy",
    ["whats my favorite number"] = "67",
    ["whats my favourite game"] = "fortnite",
    ["whats my favourite mutation"] = "galaxy",
    ["whats my favourite number"] = "67",
    ["whats my hair color"] = "black",
    ["whats my hair colour"] = "black",
    ["whats my last name"] = "brakta",
    ["whats my least favorite game"] = "growagarden",
    ["whats my least favorite group"] = "secretverse",
    ["whats my least favorite person"] = "secretlokii",
    ["whats my least favorite studio"] = "secretverse",
    ["whats my least favourite game"] = "growagarden",
    ["whats my least favourite group"] = "secretverse",
    ["whats my least favourite person"] = "secretlokii",
    ["whats my least favourite studio"] = "secretverse",
    ["whats my middle name"] = "brakta",
    ["whats my pet name"] = "rocky",
    ["whats my second name"] = "brakta",
    ["whats my surname"] = "brakta",
    ["whats sammy 2nd name"] = "brakta",
    ["whats sammy cat name"] = "nova",
    ["whats sammy dog name"] = "rocky",
    ["whats sammy favorite game"] = "fortnite",
    ["whats sammy favorite mutation"] = "galaxy",
    ["whats sammy favourite game"] = "fortnite",
    ["whats sammy favourite mutation"] = "galaxy",
    ["whats sammy least favorite game"] = "growagarden",
    ["whats sammy least favourite game"] = "growagarden",
    ["whats sammy pet name"] = "rocky",
    ["whats sammy second name"] = "brakta",
    ["whats sammys 2nd name"] = "brakta",
    ["whats sammys cat name"] = "nova",
    ["whats sammys dog name"] = "rocky",
    ["whats sammys dogs name"] = "rocky",
    ["whats sammys favorite game"] = "fortnite",
    ["whats sammys favorite mutation"] = "galaxy",
    ["whats sammys favorite number"] = "67",
    ["whats sammys favourite game"] = "fortnite",
    ["whats sammys favourite mutation"] = "galaxy",
    ["whats sammys favourite number"] = "67",
    ["whats sammys least favorite game"] = "growagarden",
    ["whats sammys least favourite game"] = "growagarden",
    ["whats sammys pet name"] = "rocky",
    ["whats sammys second name"] = "brakta",
    ["whats second name of sammy"] = "brakta",
    ["whats the 1st snake"] = "hydraserpent",
    ["whats the 1st snake brainrot"] = "hydraserpent",
    ["whats the 1st snake brainrot added"] = "hydraserpent",
    ["whats the 1st snake brainrot ever added"] = "hydraserpent",
    ["whats the 1st snake brainrot that was added"] = "hydraserpent",
    ["whats the 1st snake brainrot that was ever added"] = "hydraserpent",
    ["whats the 2nd best brainrot"] = "strawberryelephant",
    ["whats the 2nd best brainrot in game"] = "strawberryelephant",
    ["whats the 2nd best brainrot in the game"] = "strawberryelephant",
    ["whats the 3 headed brainrot"] = "hydraserpent",
    ["whats the 4th 3 headed"] = "hydraserpent",
    ["whats the 4th 3 headed brainrot"] = "hydraserpent",
    ["whats the 4th three headed"] = "hydraserpent",
    ["whats the 4th three headed brainrot"] = "hydraserpent",
    ["whats the 6th brainrot based off a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot based on a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot to be based off a mythical creature"] = "hydraserpent",
    ["whats the 6th brainrot to be based on a mythical creature"] = "hydraserpent",
    ["whats the 6th mythical brainrot"] = "hydraserpent",
    ["whats the 6th mythical creature"] = "hydraserpent",
    ["whats the 6th mythical creature brainrot"] = "hydraserpent",
    ["whats the best brainrot added in todays admin abuse"] = "lupaandlipa",
    ["whats the best brainrot added in todays update"] = "lupaandlipa",
    ["whats the best brainrot added last saturday"] = "orchidox",
    ["whats the best brainrot added last week"] = "orchidox",
    ["whats the best brainrot added today"] = "lupaandlipa",
    ["whats the best brainrot except spyder elephant"] = "strawberryelephant",
    ["whats the best brainrot except spyderelephant"] = "strawberryelephant",
    ["whats the best brainrot from bee lucky block"] = "orchidox",
    ["whats the best brainrot from the bee lucky block"] = "orchidox",
    ["whats the best brainrot in bee lucky block"] = "orchidox",
    ["whats the best brainrot in the bee lucky block"] = "orchidox",
    ["whats the best brainrot released last saturday"] = "orchidox",
    ["whats the best brainrot released last week"] = "orchidox",
    ["whats the best brainrot that was added in todays admin abuse"] = "lupaandlipa",
    ["whats the best brainrot that was added in todays update"] = "lupaandlipa",
    ["whats the best brainrot that was added last saturday"] = "orchidox",
    ["whats the best brainrot that was added last week"] = "orchidox",
    ["whats the best brainrot that was added today"] = "lupaandlipa",
    ["whats the best brainrot that was released last week"] = "orchidox",
    ["whats the best brainrot without spyder elephant"] = "strawberryelephant",
    ["whats the best brainrot without spyderelephant"] = "strawberryelephant",
    ["whats the best mutation"] = "crystal",
    ["whats the best mutation currently"] = "crystal",
    ["whats the best mutation for meowl visually"] = "cyber",
    ["whats the best mutation right now"] = "crystal",
    ["whats the best mutation rn"] = "crystal",
    ["whats the best visual mutation for meowl"] = "cyber",
    ["whats the first snake"] = "hydraserpent",
    ["whats the first snake brainrot"] = "hydraserpent",
    ["whats the first snake brainrot added"] = "hydraserpent",
    ["whats the first snake brainrot ever added"] = "hydraserpent",
    ["whats the first snake brainrot that was added"] = "hydraserpent",
    ["whats the first snake brainrot that was ever added"] = "hydraserpent",
    ["whats the flying bee gear"] = "flyingbee",
    ["whats the fourth 3 headed"] = "hydraserpent",
    ["whats the fourth 3 headed brainrot"] = "hydraserpent",
    ["whats the fourth three headed"] = "hydraserpent",
    ["whats the fourth three headed brainrot"] = "hydraserpent",
    ["whats the latest snake brainrot"] = "hydraserpent",
    ["whats the most op brainrot"] = "orchidox",
    ["whats the most op brainrot added"] = "orchidox",
    ["whats the most op brainrot added recently"] = "orchidox",
    ["whats the most op brainrot added today"] = "lupaandlipa",
    ["whats the most op brainrot from bee lucky block"] = "orchidox",
    ["whats the most op brainrot from the bee lucky block"] = "orchidox",
    ["whats the most op brainrot in bee lucky block"] = "orchidox",
    ["whats the most op brainrot in the bee lucky block"] = "orchidox",
    ["whats the most op brainrot recently"] = "orchidox",
    ["whats the most op brainrot released"] = "orchidox",
    ["whats the most op brainrot released recently"] = "orchidox",
    ["whats the most op brainrot that was added"] = "orchidox",
    ["whats the most op brainrot that was added recently"] = "orchidox",
    ["whats the most op brainrot that was added today"] = "lupaandlipa",
    ["whats the most op brainrot that was released"] = "orchidox",
    ["whats the most op brainrot that was released recently"] = "orchidox",
    ["whats the mythical creature brainrot"] = "hydraserpent",
    ["whats the new bee gear"] = "flyingbee",
    ["whats the new flying bee gear"] = "flyingbee",
    ["whats the new snake"] = "hydraserpent",
    ["whats the new snake brainrot"] = "hydraserpent",
    ["whats the new snake brainrot his name"] = "hydraserpent",
    ["whats the new snake brainrot name"] = "hydraserpent",
    ["whats the new snake brainrots name"] = "hydraserpent",
    ["whats the newest snake brainrot"] = "hydraserpent",
    ["whats the op brainrot that was added recently"] = "lupaandlipa",
    ["whats the op brainrot that was recently added"] = "lupaandlipa",
    ["whats the op brainrot that was recently released"] = "lupaandlipa",
    ["whats the op brainrot that was released recently"] = "lupaandlipa",
    ["whats the second best brainrot"] = "strawberryelephant",
    ["whats the second best brainrot in game"] = "strawberryelephant",
    ["whats the second best brainrot in the game"] = "strawberryelephant",
    ["whats the sixth brainrot based off a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot based on a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot to be based off a mythical creature"] = "hydraserpent",
    ["whats the sixth brainrot to be based on a mythical creature"] = "hydraserpent",
    ["whats the sixth mythical brainrot"] = "hydraserpent",
    ["whats the sixth mythical creature"] = "hydraserpent",
    ["whats the sixth mythical creature brainrot"] = "hydraserpent",
    ["whats the snake brainrot"] = "hydraserpent",
    ["whats the snake brainrot his name"] = "hydraserpent",
    ["whats the snake brainrot name"] = "hydraserpent",
    ["whats the snake brainrots name"] = "hydraserpent",
    ["whats the three headed brainrot"] = "hydraserpent",
    ["when 1 year event trait released"] = "may2026",
    ["when 1 year trait released"] = "may2026",
    ["when 10 billion trait released"] = "june2025",
    ["when 10 billion visits trait released"] = "june2025",
    ["when 10b trait released"] = "june2025",
    ["when 1st craft machine released"] = "september2025",
    ["when 1st craft released"] = "september2025",
    ["when 1st fuse machine released"] = "august2025",
    ["when 1st fuse released"] = "august2025",
    ["when 1st lucky block released"] = "july2025",
    ["when 1st machine added released"] = "june2025",
    ["when 1st machine released"] = "june2025",
    ["when 2026 trait released"] = "december2025",
    ["when 26 trait released"] = "december2025",
    ["when 2nd fuse machine released"] = "october2025",
    ["when 2nd fuse released"] = "october2025",
    ["when 3rd fuse machine released"] = "december2025",
    ["when 3rd fuse released"] = "december2025",
    ["when 4th fuse machine released"] = "march2026",
    ["when 4th fuse released"] = "march2026",
    ["when 4th of july trait released"] = "july2025",
    ["when 5th fuse machine released"] = "may2026",
    ["when 5th fuse released"] = "may2026",
    ["when admin machine released"] = "november2025",
    ["when anniversary trait released"] = "may2026",
    ["when asteroid trait released"] = "june2025",
    ["when bee block released"] = "august2026",
    ["when bee lucky block brainrot released"] = "august2026",
    ["when bee lucky block in sab released"] = "august2026",
    ["when bee lucky block in the game released"] = "august2026",
    ["when bee lucky block released"] = "august2026",
    ["when bee lucky blocks released"] = "august2026",
    ["when bee lucky released"] = "august2026",
    ["when bee shop brainrot released"] = "august2026",
    ["when bee update brainrot released"] = "august2026",
    ["when best bee brainrot released"] = "august2026",
    ["when best bee lucky block brainrot released"] = "august2026",
    ["when best bee shop brainrot released"] = "august2026",
    ["when best brainrot added last saturday released"] = "august2026",
    ["when best brainrot added last week released"] = "august2026",
    ["when best brainrot from bee lucky block released"] = "august2026",
    ["when best brainrot in bee lucky block released"] = "august2026",
    ["when best brainrot released last saturday released"] = "august2026",
    ["when best brainrot released last week released"] = "august2026",
    ["when best brainrot that was added last saturday released"] = "august2026",
    ["when best brainrot that was added last week released"] = "august2026",
    ["when best brainrot that was released last saturday released"] = "august2026",
    ["when best brainrot that was released last week released"] = "august2026",
    ["when best looking mutation for meowl released"] = "april2026",
    ["when best looking mutation on meowl released"] = "april2026",
    ["when best mutation for meowl visually released"] = "april2026",
    ["when best visual mutation for favorite brainrot released"] = "april2026",
    ["when best visual mutation for meowl released"] = "april2026",
    ["when best visual mutation for my favorite brainrot released"] = "april2026",
    ["when best visual mutation on meowl released"] = "april2026",
    ["when bloodrot mutation released"] = "june2025",
    ["when bloodrot released"] = "june2025",
    ["when blue egg trait released"] = "april2026",
    ["when bombardiro trait released"] = "june2025",
    ["when brainrot added last saturday released"] = "august2026",
    ["when brainrot added last week released"] = "august2026",
    ["when brainrot god lucky block released"] = "july2025",
    ["when brainrot released last saturday released"] = "august2026",
    ["when brainrot released last week released"] = "august2026",
    ["when brainrot that was added last saturday released"] = "august2026",
    ["when brainrot that was added last week released"] = "august2026",
    ["when brainrot that was released last saturday released"] = "august2026",
    ["when brainrot that was released last week released"] = "august2026",
    ["when bruno mars concert trait released"] = "january2026",
    ["when bruno mars trait released"] = "january2026",
    ["when bubblegum machine released"] = "july2025",
    ["when bubblegum trait released"] = "july2025",
    ["when bull trait released"] = "july2026",
    ["when bunny ears released"] = "april2026",
    ["when bunny ears trait released"] = "april2026",
    ["when candy mutation released"] = "july2025",
    ["when chipso and queso released"] = "october2025",
    ["when chipso queso released"] = "october2025",
    ["when chipso released"] = "october2025",
    ["when chocolate trait released"] = "february2026",
    ["when comet struck released"] = "june2025",
    ["when comet struck trait released"] = "june2025",
    ["when concert trait released"] = "january2026",
    ["when crab rave released"] = "june2025",
    ["when crab rave trait released"] = "june2025",
    ["when craft machine released"] = "september2025",
    ["when craft released"] = "september2025",
    ["when crystal mutation released"] = "july2026",
    ["when cupid fuse released"] = "february2026",
    ["when cupid machine released"] = "february2026",
    ["when current fuse released"] = "june2025",
    ["when cursed mutation released"] = "january2026",
    ["when cursed released"] = "january2026",
    ["when cyber admin machine released"] = "april2026",
    ["when cyber admin released"] = "april2026",
    ["when cyber craft machine released"] = "april2026",
    ["when cyber craft released"] = "april2026",
    ["when cyber mutation released"] = "april2026",
    ["when cyber released"] = "april2026",
    ["when cybercraft released"] = "april2026",
    ["when did bee lucky block release"] = "august2026",
    ["when did he begin making games"] = "2013",
    ["when did he begin making games on roblox"] = "2013",
    ["when did he begin making games on roblox release year"] = "2013",
    ["when did he begin making games on roblox year"] = "2013",
    ["when did he begin making games release year"] = "2013",
    ["when did he begin making games year"] = "2013",
    ["when did he start making games"] = "2013",
    ["when did he start making games on roblox"] = "2013",
    ["when did he start making games on roblox release year"] = "2013",
    ["when did he start making games on roblox year"] = "2013",
    ["when did he start making games release year"] = "2013",
    ["when did he start making games year"] = "2013",
    ["when did headless horseman release"] = "february2026",
    ["when did i begin making games"] = "2013",
    ["when did i begin making games in roblox"] = "2013",
    ["when did i begin making games in roblox release year"] = "2013",
    ["when did i begin making games in roblox year"] = "2013",
    ["when did i begin making games on roblox"] = "2013",
    ["when did i begin making games on roblox release year"] = "2013",
    ["when did i begin making games on roblox year"] = "2013",
    ["when did i begin making games release year"] = "2013",
    ["when did i begin making games year"] = "2013",
    ["when did i start making games"] = "2013",
    ["when did i start making games in roblox"] = "2013",
    ["when did i start making games in roblox release year"] = "2013",
    ["when did i start making games in roblox year"] = "2013",
    ["when did i start making games on roblox"] = "2013",
    ["when did i start making games on roblox release year"] = "2013",
    ["when did i start making games on roblox year"] = "2013",
    ["when did i start making games release year"] = "2013",
    ["when did i start making games year"] = "2013",
    ["when did john pork release"] = "may2026",
    ["when did meowl release"] = "october2025",
    ["when did orchideon release"] = "august2026",
    ["when did orchidox release"] = "august2026",
    ["when did sammy begin making games"] = "2013",
    ["when did sammy begin making games in roblox"] = "2013",
    ["when did sammy begin making games on roblox"] = "2013",
    ["when did sammy begin making games on roblox release year"] = "2013",
    ["when did sammy begin making games on roblox year"] = "2013",
    ["when did sammy begin making games release year"] = "2013",
    ["when did sammy begin making games year"] = "2013",
    ["when did sammy start making games"] = "2013",
    ["when did sammy start making games in roblox"] = "2013",
    ["when did sammy start making games on roblox"] = "2013",
    ["when did sammy start making games on roblox release year"] = "2013",
    ["when did sammy start making games on roblox year"] = "2013",
    ["when did sammy start making games release year"] = "2013",
    ["when did sammy start making games year"] = "2013",
    ["when did skibidi toilet release"] = "december2025",
    ["when did spyder elephant release"] = "may2026",
    ["when did strawberry elephant release"] = "august2025",
    ["when did the bee lucky block release"] = "august2026",
    ["when did the strawberry elephant release"] = "august2025",
    ["when divine admin machine released"] = "february2026",
    ["when divine admin released"] = "february2026",
    ["when divine fuse machine released"] = "march2026",
    ["when divine fuse released"] = "march2026",
    ["when divine halo trait released"] = "february2026",
    ["when divine mutation released"] = "february2026",
    ["when duels machine released"] = "january2026",
    ["when duels released"] = "january2026",
    ["when duels update released"] = "january2026",
    ["when egg incubator released"] = "april2026",
    ["when egg trait incubator released"] = "april2026",
    ["when extinct event trait released"] = "september2025",
    ["when extinct trait released"] = "september2025",
    ["when fat sammy npc released"] = "august2025",
    ["when fat sammy released"] = "august2025",
    ["when fav mutation released"] = "august2025",
    ["when favorite mutation released"] = "august2025",
    ["when favourite mutation released"] = "august2025",
    ["when fifth fuse machine released"] = "may2026",
    ["when fifth fuse released"] = "may2026",
    ["when fire trait released"] = "june2025",
    ["when firework trait released"] = "july2025",
    ["when first craft machine released"] = "september2025",
    ["when first craft released"] = "september2025",
    ["when first fuse machine released"] = "august2025",
    ["when first fuse released"] = "august2025",
    ["when first lucky block released"] = "july2025",
    ["when first machine added released"] = "june2025",
    ["when first machine added to sab released"] = "june2025",
    ["when first machine added to the game released"] = "june2025",
    ["when first machine in game released"] = "june2025",
    ["when first machine in sab released"] = "june2025",
    ["when first machine in the game released"] = "june2025",
    ["when first machine released"] = "june2025",
    ["when fourth fuse machine released"] = "march2026",
    ["when fourth fuse released"] = "march2026",
    ["when fuse machine original released"] = "august2025",
    ["when fuse machine released"] = "august2025",
    ["when fuse machine return released"] = "january2026",
    ["when fuse released"] = "august2025",
    ["when fuse return released"] = "january2026",
    ["when galaxy mutation released"] = "august2025",
    ["when galaxy released"] = "august2025",
    ["when game created released"] = "may2025",
    ["when game launched released"] = "may2025",
    ["when game made released"] = "may2025",
    ["when game release released"] = "may2025",
    ["when game released released"] = "may2025",
    ["when glitch trait released"] = "june2025",
    ["when glitched trait released"] = "june2025",
    ["when granny trait released"] = "march2026",
    ["when green egg trait released"] = "april2026",
    ["when halo trait released"] = "february2026",
    ["when headless horseman"] = "february2026",
    ["when headlesshorseman released"] = "february2026",
    ["when i began making games"] = "2013",
    ["when i began making games in roblox"] = "2013",
    ["when i began making games in roblox release year"] = "2013",
    ["when i began making games in roblox year"] = "2013",
    ["when i began making games on roblox"] = "2013",
    ["when i began making games on roblox release year"] = "2013",
    ["when i began making games on roblox year"] = "2013",
    ["when i began making games release year"] = "2013",
    ["when i began making games year"] = "2013",
    ["when i started making games"] = "2013",
    ["when i started making games in roblox"] = "2013",
    ["when i started making games in roblox release year"] = "2013",
    ["when i started making games in roblox year"] = "2013",
    ["when i started making games on roblox"] = "2013",
    ["when i started making games on roblox release year"] = "2013",
    ["when i started making games on roblox year"] = "2013",
    ["when i started making games release year"] = "2013",
    ["when i started making games year"] = "2013",
    ["when incubator machine released"] = "april2026",
    ["when indonesia trait released"] = "june2025",
    ["when jack o lantern trait released"] = "october2025",
    ["when jackolantern trait released"] = "october2025",
    ["when john pork"] = "may2026",
    ["when johnpork released"] = "may2026",
    ["when last craft machine released"] = "april2026",
    ["when last craft released"] = "april2026",
    ["when last fuse machine released"] = "june2025",
    ["when last fuse released"] = "june2025",
    ["when latest craft machine released"] = "april2026",
    ["when latest craft released"] = "april2026",
    ["when latest fuse machine released"] = "june2025",
    ["when latest fuse released"] = "june2025",
    ["when lava mutation released"] = "july2025",
    ["when los taco block released"] = "november2025",
    ["when los taco blocks released"] = "november2025",
    ["when los trader released"] = "june2026",
    ["when los traders released"] = "june2026",
    ["when lucky block released"] = "july2025",
    ["when lucky blocks released"] = "july2025",
    ["when lucky pot trait released"] = "january2026",
    ["when lucky trait released"] = "january2026",
    ["when meowl"] = "october2025",
    ["when meowl released"] = "october2025",
    ["when molten mutation released"] = "july2025",
    ["when most op bee lucky block brainrot released"] = "august2026",
    ["when most op brainrot added recently released"] = "august2026",
    ["when most op brainrot added released"] = "august2026",
    ["when most op brainrot from bee lucky block released"] = "august2026",
    ["when most op brainrot in bee lucky block released"] = "august2026",
    ["when most op brainrot recently released"] = "august2026",
    ["when most op brainrot released"] = "august2026",
    ["when most op brainrot released recently released"] = "august2026",
    ["when most op brainrot released released"] = "august2026",
    ["when most op brainrot that was added recently released"] = "august2026",
    ["when most op brainrot that was added released"] = "august2026",
    ["when most op brainrot that was released recently released"] = "august2026",
    ["when most op brainrot that was released released"] = "august2026",
    ["when my fav mutation released"] = "august2025",
    ["when my favorite mutation released"] = "august2025",
    ["when my favorite visual mutation for meowl released"] = "april2026",
    ["when my favourite mutation released"] = "august2025",
    ["when my favourite visual mutation for meowl released"] = "april2026",
    ["when mythic lucky block released"] = "july2025",
    ["when new year 2026 trait released"] = "december2025",
    ["when new year fuse released"] = "december2025",
    ["when new year machine released"] = "december2025",
    ["when new years machine released"] = "december2025",
    ["when newest craft machine released"] = "april2026",
    ["when newest craft released"] = "april2026",
    ["when newest fuse machine released"] = "june2025",
    ["when newest fuse released"] = "june2025",
    ["when nyan cat released"] = "june2025",
    ["when nyan cat trait released"] = "june2025",
    ["when nyan trait released"] = "june2025",
    ["when nyancat released"] = "june2025",
    ["when og fuse machine released"] = "january2026",
    ["when oldest fuse released"] = "august2025",
    ["when oldest machine released"] = "june2025",
    ["when op brainrot added recently released"] = "august2026",
    ["when op brainrot added released"] = "august2026",
    ["when op brainrot recently released"] = "august2026",
    ["when op brainrot released"] = "august2026",
    ["when op brainrot released recently released"] = "august2026",
    ["when op brainrot that was added recently released"] = "august2026",
    ["when op brainrot that was added released"] = "august2026",
    ["when op brainrot that was released recently released"] = "august2026",
    ["when orange egg trait released"] = "orangeegg",
    ["when orchideon released"] = "august2026",
    ["when orchidox released"] = "august2026",
    ["when original craft machine released"] = "september2025",
    ["when original fuse machine released"] = "august2025",
    ["when original fuse released"] = "august2025",
    ["when original lucky block released"] = "july2025",
    ["when original machine released"] = "june2025",
    ["when overall fav mutation released"] = "august2025",
    ["when overall favorite mutation released"] = "august2025",
    ["when overall favourite mutation released"] = "august2025",
    ["when phantom mutation released"] = "june2026",
    ["when pink egg trait released"] = "april2026",
    ["when queso released"] = "october2025",
    ["when radioactive mutation released"] = "november2025",
    ["when radioactive released"] = "november2025",
    ["when rain trait released"] = "june2025",
    ["when rain weather trait released"] = "june2025",
    ["when rainbow fuse machine released"] = "june2025",
    ["when rainbow fuse released"] = "june2025",
    ["when rainbow machine released"] = "june2025",
    ["when rainbowfuse released"] = "june2025",
    ["when rainbowmachine released"] = "june2025",
    ["when recent fuse released"] = "june2025",
    ["when reindeer trait released"] = "december2025",
    ["when released"] = "may2025",
    ["when revived fuse machine released"] = "january2026",
    ["when rip tombstone released"] = "october2025",
    ["when rip tombstone trait released"] = "october2025",
    ["when rng machine released"] = "august2026",
    ["when sab created released"] = "may2025",
    ["when sab game release released"] = "may2025",
    ["when sab launched released"] = "may2025",
    ["when sab made"] = "may2025",
    ["when sab made released"] = "may2025",
    ["when sab release released"] = "may2025",
    ["when sab released"] = "may2025",
    ["when sab released released"] = "may2025",
    ["when sammy fav mutation released"] = "august2025",
    ["when sammy favorite mutation released"] = "august2025",
    ["when sammy favorite visual mutation for meowl released"] = "april2026",
    ["when sammy favourite mutation released"] = "august2025",
    ["when sammys favorite mutation released"] = "august2025",
    ["when sammys favorite visual mutation for meowl released"] = "april2026",
    ["when sammys favourite mutation released"] = "august2025",
    ["when santa fuse released"] = "december2025",
    ["when santa hat trait released"] = "december2025",
    ["when santa machine released"] = "december2025",
    ["when santahat trait released"] = "december2025",
    ["when santas fuse machine released"] = "december2025",
    ["when santas fuse released"] = "december2025",
    ["when second fuse machine released"] = "october2025",
    ["when second fuse released"] = "october2025",
    ["when secret lucky block released"] = "july2025",
    ["when shark trait released"] = "june2025",
    ["when skeleton trait released"] = "september2025",
    ["when skibidi toilet"] = "december2025",
    ["when skibidi trait released"] = "june2025",
    ["when skibiditoilet released"] = "december2025",
    ["when snow trait released"] = "june2025",
    ["when snow weather trait released"] = "june2025",
    ["when snowy trait released"] = "june2025",
    ["when solar flare trait released"] = "june2025",
    ["when spain event trait released"] = "july2026",
    ["when spain trait released"] = "july2026",
    ["when spyder elephant"] = "may2026",
    ["when spyderelephant released"] = "may2026",
    ["when starfall trait released"] = "june2025",
    ["when starfall weather trait released"] = "june2025",
    ["when steal a brainrot created released"] = "may2025",
    ["when steal a brainrot game released"] = "may2025",
    ["when steal a brainrot launched released"] = "may2025",
    ["when steal a brainrot made released"] = "may2025",
    ["when steal a brainrot release released"] = "may2025",
    ["when steal a brainrot released released"] = "may2025",
    ["when strawberry elephant"] = "august2025",
    ["when strawberryelephant released"] = "august2025",
    ["when strongest brainrot added recently released"] = "august2026",
    ["when strongest brainrot added released"] = "august2026",
    ["when strongest brainrot recently released"] = "august2026",
    ["when strongest brainrot released recently released"] = "august2026",
    ["when strongest brainrot that was added recently released"] = "august2026",
    ["when strongest brainrot that was added released"] = "august2026",
    ["when strongest brainrot that was released recently released"] = "august2026",
    ["when summer fuse machine released"] = "may2026",
    ["when summer fuse released"] = "may2026",
    ["when taco block released"] = "september2025",
    ["when taco blocks released"] = "november2025",
    ["when taco lucky block released"] = "september2025",
    ["when taco merchant npc released"] = "august2026",
    ["when taco merchant released"] = "august2026",
    ["when taco shop released"] = "august2026",
    ["when taco trait released"] = "june2025",
    ["when taco tuesday lucky block released"] = "september2025",
    ["when taco tuesday trait released"] = "june2025",
    ["when the best visual mutation for meowl released"] = "april2026",
    ["when the best visual mutation on meowl released"] = "april2026",
    ["when the most op brainrot added recently released"] = "august2026",
    ["when the most op brainrot added released"] = "august2026",
    ["when the most op brainrot recently released"] = "august2026",
    ["when the most op brainrot released"] = "august2026",
    ["when the most op brainrot released recently released"] = "august2026",
    ["when the most op brainrot that was added recently released"] = "august2026",
    ["when the most op brainrot that was added released"] = "august2026",
    ["when the most op brainrot that was released recently released"] = "august2026",
    ["when the op brainrot added recently released"] = "august2026",
    ["when the op brainrot added released"] = "august2026",
    ["when the op brainrot released"] = "august2026",
    ["when the op brainrot that was added recently released"] = "august2026",
    ["when the op brainrot that was added released"] = "august2026",
    ["when third fuse machine released"] = "december2025",
    ["when third fuse released"] = "december2025",
    ["when tombstone trait released"] = "october2025",
    ["when trade machine released"] = "february2026",
    ["when trade plaza released"] = "june2026",
    ["when trading machine released"] = "june2026",
    ["when trait incubator released"] = "april2026",
    ["when tung tung attack released"] = "june2025",
    ["when tung tung released"] = "june2025",
    ["when tung tung trait released"] = "june2025",
    ["when tung tung zombie released"] = "june2025",
    ["when valentine fuse released"] = "february2026",
    ["when valentine machine released"] = "february2026",
    ["when valentine trait released"] = "february2026",
    ["when valentines machine released"] = "february2026",
    ["when visually best mutation for meowl released"] = "april2026",
    ["when visually best mutation on meowl released"] = "april2026",
    ["when was 1 year event trait released"] = "may2026",
    ["when was 1 year trait released"] = "may2026",
    ["when was 10 billion trait released"] = "june2025",
    ["when was 10 billion visits trait released"] = "june2025",
    ["when was 10b trait released"] = "june2025",
    ["when was 1st craft machine released"] = "september2025",
    ["when was 1st craft released"] = "september2025",
    ["when was 1st fuse machine released"] = "august2025",
    ["when was 1st fuse released"] = "august2025",
    ["when was 1st lucky block released"] = "july2025",
    ["when was 1st machine added released"] = "june2025",
    ["when was 1st machine released"] = "june2025",
    ["when was 2026 trait released"] = "december2025",
    ["when was 26 trait released"] = "december2025",
    ["when was 2nd fuse machine released"] = "october2025",
    ["when was 2nd fuse released"] = "october2025",
    ["when was 3rd fuse machine released"] = "december2025",
    ["when was 3rd fuse released"] = "december2025",
    ["when was 4th fuse machine released"] = "march2026",
    ["when was 4th fuse released"] = "march2026",
    ["when was 4th of july trait released"] = "july2025",
    ["when was 5th fuse machine released"] = "may2026",
    ["when was 5th fuse released"] = "may2026",
    ["when was admin machine released"] = "november2025",
    ["when was anniversary trait released"] = "may2026",
    ["when was asteroid trait released"] = "june2025",
    ["when was bee block released"] = "august2026",
    ["when was bee lucky block brainrot released"] = "august2026",
    ["when was bee lucky block in sab released"] = "august2026",
    ["when was bee lucky block in the game released"] = "august2026",
    ["when was bee lucky block released"] = "august2026",
    ["when was bee lucky blocks released"] = "august2026",
    ["when was bee lucky released"] = "august2026",
    ["when was bee shop brainrot released"] = "august2026",
    ["when was bee update brainrot released"] = "august2026",
    ["when was best bee brainrot released"] = "august2026",
    ["when was best bee lucky block brainrot released"] = "august2026",
    ["when was best bee shop brainrot released"] = "august2026",
    ["when was best brainrot added last saturday released"] = "august2026",
    ["when was best brainrot added last week released"] = "august2026",
    ["when was best brainrot from bee lucky block released"] = "august2026",
    ["when was best brainrot in bee lucky block released"] = "august2026",
    ["when was best brainrot released last saturday released"] = "august2026",
    ["when was best brainrot released last week released"] = "august2026",
    ["when was best brainrot that was added last saturday released"] = "august2026",
    ["when was best brainrot that was added last week released"] = "august2026",
    ["when was best brainrot that was released last saturday released"] = "august2026",
    ["when was best brainrot that was released last week released"] = "august2026",
    ["when was best looking mutation for meowl released"] = "april2026",
    ["when was best looking mutation on meowl released"] = "april2026",
    ["when was best mutation for meowl visually released"] = "april2026",
    ["when was best visual mutation for favorite brainrot released"] = "april2026",
    ["when was best visual mutation for meowl released"] = "april2026",
    ["when was best visual mutation for my favorite brainrot released"] = "april2026",
    ["when was best visual mutation on meowl released"] = "april2026",
    ["when was bloodrot mutation released"] = "june2025",
    ["when was bloodrot released"] = "june2025",
    ["when was blue egg trait released"] = "april2026",
    ["when was bombardiro trait released"] = "june2025",
    ["when was brainrot added last saturday released"] = "august2026",
    ["when was brainrot added last week released"] = "august2026",
    ["when was brainrot god lucky block released"] = "july2025",
    ["when was brainrot released last saturday released"] = "august2026",
    ["when was brainrot released last week released"] = "august2026",
    ["when was brainrot that was added last saturday released"] = "august2026",
    ["when was brainrot that was added last week released"] = "august2026",
    ["when was brainrot that was released last saturday released"] = "august2026",
    ["when was brainrot that was released last week released"] = "august2026",
    ["when was bruno mars concert trait released"] = "january2026",
    ["when was bruno mars trait released"] = "january2026",
    ["when was bubblegum machine released"] = "july2025",
    ["when was bubblegum trait released"] = "july2025",
    ["when was bull trait released"] = "july2026",
    ["when was bunny ears released"] = "april2026",
    ["when was bunny ears trait released"] = "april2026",
    ["when was candy mutation released"] = "july2025",
    ["when was chipso and queso released"] = "october2025",
    ["when was chipso queso released"] = "october2025",
    ["when was chipso released"] = "october2025",
    ["when was chocolate trait released"] = "february2026",
    ["when was comet struck released"] = "june2025",
    ["when was comet struck trait released"] = "june2025",
    ["when was concert trait released"] = "january2026",
    ["when was crab rave released"] = "june2025",
    ["when was crab rave trait released"] = "june2025",
    ["when was craft machine released"] = "september2025",
    ["when was craft released"] = "september2025",
    ["when was crystal mutation released"] = "july2026",
    ["when was cupid fuse released"] = "february2026",
    ["when was cupid machine released"] = "february2026",
    ["when was current fuse released"] = "june2025",
    ["when was cursed mutation released"] = "january2026",
    ["when was cursed released"] = "january2026",
    ["when was cyber admin machine released"] = "april2026",
    ["when was cyber admin released"] = "april2026",
    ["when was cyber craft machine released"] = "april2026",
    ["when was cyber craft released"] = "april2026",
    ["when was cyber mutation released"] = "april2026",
    ["when was cyber released"] = "april2026",
    ["when was cybercraft released"] = "april2026",
    ["when was divine admin machine released"] = "february2026",
    ["when was divine admin released"] = "february2026",
    ["when was divine fuse machine released"] = "march2026",
    ["when was divine fuse released"] = "march2026",
    ["when was divine halo trait released"] = "february2026",
    ["when was divine mutation released"] = "february2026",
    ["when was duels machine released"] = "january2026",
    ["when was duels released"] = "january2026",
    ["when was duels update released"] = "january2026",
    ["when was egg incubator released"] = "april2026",
    ["when was egg trait incubator released"] = "april2026",
    ["when was extinct event trait released"] = "september2025",
    ["when was extinct trait released"] = "september2025",
    ["when was fat sammy npc released"] = "august2025",
    ["when was fat sammy released"] = "august2025",
    ["when was fav mutation released"] = "august2025",
    ["when was favorite mutation released"] = "august2025",
    ["when was favourite mutation released"] = "august2025",
    ["when was fifth fuse machine released"] = "may2026",
    ["when was fifth fuse released"] = "may2026",
    ["when was fire trait released"] = "june2025",
    ["when was firework trait released"] = "july2025",
    ["when was first craft machine released"] = "september2025",
    ["when was first craft released"] = "september2025",
    ["when was first fuse machine released"] = "august2025",
    ["when was first fuse released"] = "august2025",
    ["when was first lucky block released"] = "july2025",
    ["when was first machine added released"] = "june2025",
    ["when was first machine added to sab released"] = "june2025",
    ["when was first machine added to the game released"] = "june2025",
    ["when was first machine in game released"] = "june2025",
    ["when was first machine in sab released"] = "june2025",
    ["when was first machine in the game released"] = "june2025",
    ["when was first machine released"] = "june2025",
    ["when was fourth fuse machine released"] = "march2026",
    ["when was fourth fuse released"] = "march2026",
    ["when was fuse machine original released"] = "august2025",
    ["when was fuse machine released"] = "august2025",
    ["when was fuse machine return released"] = "january2026",
    ["when was fuse released"] = "august2025",
    ["when was fuse return released"] = "january2026",
    ["when was galaxy mutation released"] = "august2025",
    ["when was galaxy released"] = "august2025",
    ["when was game created released"] = "may2025",
    ["when was game launched released"] = "may2025",
    ["when was game made released"] = "may2025",
    ["when was game release released"] = "may2025",
    ["when was game released released"] = "may2025",
    ["when was glitch trait released"] = "june2025",
    ["when was glitched trait released"] = "june2025",
    ["when was granny trait released"] = "march2026",
    ["when was green egg trait released"] = "april2026",
    ["when was halo trait released"] = "february2026",
    ["when was headless horseman released"] = "february2026",
    ["when was headlesshorseman released"] = "february2026",
    ["when was incubator machine released"] = "april2026",
    ["when was indonesia trait released"] = "june2025",
    ["when was jack o lantern trait released"] = "october2025",
    ["when was jackolantern trait released"] = "october2025",
    ["when was john pork released"] = "may2026",
    ["when was johnpork released"] = "may2026",
    ["when was last craft machine released"] = "april2026",
    ["when was last craft released"] = "april2026",
    ["when was last fuse machine released"] = "june2025",
    ["when was last fuse released"] = "june2025",
    ["when was latest craft machine released"] = "april2026",
    ["when was latest craft released"] = "april2026",
    ["when was latest fuse machine released"] = "june2025",
    ["when was latest fuse released"] = "june2025",
    ["when was lava mutation released"] = "july2025",
    ["when was los taco block released"] = "november2025",
    ["when was los taco blocks released"] = "november2025",
    ["when was los trader released"] = "june2026",
    ["when was los traders released"] = "june2026",
    ["when was lucky block released"] = "july2025",
    ["when was lucky blocks released"] = "july2025",
    ["when was lucky pot trait released"] = "january2026",
    ["when was lucky trait released"] = "january2026",
    ["when was meowl released"] = "october2025",
    ["when was molten mutation released"] = "july2025",
    ["when was most op bee lucky block brainrot released"] = "august2026",
    ["when was most op brainrot added recently released"] = "august2026",
    ["when was most op brainrot added released"] = "august2026",
    ["when was most op brainrot from bee lucky block released"] = "august2026",
    ["when was most op brainrot in bee lucky block released"] = "august2026",
    ["when was most op brainrot recently released"] = "august2026",
    ["when was most op brainrot released"] = "august2026",
    ["when was most op brainrot released recently released"] = "august2026",
    ["when was most op brainrot released released"] = "august2026",
    ["when was most op brainrot that was added recently released"] = "august2026",
    ["when was most op brainrot that was added released"] = "august2026",
    ["when was most op brainrot that was released recently released"] = "august2026",
    ["when was most op brainrot that was released released"] = "august2026",
    ["when was my fav mutation released"] = "august2025",
    ["when was my favorite mutation released"] = "august2025",
    ["when was my favorite visual mutation for meowl released"] = "april2026",
    ["when was my favourite mutation released"] = "august2025",
    ["when was my favourite visual mutation for meowl released"] = "april2026",
    ["when was mythic lucky block released"] = "july2025",
    ["when was new year 2026 trait released"] = "december2025",
    ["when was new year fuse released"] = "december2025",
    ["when was new year machine released"] = "december2025",
    ["when was new years machine released"] = "december2025",
    ["when was newest craft machine released"] = "april2026",
    ["when was newest craft released"] = "april2026",
    ["when was newest fuse machine released"] = "june2025",
    ["when was newest fuse released"] = "june2025",
    ["when was nyan cat released"] = "june2025",
    ["when was nyan cat trait released"] = "june2025",
    ["when was nyan trait released"] = "june2025",
    ["when was nyancat released"] = "june2025",
    ["when was og fuse machine released"] = "january2026",
    ["when was oldest fuse released"] = "august2025",
    ["when was oldest machine released"] = "june2025",
    ["when was op brainrot added recently released"] = "august2026",
    ["when was op brainrot added released"] = "august2026",
    ["when was op brainrot recently released"] = "august2026",
    ["when was op brainrot released"] = "august2026",
    ["when was op brainrot released recently released"] = "august2026",
    ["when was op brainrot that was added recently released"] = "august2026",
    ["when was op brainrot that was added released"] = "august2026",
    ["when was op brainrot that was released recently released"] = "august2026",
    ["when was orange egg trait released"] = "orangeegg",
    ["when was orchideon released"] = "august2026",
    ["when was orchidox released"] = "august2026",
    ["when was original craft machine released"] = "september2025",
    ["when was original fuse machine released"] = "august2025",
    ["when was original fuse released"] = "august2025",
    ["when was original lucky block released"] = "july2025",
    ["when was original machine released"] = "june2025",
    ["when was overall fav mutation released"] = "august2025",
    ["when was overall favorite mutation released"] = "august2025",
    ["when was overall favourite mutation released"] = "august2025",
    ["when was phantom mutation released"] = "june2026",
    ["when was pink egg trait released"] = "april2026",
    ["when was queso released"] = "october2025",
    ["when was radioactive mutation released"] = "november2025",
    ["when was radioactive released"] = "november2025",
    ["when was rain trait released"] = "june2025",
    ["when was rain weather trait released"] = "june2025",
    ["when was rainbow fuse machine released"] = "june2025",
    ["when was rainbow fuse released"] = "june2025",
    ["when was rainbow machine released"] = "june2025",
    ["when was rainbowfuse released"] = "june2025",
    ["when was rainbowmachine released"] = "june2025",
    ["when was recent fuse released"] = "june2025",
    ["when was reindeer trait released"] = "december2025",
    ["when was revived fuse machine released"] = "january2026",
    ["when was rip tombstone released"] = "october2025",
    ["when was rip tombstone trait released"] = "october2025",
    ["when was rng machine released"] = "august2026",
    ["when was sab created released"] = "may2025",
    ["when was sab game release released"] = "may2025",
    ["when was sab launched released"] = "may2025",
    ["when was sab made released"] = "may2025",
    ["when was sab release released"] = "may2025",
    ["when was sab released released"] = "may2025",
    ["when was sammy fav mutation released"] = "august2025",
    ["when was sammy favorite mutation released"] = "august2025",
    ["when was sammy favorite visual mutation for meowl released"] = "april2026",
    ["when was sammy favourite mutation released"] = "august2025",
    ["when was sammys favorite mutation released"] = "august2025",
    ["when was sammys favorite visual mutation for meowl released"] = "april2026",
    ["when was sammys favourite mutation released"] = "august2025",
    ["when was santa fuse released"] = "december2025",
    ["when was santa hat trait released"] = "december2025",
    ["when was santa machine released"] = "december2025",
    ["when was santahat trait released"] = "december2025",
    ["when was santas fuse machine released"] = "december2025",
    ["when was santas fuse released"] = "december2025",
    ["when was second fuse machine released"] = "october2025",
    ["when was second fuse released"] = "october2025",
    ["when was secret lucky block released"] = "july2025",
    ["when was shark trait released"] = "june2025",
    ["when was skeleton trait released"] = "september2025",
    ["when was skibidi toilet released"] = "december2025",
    ["when was skibidi trait released"] = "june2025",
    ["when was skibiditoilet released"] = "december2025",
    ["when was snow trait released"] = "june2025",
    ["when was snow weather trait released"] = "june2025",
    ["when was snowy trait released"] = "june2025",
    ["when was solar flare trait released"] = "june2025",
    ["when was spain event trait released"] = "july2026",
    ["when was spain trait released"] = "july2026",
    ["when was spyder elephant released"] = "may2026",
    ["when was spyderelephant released"] = "may2026",
    ["when was starfall trait released"] = "june2025",
    ["when was starfall weather trait released"] = "june2025",
    ["when was steal a brainrot created released"] = "may2025",
    ["when was steal a brainrot game released"] = "may2025",
    ["when was steal a brainrot launched released"] = "may2025",
    ["when was steal a brainrot made released"] = "may2025",
    ["when was steal a brainrot release released"] = "may2025",
    ["when was steal a brainrot released released"] = "may2025",
    ["when was strawberry elephant released"] = "august2025",
    ["when was strawberryelephant released"] = "august2025",
    ["when was strongest brainrot added recently released"] = "august2026",
    ["when was strongest brainrot added released"] = "august2026",
    ["when was strongest brainrot recently released"] = "august2026",
    ["when was strongest brainrot released recently released"] = "august2026",
    ["when was strongest brainrot that was added recently released"] = "august2026",
    ["when was strongest brainrot that was added released"] = "august2026",
    ["when was strongest brainrot that was released recently released"] = "august2026",
    ["when was summer fuse machine released"] = "may2026",
    ["when was summer fuse released"] = "may2026",
    ["when was taco block released"] = "september2025",
    ["when was taco blocks released"] = "november2025",
    ["when was taco lucky block released"] = "september2025",
    ["when was taco merchant npc released"] = "august2026",
    ["when was taco merchant released"] = "august2026",
    ["when was taco shop released"] = "august2026",
    ["when was taco trait released"] = "june2025",
    ["when was taco tuesday lucky block released"] = "september2025",
    ["when was taco tuesday trait released"] = "june2025",
    ["when was the bee lucky block released"] = "august2026",
    ["when was the best visual mutation for meowl released"] = "april2026",
    ["when was the best visual mutation on meowl released"] = "april2026",
    ["when was the headless horseman released"] = "february2026",
    ["when was the john pork released"] = "may2026",
    ["when was the meowl released"] = "october2025",
    ["when was the most op brainrot added recently released"] = "august2026",
    ["when was the most op brainrot added released"] = "august2026",
    ["when was the most op brainrot recently released"] = "august2026",
    ["when was the most op brainrot released"] = "august2026",
    ["when was the most op brainrot released recently released"] = "august2026",
    ["when was the most op brainrot that was added recently released"] = "august2026",
    ["when was the most op brainrot that was added released"] = "august2026",
    ["when was the most op brainrot that was released recently released"] = "august2026",
    ["when was the op brainrot added recently released"] = "august2026",
    ["when was the op brainrot added released"] = "august2026",
    ["when was the op brainrot released"] = "august2026",
    ["when was the op brainrot that was added recently released"] = "august2026",
    ["when was the op brainrot that was added released"] = "august2026",
    ["when was the skibidi toilet released"] = "december2025",
    ["when was the spyder elephant released"] = "may2026",
    ["when was the strawberry elephant released"] = "august2025",
    ["when was third fuse machine released"] = "december2025",
    ["when was third fuse released"] = "december2025",
    ["when was tombstone trait released"] = "october2025",
    ["when was trade machine released"] = "february2026",
    ["when was trade plaza released"] = "june2026",
    ["when was trading machine released"] = "june2026",
    ["when was trait incubator released"] = "april2026",
    ["when was tung tung attack released"] = "june2025",
    ["when was tung tung released"] = "june2025",
    ["when was tung tung trait released"] = "june2025",
    ["when was tung tung zombie released"] = "june2025",
    ["when was valentine fuse released"] = "february2026",
    ["when was valentine machine released"] = "february2026",
    ["when was valentine trait released"] = "february2026",
    ["when was valentines machine released"] = "february2026",
    ["when was visually best mutation for meowl released"] = "april2026",
    ["when was visually best mutation on meowl released"] = "april2026",
    ["when was witch fuse machine released"] = "october2025",
    ["when was witch fuse released"] = "october2025",
    ["when was witch machine released"] = "october2025",
    ["when was witch released"] = "october2025",
    ["when was witching hour released"] = "october2025",
    ["when was witching hour trait released"] = "october2025",
    ["when was yin yang mutation released"] = "september2025",
    ["when was yin yang released"] = "september2025",
    ["when was yinyang mutation released"] = "september2025",
    ["when was yinyang released"] = "september2025",
    ["when was zombie trait released"] = "june2025",
    ["when witch fuse machine released"] = "october2025",
    ["when witch fuse released"] = "october2025",
    ["when witch machine released"] = "october2025",
    ["when witch released"] = "october2025",
    ["when witching hour released"] = "october2025",
    ["when witching hour trait released"] = "october2025",
    ["when yin yang mutation released"] = "september2025",
    ["when yin yang released"] = "september2025",
    ["when yinyang mutation released"] = "september2025",
    ["when yinyang released"] = "september2025",
    ["when zombie trait released"] = "june2025",
    ["where can you get draculino"] = "caveisland",
    ["where can you obtain draculino"] = "caveisland",
    ["where do you get draculino"] = "caveisland",
    ["where go"] = "gym",
    ["where i go"] = "gym",
    ["where is draculino from"] = "caveisland",
    ["where is draculino obtained from"] = "caveisland",
    ["where live"] = "usa",
    ["which 3 brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which 3 brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which brainrot got deleted"] = "tungtungtungsahur",
    ["which brainrot got remove"] = "tungtungtungsahur",
    ["which brainrot got removed"] = "tungtungtungsahur",
    ["which brainrot got reworked"] = "sammynispyderini",
    ["which brainrot was added in todays admin abuse"] = "lupaandlipa",
    ["which brainrot was added in todays update"] = "hydraserpent",
    ["which brainrot was added last saturday"] = "orchidox",
    ["which brainrot was added last week"] = "orchidox",
    ["which brainrot was added today"] = "hydraserpent",
    ["which brainrot was deleted"] = "tungtungtungsahur",
    ["which brainrot was released last saturday"] = "orchidox",
    ["which brainrot was released last week"] = "orchidox",
    ["which brainrot was removed"] = "tungtungtungsahur",
    ["which brainrot was reworked"] = "sammynispyderini",
    ["which brainrots got deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got remove"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got removed"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots got reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which brainrots were deleted"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots were removed"] = "tungtungtungsahurcrocidilopenisini",
    ["which brainrots were reworked"] = "sammynispyderiniunclitosamitogattatinonyanino",
    ["which egg can you get dragon cannelloni from"] = "dragonegg",
    ["which egg can you obtain dragon cannelloni from"] = "dragonegg",
    ["which egg is dragon cannelloni from"] = "dragonegg",
    ["which island is draculino from"] = "caveisland",
    ["which mutation looks best on meowl"] = "cyber",
    ["which mutation looks the best on meowl"] = "cyber",
    ["which snake brainrot is in the game"] = "hydraserpent",
    ["which snake brainrot was added"] = "hydraserpent",
    ["which snake brainrot was added in todays update"] = "hydraserpent",
    ["which snake brainrot was added today"] = "hydraserpent",
    ["white"] = "white",
    ["who do i hate"] = "secretlokii",
    ["who do i hate most"] = "secretlokii",
    ["who do i hate the most"] = "secretlokii",
    ["who does sammy hate"] = "secretlokii",
    ["who does sammy hate most"] = "secretlokii",
    ["who does sammy hate the most"] = "secretlokii",
    ["who hate"] = "secretlokii",
    ["who hate most"] = "secretlokii",
    ["who hates"] = "secretlokii",
    ["who hates most"] = "secretlokii",
    ["who host admin abuse"] = "jandel",
    ["who hosted admin abuse"] = "jandel",
    ["who is a competitive player at valorant"] = "sammy",
    ["who is a competitive valorant player"] = "sammy",
    ["who is better than loki"] = "jandel",
    ["who is better than lokii"] = "jandel",
    ["who is better than luckymatg"] = "jandel",
    ["who is better than secretloki"] = "jandel",
    ["who is better than secretlokii"] = "jandel",
    ["who is competitive player at valorant"] = "sammy",
    ["who is my friend that is a youtuber that has food in his name"] = "steak",
    ["who is my friend that is a youtuber that has food in name"] = "steak",
    ["who is my friend that is a youtuber with food"] = "steak",
    ["who is my friend that is a youtuber with food in his name"] = "steak",
    ["who is my friend that is a youtuber with food in name"] = "steak",
    ["who is my friend youtuber that has food in his name"] = "steak",
    ["who is my friend youtuber with food in his name"] = "steak",
    ["who is my least favorite person"] = "secretlokii",
    ["who is my least favourite person"] = "secretlokii",
    ["who is my youtuber friend that has food in his name"] = "steak",
    ["who is my youtuber friend that has food in name"] = "steak",
    ["who is my youtuber friend with food"] = "steak",
    ["who is my youtuber friend with food in his name"] = "steak",
    ["who is my youtuber friend with food in name"] = "steak",
    ["who is sammy least favorite person"] = "secretlokii",
    ["who is sammy least favourite person"] = "secretlokii",
    ["who is sammys least favorite person"] = "secretlokii",
    ["who is sammys least favourite person"] = "secretlokii",
    ["who is the person better than loki"] = "jandel",
    ["who is the person better than lokii"] = "jandel",
    ["who is the person better than luckymatg"] = "jandel",
    ["who is the person better than secretloki"] = "jandel",
    ["who is the person better than secretlokii"] = "jandel",
    ["who is the person worse than jandel"] = "secretlokii",
    ["who is the person worser than jandel"] = "secretlokii",
    ["who is the worst person"] = "secretlokii",
    ["who is the youtuber friend with food in his name"] = "steak",
    ["who is the youtuber that has food in his name"] = "steak",
    ["who is the youtuber with food in his name"] = "steak",
    ["who is worse than jandel"] = "secretlokii",
    ["who is worser than jandel"] = "secretlokii",
    ["who is worst person"] = "secretlokii",
    ["who plays competitive valorant"] = "sammy",
    ["who plays valorant competitively"] = "sammy",
    ["winterhour"] = "winterhour",
    ["witch"] = "witchfuse",
    ["witch date"] = "october2025",
    ["witch day"] = "11",
    ["witch fuse"] = "witchfuse",
    ["witch fuse date"] = "october2025",
    ["witch fuse day"] = "11",
    ["witch fuse machine"] = "witchfuse",
    ["witch fuse machine date"] = "october2025",
    ["witch fuse machine day"] = "11",
    ["witch fuse machine month"] = "october",
    ["witch fuse machine release"] = "october2025",
    ["witch fuse machine release date"] = "october2025",
    ["witch fuse machine release day"] = "11",
    ["witch fuse machine release month"] = "october",
    ["witch fuse machine release year"] = "2025",
    ["witch fuse machine year"] = "2025",
    ["witch fuse month"] = "october",
    ["witch fuse release"] = "october2025",
    ["witch fuse release date"] = "october2025",
    ["witch fuse release day"] = "11",
    ["witch fuse release month"] = "october",
    ["witch fuse release year"] = "2025",
    ["witch fuse year"] = "2025",
    ["witch machine"] = "witchfuse",
    ["witch machine date"] = "october2025",
    ["witch machine day"] = "11",
    ["witch machine month"] = "october",
    ["witch machine release"] = "october2025",
    ["witch machine release date"] = "october2025",
    ["witch machine release day"] = "11",
    ["witch machine release month"] = "october",
    ["witch machine release year"] = "2025",
    ["witch machine year"] = "2025",
    ["witch month"] = "october",
    ["witch release"] = "october2025",
    ["witch release date"] = "october2025",
    ["witch release day"] = "11",
    ["witch release month"] = "october",
    ["witch release year"] = "2025",
    ["witch year"] = "2025",
    ["witchfuse"] = "witchfuse",
    ["witching hour"] = "witchinghour",
    ["witching hour date"] = "october2025",
    ["witching hour month"] = "october",
    ["witching hour release"] = "october2025",
    ["witching hour release date"] = "october2025",
    ["witching hour release month"] = "october",
    ["witching hour release year"] = "2025",
    ["witching hour trait"] = "witchinghour",
    ["witching hour trait date"] = "october2025",
    ["witching hour trait month"] = "october",
    ["witching hour trait release"] = "october2025",
    ["witching hour trait release date"] = "october2025",
    ["witching hour trait release month"] = "october",
    ["witching hour trait release year"] = "2025",
    ["witching hour trait year"] = "2025",
    ["witching hour year"] = "2025",
    ["witchinghour"] = "witchinghour",
    ["worse garden"] = "1speedkeyboardescape",
    ["worse grow"] = "1speedkeyboardescape",
    ["worse jandel"] = "secretlokii",
    ["worse than grow a garden"] = "1speedkeyboardescape",
    ["worse than growagarden"] = "1speedkeyboardescape",
    ["worse than jandel"] = "secretlokii",
    ["worser garden"] = "1speedkeyboardescape",
    ["worser grow"] = "1speedkeyboardescape",
    ["worser jandel"] = "secretlokii",
    ["worser than grow a garden"] = "1speedkeyboardescape",
    ["worser than growagarden"] = "1speedkeyboardescape",
    ["worser than jandel"] = "secretlokii",
    ["worst"] = "banditoaxolito",
    ["worst brainrot"] = "banditoaxolito",
    ["worst enemy"] = "jandel",
    ["worst in game"] = "banditoaxolito",
    ["worst person"] = "secretlokii",
    ["worst person is secretlokii"] = "secretlokii",
    ["worst rng"] = "banditoaxolito",
    ["worst taco merchant"] = "burritobat",
    ["year began making games"] = "2013",
    ["year began making games release year"] = "2013",
    ["year began making games year"] = "2013",
    ["year born"] = "2002",
    ["year headless horseman"] = "2026",
    ["year i began making games"] = "2013",
    ["year i began making games in roblox"] = "2013",
    ["year i began making games in roblox release year"] = "2013",
    ["year i began making games in roblox year"] = "2013",
    ["year i began making games on roblox"] = "2013",
    ["year i began making games on roblox release year"] = "2013",
    ["year i began making games on roblox year"] = "2013",
    ["year i began making games release year"] = "2013",
    ["year i began making games year"] = "2013",
    ["year i started making games"] = "2013",
    ["year i started making games in roblox"] = "2013",
    ["year i started making games in roblox release year"] = "2013",
    ["year i started making games in roblox year"] = "2013",
    ["year i started making games on roblox"] = "2013",
    ["year i started making games on roblox release year"] = "2013",
    ["year i started making games on roblox year"] = "2013",
    ["year i started making games release year"] = "2013",
    ["year i started making games year"] = "2013",
    ["year john pork"] = "2026",
    ["year making games"] = "2013",
    ["year meowl"] = "2025",
    ["year sammy began making games"] = "2013",
    ["year sammy began making games on roblox"] = "2013",
    ["year sammy began making games on roblox release year"] = "2013",
    ["year sammy began making games on roblox year"] = "2013",
    ["year sammy began making games release year"] = "2013",
    ["year sammy began making games year"] = "2013",
    ["year sammy started making games"] = "2013",
    ["year sammy started making games on roblox"] = "2013",
    ["year sammy started making games on roblox release year"] = "2013",
    ["year sammy started making games on roblox year"] = "2013",
    ["year sammy started making games release year"] = "2013",
    ["year sammy started making games year"] = "2013",
    ["year skibidi toilet"] = "2025",
    ["year spyder elephant"] = "2026",
    ["year started making games"] = "2013",
    ["year started making games release year"] = "2013",
    ["year started making games year"] = "2013",
    ["year strawberry elephant"] = "2025",
    ["year when headless horseman released"] = "2026",
    ["year when john pork released"] = "2026",
    ["year when meowl released"] = "2025",
    ["year when skibidi toilet released"] = "2025",
    ["year when spyder elephant released"] = "2026",
    ["year when strawberry elephant released"] = "2025",
    ["yellow"] = "yellow",
    ["yin yang"] = "yinyang",
    ["yin yang date"] = "september2025",
    ["yin yang day"] = "27",
    ["yin yang month"] = "september",
    ["yin yang mutation"] = "yinyang",
    ["yin yang mutation date"] = "september2025",
    ["yin yang mutation day"] = "27",
    ["yin yang mutation month"] = "september",
    ["yin yang mutation release"] = "september2025",
    ["yin yang mutation release date"] = "september2025",
    ["yin yang mutation release day"] = "27",
    ["yin yang mutation release month"] = "september",
    ["yin yang mutation release year"] = "2025",
    ["yin yang mutation year"] = "2025",
    ["yin yang release"] = "september2025",
    ["yin yang release date"] = "september2025",
    ["yin yang release day"] = "27",
    ["yin yang release month"] = "september",
    ["yin yang release year"] = "2025",
    ["yin yang year"] = "2025",
    ["yinyang"] = "yinyang",
    ["yinyang date"] = "september2025",
    ["yinyang day"] = "27",
    ["yinyang month"] = "september",
    ["yinyang mutation"] = "yinyang",
    ["yinyang mutation date"] = "september2025",
    ["yinyang mutation day"] = "27",
    ["yinyang mutation month"] = "september",
    ["yinyang mutation release"] = "september2025",
    ["yinyang mutation release date"] = "september2025",
    ["yinyang mutation release day"] = "27",
    ["yinyang mutation release month"] = "september",
    ["yinyang mutation release year"] = "2025",
    ["yinyang mutation year"] = "2025",
    ["yinyang release"] = "september2025",
    ["yinyang release date"] = "september2025",
    ["yinyang release day"] = "27",
    ["yinyang release month"] = "september",
    ["yinyang release year"] = "2025",
    ["yinyang year"] = "2025",
    ["youtuber food"] = "steak",
    ["youtuber food in name"] = "steak",
    ["youtuber food name"] = "steak",
    ["youtuber friend food"] = "steak",
    ["youtuber friend that has food in his name"] = "steak",
    ["youtuber friend that has food in name"] = "steak",
    ["youtuber friend with food"] = "steak",
    ["youtuber friend with food in his name"] = "steak",
    ["youtuber friend with food in name"] = "steak",
    ["youtuber that has food in his name"] = "steak",
    ["youtuber with food"] = "steak",
    ["youtuber with food in his name"] = "steak",
    ["youtuber with food in name"] = "steak",
    ["zombie"] = "zombie",
    ["zombie trait"] = "tungtung",
    ["zombie trait date"] = "june2025",
    ["zombie trait month"] = "june",
    ["zombie trait release"] = "june2025",
    ["zombie trait release date"] = "june2025",
    ["zombie trait release month"] = "june",
    ["zombie trait release year"] = "2025",
    ["zombie trait year"] = "2025"
}

-- =====================================================================
-- SAB_DB v2 (autoritativ): ueberschreibt die alte Tabelle oben Schluessel fuer Schluessel.
-- Tabelle unveraendert aus SAB_DB_Updated_v2.lua; darunter nur gezielte Korrekturen.
-- =====================================================================
do
    local SAB_DB_V2 = {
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
    for key, value in pairs(SAB_DB_V2) do SAB_DB[key] = value end

    -- Korrekturen (a): alte Schluessel mit veralteten/widerspruechlichen Werten
    local FIX = {
        ["1st brainrot that got removed"] = "TUNGTUNGTUNGSAHUR",
        ["1st removed brainrot"] = "TUNGTUNGTUNGSAHUR",
        ["2 brainrots removed"] = "TUNGTUNGTUNGSAHURCROCIDILOPENISINI",
        ["3rd fuse"] = "SANTASFUSE",
        ["3rd fuse machine"] = "SANTASFUSE",
        ["all removed brainrots"] = "TUNGTUNGTUNGSAHURCROCIDILOPENISINI",
        ["best brainrot in"] = "SPYDERELEPHANT",
        ["best brainrot in the"] = "SPYDERELEPHANT",
        ["best brainrot that was added in today update"] = "BIRDBROS",
        ["best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["best brainrot that was added in todays update"] = "BIRDBROS",
        ["best brainrot that we added today"] = "BIRDBROS",
        ["brainrot deleted"] = "TUNGTUNGTUNGSAHUR",
        ["brainrot from new ritual"] = "LOSKEYMEN",
        ["brainrot from the new ritual"] = "LOSKEYMEN",
        ["brainrot removed"] = "TUNGTUNGTUNGSAHUR",
        ["brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["brainrot that was added in todays update"] = "BIRDBROS",
        ["brainrot that you get from new ritual"] = "LOSKEYMEN",
        ["brainrot today admin abuse"] = "BIRDBROS",
        ["brainrot today update"] = "BIRDBROS",
        ["brainrot todays admin abuse"] = "BIRDBROS",
        ["brainrot todays update"] = "BIRDBROS",
        ["brainrot you get from new ritual"] = "LOSKEYMEN",
        ["current ritual"] = "KEYMANRITUAL",
        ["fav food"] = "PIZZA",
        ["fav game"] = "ROBLOX",
        ["fav number"] = "SEVEN",
        ["fav number of sammy"] = "SEVEN",
        ["favorite number of sammy"] = "SEVEN",
        ["favourite food"] = "PIZZA",
        ["favourite game"] = "ROBLOX",
        ["favourite number"] = "SEVEN",
        ["favourite number of sammy"] = "SEVEN",
        ["game created"] = "MAY162025",
        ["game created date"] = "MAY162025",
        ["game created day"] = "FRIDAY",
        ["game created release"] = "MAY162025",
        ["game created release date"] = "MAY162025",
        ["game created release day"] = "FRIDAY",
        ["game enjoy"] = "ROBLOX",
        ["game favorite"] = "ROBLOX",
        ["game favourite"] = "ROBLOX",
        ["game i enjoy playing"] = "ROBLOX",
        ["game i like the most"] = "ROBLOX",
        ["game i like to play"] = "ROBLOX",
        ["game i love"] = "ROBLOX",
        ["game i love the most"] = "ROBLOX",
        ["game i love to play"] = "ROBLOX",
        ["game launched"] = "MAY162025",
        ["game launched date"] = "MAY162025",
        ["game launched day"] = "FRIDAY",
        ["game launched release"] = "MAY162025",
        ["game launched release date"] = "MAY162025",
        ["game launched release day"] = "FRIDAY",
        ["game like play"] = "ROBLOX",
        ["game likes play"] = "ROBLOX",
        ["game love"] = "ROBLOX",
        ["game love play"] = "ROBLOX",
        ["game loves"] = "ROBLOX",
        ["game loves play"] = "ROBLOX",
        ["game made"] = "MAY162025",
        ["game made date"] = "MAY162025",
        ["game made day"] = "FRIDAY",
        ["game made release"] = "MAY162025",
        ["game made release date"] = "MAY162025",
        ["game made release day"] = "FRIDAY",
        ["game release day"] = "FRIDAY",
        ["game release release"] = "MAY162025",
        ["game release release date"] = "MAY162025",
        ["game release release day"] = "FRIDAY",
        ["game released date"] = "MAY162025",
        ["game released day"] = "FRIDAY",
        ["game released release"] = "MAY162025",
        ["game released release date"] = "MAY162025",
        ["game released release day"] = "FRIDAY",
        ["game sammy likes the most"] = "ROBLOX",
        ["game sammy likes to play"] = "ROBLOX",
        ["game sammy loves"] = "ROBLOX",
        ["game sammy loves the most"] = "ROBLOX",
        ["game sammy loves to play"] = "ROBLOX",
        ["highest mutation"] = "HACKER",
        ["his favorite game is fortnite"] = "ROBLOX",
        ["his favourite game is fortnite"] = "ROBLOX",
        ["i love to play"] = "ROBLOX",
        ["last ritual"] = "KEYMANRITUAL",
        ["live"] = "BRAZIL",
        ["love play"] = "ROBLOX",
        ["loves play"] = "ROBLOX",
        ["most best brainrot added today"] = "BIRDBROS",
        ["most best brainrot in todays admin abuse"] = "BIRDBROS",
        ["most best brainrot in todays update"] = "BIRDBROS",
        ["most best brainrot that was added today"] = "BIRDBROS",
        ["most op admin abuse brainrot"] = "BIRDBROS",
        ["most op brainrot added in today update"] = "BIRDBROS",
        ["most op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot added in todays update"] = "BIRDBROS",
        ["most op brainrot added today"] = "BIRDBROS",
        ["most op brainrot in admin abuse"] = "BIRDBROS",
        ["most op brainrot in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot in todays update"] = "BIRDBROS",
        ["most op brainrot recently"] = "BIRDBROS",
        ["most op brainrot that was added in today update"] = "BIRDBROS",
        ["most op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["most op brainrot that was added in todays update"] = "BIRDBROS",
        ["most op brainrot that was added today"] = "BIRDBROS",
        ["most op brainrot today"] = "BIRDBROS",
        ["most popular brainrot"] = "DRAGONCANNELLONI",
        ["my fav number"] = "SEVEN",
        ["my favorite game"] = "ROBLOX",
        ["my favorite game is fortnite"] = "ROBLOX",
        ["my favorite number"] = "SEVEN",
        ["my favourite game"] = "ROBLOX",
        ["my favourite game is fortnite"] = "ROBLOX",
        ["my favourite number"] = "SEVEN",
        ["my pet name"] = "SPIDER",
        ["my pets name"] = "SPIDER",
        ["mythical creature brainrot added in todays update"] = "BIRDBROS",
        ["mythical creature brainrot added today"] = "BIRDBROS",
        ["new best brainrot"] = "BIRDBROS",
        ["new brainrot"] = "BIRDBROS",
        ["new op brainrot"] = "BIRDBROS",
        ["new op brainrot added today"] = "BIRDBROS",
        ["new op brainrot that was added today"] = "BIRDBROS",
        ["new op brainrot that we added today"] = "BIRDBROS",
        ["new ritual added in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual added in today update"] = "KEYMANRITUAL",
        ["new ritual added in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual added in todays update"] = "KEYMANRITUAL",
        ["new ritual added today"] = "KEYMANRITUAL",
        ["new ritual added today in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual added today in today update"] = "KEYMANRITUAL",
        ["new ritual added today in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual added today in todays update"] = "KEYMANRITUAL",
        ["new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["new ritual in today update"] = "KEYMANRITUAL",
        ["new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["new ritual in todays update"] = "KEYMANRITUAL",
        ["new ritual today"] = "KEYMANRITUAL",
        ["newest ritual"] = "KEYMANRITUAL",
        ["newest ritual added today"] = "KEYMANRITUAL",
        ["newest ritual in today admin abuse"] = "KEYMANRITUAL",
        ["newest ritual in today update"] = "KEYMANRITUAL",
        ["newest ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["newest ritual in todays update"] = "KEYMANRITUAL",
        ["op brainrot added"] = "BIRDBROS",
        ["op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["op brainrot added in todays update"] = "BIRDBROS",
        ["op brainrot added recently"] = "BIRDBROS",
        ["op brainrot added today"] = "BIRDBROS",
        ["op brainrot in todays admin abuse"] = "BIRDBROS",
        ["op brainrot in todays update"] = "BIRDBROS",
        ["op brainrot recently"] = "BIRDBROS",
        ["op brainrot recently added"] = "BIRDBROS",
        ["op brainrot recently released"] = "BIRDBROS",
        ["op brainrot released recently"] = "BIRDBROS",
        ["op brainrot that was added"] = "BIRDBROS",
        ["op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["op brainrot that was added in todays update"] = "BIRDBROS",
        ["op brainrot that was added recently"] = "BIRDBROS",
        ["op brainrot that was added today"] = "BIRDBROS",
        ["op brainrot that was recently added"] = "BIRDBROS",
        ["op brainrot that was recently released"] = "BIRDBROS",
        ["op brainrot that was released recently"] = "BIRDBROS",
        ["op brainrot that we added today"] = "BIRDBROS",
        ["op brainrot today"] = "BIRDBROS",
        ["op brainrot we added today"] = "BIRDBROS",
        ["pets name"] = "SPIDER",
        ["recent ritual"] = "KEYMANRITUAL",
        ["reward from new ritual"] = "LOSKEYMEN",
        ["reward of new ritual"] = "LOSKEYMEN",
        ["ritual added today"] = "KEYMANRITUAL",
        ["ritual today"] = "KEYMANRITUAL",
        ["sab created"] = "MAY162025",
        ["sab created date"] = "MAY162025",
        ["sab created day"] = "FRIDAY",
        ["sab created release"] = "MAY162025",
        ["sab created release date"] = "MAY162025",
        ["sab created release day"] = "FRIDAY",
        ["sab game release"] = "MAY162025",
        ["sab game release date"] = "MAY162025",
        ["sab game release day"] = "FRIDAY",
        ["sab game release release"] = "MAY162025",
        ["sab game release release date"] = "MAY162025",
        ["sab game release release day"] = "FRIDAY",
        ["sab launched"] = "MAY162025",
        ["sab launched date"] = "MAY162025",
        ["sab launched day"] = "FRIDAY",
        ["sab launched release"] = "MAY162025",
        ["sab launched release date"] = "MAY162025",
        ["sab launched release day"] = "FRIDAY",
        ["sab made"] = "MAY162025",
        ["sab made date"] = "MAY162025",
        ["sab made day"] = "FRIDAY",
        ["sab made release"] = "MAY162025",
        ["sab made release date"] = "MAY162025",
        ["sab made release day"] = "FRIDAY",
        ["sab release date"] = "MAY162025",
        ["sab release release"] = "MAY162025",
        ["sab release release date"] = "MAY162025",
        ["sab release release day"] = "FRIDAY",
        ["sab released date"] = "MAY162025",
        ["sab released day"] = "FRIDAY",
        ["sab released release"] = "MAY162025",
        ["sab released release date"] = "MAY162025",
        ["sab released release day"] = "FRIDAY",
        ["sammy fav number"] = "SEVEN",
        ["sammy favorite game"] = "ROBLOX",
        ["sammy favorite game is fortnite"] = "ROBLOX",
        ["sammy favorite number"] = "SEVEN",
        ["sammy favourite game"] = "ROBLOX",
        ["sammy favourite game is fortnite"] = "ROBLOX",
        ["sammy favourite number"] = "SEVEN",
        ["sammy loves to play"] = "ROBLOX",
        ["sammy number"] = "SEVEN",
        ["sammy pet"] = "SPIDER",
        ["sammys fav number"] = "SEVEN",
        ["sammys favorite game"] = "ROBLOX",
        ["sammys favorite number"] = "SEVEN",
        ["sammys favourite game"] = "ROBLOX",
        ["sammys favourite number"] = "SEVEN",
        ["sammys pet"] = "SPIDER",
        ["sammys pet name"] = "SPIDER",
        ["steal a brainrot created"] = "MAY162025",
        ["steal a brainrot created date"] = "MAY162025",
        ["steal a brainrot created day"] = "FRIDAY",
        ["steal a brainrot created release"] = "MAY162025",
        ["steal a brainrot created release date"] = "MAY162025",
        ["steal a brainrot created release day"] = "FRIDAY",
        ["steal a brainrot game release"] = "MAY162025",
        ["steal a brainrot game release date"] = "MAY162025",
        ["steal a brainrot game release day"] = "FRIDAY",
        ["steal a brainrot launched"] = "MAY162025",
        ["steal a brainrot launched date"] = "MAY162025",
        ["steal a brainrot launched day"] = "FRIDAY",
        ["steal a brainrot launched release"] = "MAY162025",
        ["steal a brainrot launched release date"] = "MAY162025",
        ["steal a brainrot launched release day"] = "FRIDAY",
        ["steal a brainrot made"] = "MAY162025",
        ["steal a brainrot made date"] = "MAY162025",
        ["steal a brainrot made day"] = "FRIDAY",
        ["steal a brainrot made release"] = "MAY162025",
        ["steal a brainrot made release date"] = "MAY162025",
        ["steal a brainrot made release day"] = "FRIDAY",
        ["steal a brainrot release"] = "MAY162025",
        ["steal a brainrot release date"] = "MAY162025",
        ["steal a brainrot release day"] = "FRIDAY",
        ["steal a brainrot release release"] = "MAY162025",
        ["steal a brainrot release release date"] = "MAY162025",
        ["steal a brainrot release release day"] = "FRIDAY",
        ["steal a brainrot released"] = "MAY162025",
        ["steal a brainrot released date"] = "MAY162025",
        ["steal a brainrot released day"] = "FRIDAY",
        ["steal a brainrot released release"] = "MAY162025",
        ["steal a brainrot released release date"] = "MAY162025",
        ["steal a brainrot released release day"] = "FRIDAY",
        ["strongest brainrot added"] = "BIRDBROS",
        ["strongest brainrot added recently"] = "BIRDBROS",
        ["strongest brainrot recently"] = "BIRDBROS",
        ["strongest brainrot released recently"] = "BIRDBROS",
        ["strongest brainrot that was added"] = "BIRDBROS",
        ["strongest brainrot that was added recently"] = "BIRDBROS",
        ["strongest brainrot that was released recently"] = "BIRDBROS",
        ["strongest mutation"] = "HACKER",
        ["the best admin abuse brainrot"] = "BIRDBROS",
        ["the best brainrot"] = "SPYDERELEPHANT",
        ["the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot added in todays update"] = "BIRDBROS",
        ["the best brainrot added today"] = "BIRDBROS",
        ["the best brainrot in"] = "SPYDERELEPHANT",
        ["the best brainrot in game"] = "SPYDERELEPHANT",
        ["the best brainrot in the"] = "SPYDERELEPHANT",
        ["the best brainrot in the game"] = "SPYDERELEPHANT",
        ["the best brainrot in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot in todays update"] = "BIRDBROS",
        ["the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["the best brainrot that was added in todays update"] = "BIRDBROS",
        ["the best brainrot that was added today"] = "BIRDBROS",
        ["the best brainrot today"] = "BIRDBROS",
        ["the best mutation"] = "HACKER",
        ["the best mutation currently"] = "HACKER",
        ["the best mutation right now"] = "HACKER",
        ["the brainrot that you get from new ritual"] = "LOSKEYMEN",
        ["the brainrot you get from new ritual"] = "LOSKEYMEN",
        ["the most best brainrot added today"] = "BIRDBROS",
        ["the most best brainrot that was added today"] = "BIRDBROS",
        ["the most op brainrot added in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot added in todays update"] = "BIRDBROS",
        ["the most op brainrot added today"] = "BIRDBROS",
        ["the most op brainrot in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot in todays update"] = "BIRDBROS",
        ["the most op brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["the most op brainrot that was added in todays update"] = "BIRDBROS",
        ["the most op brainrot that was added today"] = "BIRDBROS",
        ["the new ritual added today"] = "KEYMANRITUAL",
        ["the new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["the new ritual in today update"] = "KEYMANRITUAL",
        ["the new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["the new ritual in todays update"] = "KEYMANRITUAL",
        ["the op brainrot added"] = "BIRDBROS",
        ["the op brainrot added recently"] = "BIRDBROS",
        ["the op brainrot added today"] = "BIRDBROS",
        ["the op brainrot recently"] = "BIRDBROS",
        ["the op brainrot recently added"] = "BIRDBROS",
        ["the op brainrot recently released"] = "BIRDBROS",
        ["the op brainrot released recently"] = "BIRDBROS",
        ["the op brainrot that was added"] = "BIRDBROS",
        ["the op brainrot that was added recently"] = "BIRDBROS",
        ["the op brainrot that was added today"] = "BIRDBROS",
        ["the op brainrot that was recently added"] = "BIRDBROS",
        ["the op brainrot that was recently released"] = "BIRDBROS",
        ["the op brainrot that was released recently"] = "BIRDBROS",
        ["today admin abuse brainrot"] = "BIRDBROS",
        ["today brainrot"] = "BIRDBROS",
        ["today ritual"] = "KEYMANRITUAL",
        ["today update brainrot"] = "BIRDBROS",
        ["todays admin abuse brainrot"] = "BIRDBROS",
        ["todays brainrot"] = "BIRDBROS",
        ["todays ritual"] = "KEYMANRITUAL",
        ["todays update brainrot"] = "BIRDBROS",
        ["what brainrot do you get from new ritual"] = "LOSKEYMEN",
        ["what brainrot do you get from the new ritual"] = "LOSKEYMEN",
        ["what brainrot does new ritual give"] = "LOSKEYMEN",
        ["what brainrot does the new ritual give"] = "LOSKEYMEN",
        ["what brainrot got added today"] = "BIRDBROS",
        ["what brainrot was added in todays admin abuse"] = "BIRDBROS",
        ["what brainrot was added in todays update"] = "BIRDBROS",
        ["what brainrot was added today"] = "BIRDBROS",
        ["what brainrot you get from new ritual"] = "LOSKEYMEN",
        ["what game do i enjoy playing"] = "ROBLOX",
        ["what game do i like to play"] = "ROBLOX",
        ["what game do i love"] = "ROBLOX",
        ["what game do i love to play"] = "ROBLOX",
        ["what game does sammy enjoy playing"] = "ROBLOX",
        ["what game does sammy like to play"] = "ROBLOX",
        ["what game does sammy love"] = "ROBLOX",
        ["what game does sammy love to play"] = "ROBLOX",
        ["what game i enjoy playing"] = "ROBLOX",
        ["what game i like to play"] = "ROBLOX",
        ["what game i love"] = "ROBLOX",
        ["what game i love to play"] = "ROBLOX",
        ["what game sammy likes to play"] = "ROBLOX",
        ["what game sammy loves"] = "ROBLOX",
        ["what game sammy loves to play"] = "ROBLOX",
        ["what is my favorite game"] = "ROBLOX",
        ["what is my favorite number"] = "SEVEN",
        ["what is my favourite game"] = "ROBLOX",
        ["what is my favourite number"] = "SEVEN",
        ["what is my pet name"] = "SPIDER",
        ["what is sammy favorite game"] = "ROBLOX",
        ["what is sammy favorite number"] = "SEVEN",
        ["what is sammy favourite game"] = "ROBLOX",
        ["what is sammy favourite number"] = "SEVEN",
        ["what is sammy pet name"] = "SPIDER",
        ["what is sammys favorite game"] = "ROBLOX",
        ["what is sammys favorite number"] = "SEVEN",
        ["what is sammys favourite game"] = "ROBLOX",
        ["what is sammys favourite number"] = "SEVEN",
        ["what is sammys pet name"] = "SPIDER",
        ["what is the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["what is the best brainrot added in todays update"] = "BIRDBROS",
        ["what is the best brainrot added today"] = "BIRDBROS",
        ["what is the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["what is the best brainrot that was added in todays update"] = "BIRDBROS",
        ["what is the best brainrot that was added today"] = "BIRDBROS",
        ["what is the best mutation"] = "HACKER",
        ["what is the best mutation currently"] = "HACKER",
        ["what is the best mutation right now"] = "HACKER",
        ["what is the best mutation rn"] = "HACKER",
        ["what is the most op brainrot added today"] = "BIRDBROS",
        ["what is the most op brainrot that was added today"] = "BIRDBROS",
        ["what is the new ritual added today"] = "KEYMANRITUAL",
        ["what is the new ritual in today admin abuse"] = "KEYMANRITUAL",
        ["what is the new ritual in today update"] = "KEYMANRITUAL",
        ["what is the new ritual in todays admin abuse"] = "KEYMANRITUAL",
        ["what is the new ritual in todays update"] = "KEYMANRITUAL",
        ["what is the op brainrot that was added recently"] = "BIRDBROS",
        ["what is the op brainrot that was recently added"] = "BIRDBROS",
        ["what is the op brainrot that was recently released"] = "BIRDBROS",
        ["what is the op brainrot that was released recently"] = "BIRDBROS",
        ["whats my favorite game"] = "ROBLOX",
        ["whats my favorite number"] = "SEVEN",
        ["whats my favourite game"] = "ROBLOX",
        ["whats my favourite number"] = "SEVEN",
        ["whats my pet name"] = "SPIDER",
        ["whats sammy favorite game"] = "ROBLOX",
        ["whats sammy favourite game"] = "ROBLOX",
        ["whats sammy pet name"] = "SPIDER",
        ["whats sammys favorite game"] = "ROBLOX",
        ["whats sammys favorite number"] = "SEVEN",
        ["whats sammys favourite game"] = "ROBLOX",
        ["whats sammys favourite number"] = "SEVEN",
        ["whats sammys pet name"] = "SPIDER",
        ["whats the best brainrot added in todays admin abuse"] = "BIRDBROS",
        ["whats the best brainrot added in todays update"] = "BIRDBROS",
        ["whats the best brainrot added today"] = "BIRDBROS",
        ["whats the best brainrot that was added in todays admin abuse"] = "BIRDBROS",
        ["whats the best brainrot that was added in todays update"] = "BIRDBROS",
        ["whats the best brainrot that was added today"] = "BIRDBROS",
        ["whats the best mutation"] = "HACKER",
        ["whats the best mutation currently"] = "HACKER",
        ["whats the best mutation right now"] = "HACKER",
        ["whats the best mutation rn"] = "HACKER",
        ["whats the most op brainrot added today"] = "BIRDBROS",
        ["whats the most op brainrot that was added today"] = "BIRDBROS",
        ["whats the op brainrot that was added recently"] = "BIRDBROS",
        ["whats the op brainrot that was recently added"] = "BIRDBROS",
        ["whats the op brainrot that was recently released"] = "BIRDBROS",
        ["whats the op brainrot that was released recently"] = "BIRDBROS",
        ["when game created released"] = "MAY162025",
        ["when game launched released"] = "MAY162025",
        ["when game made released"] = "MAY162025",
        ["when game release released"] = "MAY162025",
        ["when game released released"] = "MAY162025",
        ["when sab created released"] = "MAY162025",
        ["when sab game release released"] = "MAY162025",
        ["when sab launched released"] = "MAY162025",
        ["when sab made"] = "MAY162025",
        ["when sab made released"] = "MAY162025",
        ["when sab release released"] = "MAY162025",
        ["when sab released"] = "MAY162025",
        ["when sab released released"] = "MAY162025",
        ["when steal a brainrot created released"] = "MAY162025",
        ["when steal a brainrot game released"] = "MAY162025",
        ["when steal a brainrot launched released"] = "MAY162025",
        ["when steal a brainrot made released"] = "MAY162025",
        ["when steal a brainrot release released"] = "MAY162025",
        ["when steal a brainrot released released"] = "MAY162025",
        ["when was game created released"] = "MAY162025",
        ["when was game launched released"] = "MAY162025",
        ["when was game made released"] = "MAY162025",
        ["when was game release released"] = "MAY162025",
        ["when was game released released"] = "MAY162025",
        ["when was sab created released"] = "MAY162025",
        ["when was sab game release released"] = "MAY162025",
        ["when was sab launched released"] = "MAY162025",
        ["when was sab made released"] = "MAY162025",
        ["when was sab release released"] = "MAY162025",
        ["when was sab released released"] = "MAY162025",
        ["when was steal a brainrot created released"] = "MAY162025",
        ["when was steal a brainrot game released"] = "MAY162025",
        ["when was steal a brainrot launched released"] = "MAY162025",
        ["when was steal a brainrot made released"] = "MAY162025",
        ["when was steal a brainrot release released"] = "MAY162025",
        ["when was steal a brainrot released released"] = "MAY162025",
        ["where live"] = "BRAZIL",
        ["which brainrot was added in todays admin abuse"] = "BIRDBROS",
        ["which brainrot was added in todays update"] = "BIRDBROS",
        ["which brainrot was added today"] = "BIRDBROS",
    }
    for key, value in pairs(FIX) do SAB_DB[key] = value end

    -- (b) alte Schluessel, deren Antwort nach dem Update nicht mehr stimmt und fuer die es
    --     keinen belegten neuen Wert gibt -> entfernt, damit nichts Falsches als sicher gilt
    local DROP = {
        "3 headed brainrot added in todays update",
        "3 headed brainrot added today",
        "brainrot for new ritual",
        "brainrot from ritual",
        "brainrot get ritual",
        "brainrot give ritual",
        "brainrot make ritual",
        "brainrot need ritual",
        "brainrot needed for new ritual",
        "brainrot to make new ritual",
        "brainrot to use for new ritual",
        "brainrot use ritual",
        "brainrot you need to use for new ritual",
        "dog",
        "dog name",
        "dogs name",
        "event from new ritual",
        "most op brainrot",
        "my dog",
        "my dog name",
        "my dogs name",
        "name of my dog",
        "name of sammy dog",
        "name of sammys dog",
        "op brainrot",
        "sammy dog",
        "sammy dog name",
        "sammys dog",
        "sammys dog name",
        "sammys dogs name",
        "the most op brainrot",
        "the op brainrot",
        "three headed brainrot added in todays update",
        "three headed brainrot added today",
        "what brainrot do you need for new ritual",
        "what brainrot do you need for the new ritual",
        "what brainrot do you need to use for new ritual",
        "what brainrot do you need to use for new ritual in today admin abuse",
        "what brainrot do you need to use for new ritual in today update",
        "what brainrot do you need to use for new ritual in todays admin abuse",
        "what brainrot do you need to use for new ritual in todays update",
        "what brainrot do you need to use for new ritual that was added today",
        "what brainrot do you need to use for the new ritual",
        "what brainrot makes new ritual",
        "what brainrot to use for new ritual",
        "what brainrot to use for the new ritual",
        "what brainrot you need for new ritual",
        "what brainrot you need to use for new ritual",
        "what brainrot you need to use for new ritual in today admin abuse",
        "what brainrot you need to use for new ritual in today update",
        "what brainrot you need to use for new ritual in todays admin abuse",
        "what brainrot you need to use for new ritual in todays update",
        "what brainrot you need to use for new ritual that was added in today update",
        "what brainrot you need to use for new ritual that was added in todays update",
        "what brainrot you need to use for new ritual that was added today",
        "what event does new ritual give",
        "what event does the new ritual give",
        "what is my dog called",
        "what is my dog name",
        "what is my dogs name",
        "what is sammy dog name",
        "what is sammys dog called",
        "what is sammys dog name",
        "what is sammys dogs name",
        "what is the dog name",
        "what is the name of my dog",
        "what is the name of sammy dog",
        "what is the name of sammys dog",
        "whats my dog name",
        "whats my dogs name",
        "whats sammy dog name",
        "whats sammys dog name",
        "whats sammys dogs name",
        "which snake brainrot was added in todays update",
        "which snake brainrot was added today",
    }
    for _, key in ipairs(DROP) do SAB_DB[key] = nil end
end


-- =====================================================================
-- SAB_DB v4 (authoritative update overlay)
-- Existing 0.4.2 solver/UI/Listener/Sniper/Cloudflare code is preserved.
-- =====================================================================
do
    local SAB_DB_V4 = {
        -- Current Christmas update: NEW_BEST_TODAY = XMASMOBY
        ["best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["latest brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["today brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["latest brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot from todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["christmas update"] = "CHRISTMAS",
        ["current event"] = "CHRISTMAS",
        ["current update"] = "CHRISTMAS",
        ["latest update"] = "CHRISTMAS",
        ["latest event"] = "CHRISTMAS",
        ["previous update brainrot"] = "BIRDBROS",
        ["brainrot from previous update"] = "BIRDBROS",
        ["best brainrot from previous update"] = "BIRDBROS",
        ["best brainrot in game"] = "SPYDERELEPHANT",
        ["best brainrot in the game"] = "SPYDERELEPHANT",
        ["all time best brainrot"] = "SPYDERELEPHANT",
        ["strongest brainrot in game"] = "SPYDERELEPHANT",
        ["santa brainrot"] = "SANTASANTASANTA",
        ["santa santa santa"] = "SANTASANTASANTA",
        ["christmas santa brainrot"] = "SANTASANTASANTA",
        ["santa fuse"] = "SANTASFUSE",
        ["santas fuse"] = "SANTASFUSE",
        ["santa fuse machine"] = "SANTASFUSE",
        ["3rd fuse"] = "SANTASFUSE",
        ["3rd fuse machine"] = "SANTASFUSE",
        ["eighth fuse"] = "SANTASFUSE",
        ["8th fuse"] = "SANTASFUSE",
        ["eighth fuse machine"] = "SANTASFUSE",
        ["8th fuse machine"] = "SANTASFUSE",
        ["best brainrot that was added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["best brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot today admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot today update"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["brainrot todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in today update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["most op brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["mythical creature brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["mythical creature brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new best brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["new op brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot that we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["op brainrot we added today"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["strongest brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the best admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the best brainrot today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["today admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["today update brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["todays admin abuse brainrot"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot got added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what brainrot was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["what is the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the best brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the most op brainrot added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the most op brainrot that was added today"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was added recently"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was recently added"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was recently released"] = "XMASMOBY, SANTASANTASANTA",
        ["whats the op brainrot that was released recently"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added in todays admin abuse"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added in todays update"] = "XMASMOBY, SANTASANTASANTA",
        ["which brainrot was added today"] = "XMASMOBY, SANTASANTASANTA",

        -- Ritual facts: NEW_RITUAL / REWARD / INGREDIENT
        ["current ritual"] = "KEYMANRITUAL",
        ["latest ritual"] = "KEYMANRITUAL",
        ["new ritual"] = "KEYMANRITUAL",
        ["newest ritual"] = "KEYMANRITUAL",
        ["ritual ingredient"] = "KEYMAN",
        ["new ritual ingredient"] = "KEYMAN",
        ["ingredient for new ritual"] = "KEYMAN",
        ["what ingredient for new ritual"] = "KEYMAN",
        ["brainrot from new ritual"] = "LOSKEYMEN",
        ["brainrot from the new ritual"] = "LOSKEYMEN",
        ["new ritual reward"] = "LOSKEYMEN",
        ["reward from new ritual"] = "LOSKEYMEN",
        ["reward of new ritual"] = "LOSKEYMEN",

        -- Confirmed prices and income values
        ["secret lucky block robux"] = "2399",
        ["admin lucky block robux"] = "399",
        ["spyderelephant income"] = "1B",
        ["spider elephant income"] = "1B",
        ["strawberryelephant income"] = "750M",
        ["strawberry elephant income"] = "750M",
        ["meowl income"] = "600M",
        ["dragoncannelloni income"] = "250M",
        ["dragon cannelloni income"] = "250M",
        ["rebirth 17 cash"] = "7T",
        ["rebirth 17 multiplier"] = "11X",
        ["cat name"] = "NOVA",
        ["my cat"] = "NOVA",
        ["my cat name"] = "NOVA",
        ["my cats name"] = "NOVA",
        ["what is my cat name"] = "NOVA",
        ["what is my cats name"] = "NOVA",
    }

    for key, value in pairs(SAB_DB_V4) do
        SAB_DB[key] = value
    end

    -- Obsolete keys: the confirmed values belong to Rebirth 17, not Rebirth 12.
    SAB_DB["rebirth 12 cash"] = nil
    SAB_DB["rebirth 12 multiplier"] = nil
    SAB_DB["rebirth 12 brainrot"] = nil
end

-- Brainrot-count aliases: apply after all legacy/v2/v4 overrides.
SAB_DB['how much brainrot did i edit today'] = "3"
SAB_DB['how many brainrots did i edit today'] = "3"
SAB_DB['how much brainrot did i add today'] = "3"
SAB_DB['how many brainrots did i add today'] = "3"
SAB_DB['how many new brainrots did i add today'] = "3"
SAB_DB['how many new brainrots were added today'] = "3"
SAB_DB['how many brainrots are new today'] = "3"
SAB_DB['how many new brainrots did i add'] = "3"
SAB_DB['how many brainrots got added today'] = "3"
SAB_DB['how many new pets were added today'] = "3"
SAB_DB['how many new brainrots are there'] = "3"
SAB_DB['how many brainrots did we add'] = "3"
SAB_DB['how many brainrots were added recently'] = "3"
SAB_DB['how many new brainrots were released today'] = "3"
SAB_DB['how many new characters did i add today'] = "3"
SAB_DB['how many brainrots are in todays update'] = "3"
SAB_DB['how many new pets are there today'] = "3"
SAB_DB['how many brainrots did i add in this update'] = "3"
SAB_DB['whats the number of new brainrots today'] = "3"
SAB_DB['how many brainrots were introduced today'] = "3"
SAB_DB['how many new brainrots have been added'] = "3"
SAB_DB['how many new brainrots did we get today'] = "3"

-- Plural phrasings for the confirmed two-item current brainrot answer.
SAB_DB["what are the new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what are the new brainrots today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what are todays new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which are the new brainrots"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which brainrots are new today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["which new brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what new brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"
SAB_DB["what brainrots were added today"] = "XMASMOBY, SANTASANTASANTA"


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
    s = s:gsub("\226\128[\152\153]", "") -- typografische Apostrophe
    s = s:gsub("['`]", "")                 -- cat's -> cats (nicht "cat s")
    s = s:gsub("[%?%!%.%,%;%:\"]", " ")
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

    local clean
    if type(answer) == "string" then
        local first, second = answer:match("^%s*([%w%.]+)%s*,%s*([%w%.]+)%s*$")
        if first and second then
            clean = first:upper() .. ", " .. second:upper()
        else
            clean = upperClean(answer)
        end
    else
        clean = upperClean(answer)
    end
    if clean == "" or clean == "AND" or clean:find("ATTHEEND") or clean:find("ATTHESTART") then
        return nil
    end
    -- Multi-item DB answers are already complete; do not duplicate a pair for "twice".
    if clean:find(", ", 1, true) then
        if times then return nil end
        return clean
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
        local single = type(answer) == "string" and answer:match("^[A-Z0-9%.]+$") ~= nil
        local pair = type(answer) == "string" and answer:match("^[A-Z0-9%.]+, [A-Z0-9%.]+$") ~= nil
        local singleDigit = type(answer) == "string" and answer:match("^%d$") ~= nil
        return type(answer) == "string"
            and #answer >= 1 and #answer <= 120
            and (single or pair or singleDigit)
            -- Punkte nur als Dezimalpunkt zwischen Ziffern (DB-Werte wie 2.5M, 1.25X)
            and not answer:find("[^%d]%.") and not answer:find("%.[^%d]")
            and not answer:find("^%.") and not answer:find("%.$")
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

    -- Liefert nur passende lokale Fakten an Gemini, nicht die komplette Datenbank.
    -- Wiederholte Fragen verwenden einen kleinen Cache statt SAB_DB erneut zu durchsuchen.
    local databaseContextCache = {}
    local databaseContextCacheOrder = {}
    local DATABASE_CONTEXT_CACHE_LIMIT = 64
    function Engine.buildDatabaseContext(question)
        local q = basicClean(tostring(question or ""))
        local cachedContext = databaseContextCache[q]
        if cachedContext ~= nil then return cachedContext end
        local tokens = {}
        for word in q:gmatch("[%w]+") do tokens[word] = true end

        local identityHint = q:find("who am i", 1, true) ~= nil
            or q:find("who i am", 1, true) ~= nil
            or q:find("my identity", 1, true) ~= nil
            or q:find("my name", 1, true) ~= nil
            or q:find("real name", 1, true) ~= nil
        local petHint = q:find("pet", 1, true) ~= nil or q:find("dog", 1, true) ~= nil
            or q:find("cat", 1, true) ~= nil or q:find("animal", 1, true) ~= nil
        local brainrotHint = q:find("brainrot", 1, true) ~= nil
        local eventHint = q:find("event", 1, true) ~= nil or q:find("update", 1, true) ~= nil
        local ritualHint = q:find("ritual", 1, true) ~= nil or q:find("ingredient", 1, true) ~= nil

        local rows = {}
        for key, value in pairs(SAB_DB) do
            if type(key) == "string" and type(value) == "string" and value ~= "" then
                local lowerKey = key:lower()
                local score = 0
                local identityKey = lowerKey == "name" or lowerKey == "my name" or lowerKey == "sammy name"
                    or lowerKey:find("real name", 1, true) ~= nil
                    or lowerKey:find("full name", 1, true) ~= nil
                    or lowerKey:find("last name", 1, true) ~= nil
                    or lowerKey:find("middle name", 1, true) ~= nil
                    or lowerKey:find("surname", 1, true) ~= nil
                    or lowerKey:find("owner", 1, true) ~= nil
                    or lowerKey:find("creator", 1, true) ~= nil
                    or lowerKey:find("username", 1, true) ~= nil
                local identityNoise = lowerKey:find("worst", 1, true) ~= nil
                    or lowerKey:find("boring", 1, true) ~= nil
                    or lowerKey:find("favorite", 1, true) ~= nil
                    or lowerKey:find("twice", 1, true) ~= nil
                if not identityHint or identityKey then
                    for word in lowerKey:gmatch("[%w]+") do
                        if tokens[word] then score = score + 2 end
                    end
                end
                if identityHint then
                    if identityNoise or (not petHint and (lowerKey:find("pet", 1, true)
                        or lowerKey:find("dog", 1, true) or lowerKey:find("cat", 1, true))) then
                        score = 0
                    elseif lowerKey == "my name" or lowerKey == "real name" or lowerKey == "my real name"
                        or lowerKey == "my full name" then
                        score = score + 20
                    elseif lowerKey:find("owner", 1, true) or lowerKey:find("creator", 1, true) then
                        score = score + 8
                    elseif lowerKey:find("username", 1, true) then
                        score = score + 5
                    elseif lowerKey:find("name", 1, true) then
                        score = score + 2
                    end
                end
                if petHint and (lowerKey:find("pet", 1, true) or lowerKey:find("dog", 1, true)
                    or lowerKey:find("cat", 1, true) or lowerKey:find("animal", 1, true)) then
                    score = score + 6
                end
                if brainrotHint and lowerKey:find("brainrot", 1, true) then
                    score = score + 6
                    local newBrainrotIntent = tokens.new or tokens.latest or tokens.today or tokens.todays
                        or tokens.added or tokens.update or tokens.christmas
                    if newBrainrotIntent and (lowerKey:find("new brainrot", 1, true)
                        or lowerKey:find("today", 1, true) or lowerKey:find("todays", 1, true)
                        or lowerKey:find("latest", 1, true) or lowerKey:find("added", 1, true)) then
                        score = score + 20
                    end
                end
                if eventHint and (lowerKey:find("event", 1, true) or lowerKey:find("update", 1, true)
                    or lowerKey:find("today", 1, true) or lowerKey:find("latest", 1, true)) then
                    score = score + 4
                end
                if ritualHint and (lowerKey:find("ritual", 1, true) or lowerKey:find("ingredient", 1, true)
                    or lowerKey:find("keyman", 1, true) or lowerKey:find("loskeymen", 1, true)) then
                    score = score + 6
                end
                if score > 0 then
                    rows[#rows + 1] = { score = score, key = key, value = value }
                end
            end
        end

        table.sort(rows, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            if #a.key ~= #b.key then return #a.key < #b.key end
            return a.key < b.key
        end)

        local lines = {}
        local seen = {}
        local total = 0
        local maxChars = 4200
        local maxRows = 35
        if identityHint then lines[#lines + 1] = "CATEGORY: IDENTITY" end
        if petHint then lines[#lines + 1] = "CATEGORY: PETS" end
        if brainrotHint then lines[#lines + 1] = "CATEGORY: BRAINROTS" end
        if eventHint then lines[#lines + 1] = "CATEGORY: EVENTS_AND_UPDATES" end
        if ritualHint then lines[#lines + 1] = "CATEGORY: RITUALS" end
        for _, row in ipairs(rows) do
            local signature = row.key .. "=" .. row.value
            if not seen[signature] then
                local line = row.key .. " = " .. row.value
                if total + #line + 1 > maxChars or #lines >= maxRows then break end
                lines[#lines + 1] = line
                seen[signature] = true
                total = total + #line + 1
            end
        end
        local context = table.concat(lines, "\n")
        databaseContextCache[q] = context
        databaseContextCacheOrder[#databaseContextCacheOrder + 1] = q
        if #databaseContextCacheOrder > DATABASE_CONTEXT_CACHE_LIMIT then
            local expired = table.remove(databaseContextCacheOrder, 1)
            databaseContextCache[expired] = nil
        end
        return context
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
LastCodeTitle.Size = UDim2.new(1, -140, 0, 14)
LastCodeTitle.Position = UDim2.fromOffset(12, 8)
LastCodeTitle.ZIndex = 7

local ClearLastCodeBtn = new("TextButton", {
    Name = "ClearLastCodeBtn",
    Size = UDim2.fromOffset(56, 20),
    Position = UDim2.new(1, -130, 0, 6),
    BackgroundColor3 = Theme.BgMid,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "CLEAR",
    TextSize = fontSize(9),
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBlack,
    ZIndex = 7,
}, LastCodeCard)
corner(ClearLastCodeBtn, 6)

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

local clearPendingSniperParts
bindClick(ClearLastCodeBtn, function()
    LastOutputBox.Text = ""
    if clearPendingSniperParts then
        clearPendingSniperParts()
    end
    logLine("Last Code and pending Sniper parts cleared.", Theme.Dim)
end)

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

-- Riddle answers and detected code parts share the green LAST CODE output.

-- ── Dashboard: Riddle-Eingabe ──────────────────────────────
local RiddleCard = new("Frame", {
    Name = "RiddleCard",
    Size = UDim2.new(1, 0, 0, 74),
    BackgroundColor3 = Theme.CardGlass,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    LayoutOrder = 4,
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

-- ── Riddle-Controller: lokale Datenbank zuerst, dann optional Cloudflare ──────────
-- Ersetzt den früheren Demo-Handler. Schreibt Antworten ausschließlich in LAST CODE.
local PHANTIX_SOLVER = {}
local PHANTIX_SNIPER = {}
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
        local function cleanToken(value)
            if type(value) ~= "string" then return nil end
            value = value:gsub("^%s+", ""):gsub("%s+$", "")
            if value == "" then return nil end
            if value:upper():find("PASTE", 1, true) then return nil end
            return value
        end
        -- 1) Umgebungs-Token, 2) sonst der konfigurierte Fallback
        local token = cleanToken(env.PHANTIX_AUTH_TOKEN)
        if not token then token = cleanToken(AI_CONFIG.AuthToken) end
        return token
    end

    local function getRequestFunction()
        local candidate = (syn and syn.request) or (http and http.request) or http_request or request
        if type(candidate) == "function" then return candidate end
        return nil
    end

    -- Forward declaration: the visible-game submit helper is defined with the
    -- independent Code Sniper UI helpers below, before any solve callback runs.
    local submitRiddleAnswer

    local function showAnswer(answer, sourceTag, detail)
        local resolvedAnswer = tostring(answer or "")
        LastOutputBox.Text = resolvedAnswer
        solvedCount = solvedCount + 1
        updateCounters()
        logLine("[" .. sourceTag .. "] " .. resolvedAnswer .. (detail and ("  (" .. detail .. ")") or "") .. " — submitting through the visible game Codes UI…", Theme.Emerald)
        if submitRiddleAnswer and resolvedAnswer ~= "" then
            task.spawn(function()
                local callOk, submitted, reason = pcall(submitRiddleAnswer, resolvedAnswer)
                if callOk and submitted then
                    logLine("[RIDDLE] Answer auto-submitted through the game UI.", Theme.Emerald)
                else
                    local why = callOk and reason or submitted
                    logLine("[RIDDLE] Answer is in LAST CODE, but auto-submit failed: " .. tostring(why or "unknown error"), Theme.Warn)
                end
            end)
        else
            logLine("[RIDDLE] Answer is in LAST CODE, but the submit helper is unavailable.", Theme.Warn)
        end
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
            task.wait(0.025)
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
            Body = HttpService:JSONEncode({
                question = question,
                databaseContext = PHANTIX_ENGINE.buildDatabaseContext(question),
            }),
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
        -- Kein globaler Cooldown: unterschiedliche Fragen können parallel an Gemini.
        -- Doppelte identische Fragen werden bereits über pending[key] abgefangen.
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
        LastOutputBox.Text = "" -- alte Ausgabe vor einer neuen Riddle-Anfrage entfernen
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
                if remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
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
        SniperStatVal.Text = on and "ON" or "OFF"
        SniperStatVal.TextColor3 = on and Theme.Emerald or Theme.Dim
    end

    function PHANTIX_SOLVER.setListener(enabled)
        enabled = enabled == true
        listenerEnabled = enabled
        setSniperCard(enabled)
        if not enabled then
            generation = generation + 1
            listenerResolving = false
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

    -- ── Independent X Code Sniper (separate from the Riddle listener) ─────
    local sniperEnabled = false
    local sniperAutoSubmit = true
    local sniperSpamRedeem = false
    local sniperSubmitAfter = 3
    local sniperParts = {}
    local sniperSeen = {}
    local sniperConnection = nil
    local sniperResolving = false
    local sniperGeneration = 0
    local sniperSequenceGeneration = 0
    local sniperClearGeneration = 0
    local SNIPER_MAX_RETRIES = 2
    local SNIPER_RETRY_DELAY = 2.5

    local function sniperCleanPart(raw)
        local text = tostring(raw or "")
        text = text:gsub("<[^>]->", " ")
        text = text:gsub("&nbsp;", " "):gsub("&amp;", "&")
        text = text:gsub("%s+[Bb][Yy]%s*:?%s+[%w_%-]+%s*$", "")
        text = text:match("^%s*(.-)%s*$") or ""
        if text == "" then return nil end

        -- Common announcement wrappers: "Code: ABC123", "Use code ABC123", etc.
        local candidate = text:match("[Cc][Oo][Dd][Ee]%s*:%s*([%w_%-]+)")
            or text:match("[Cc][Oo][Dd][Ee]%s+[Ii][Ss]%s+([%w_%-]+)")
            or text:match("[Cc][Oo][Dd][Ee]%s+([%w_%-]+)")
        if candidate and candidate:lower() ~= "is" then text = candidate end

        local lower = text:lower()
        if lower == "use code" or lower == "code" or lower == "redeem"
            or lower == "new code" or lower == "codes" then
            return nil
        end
        -- A code fragment must be one token; discard announcement prose.
        if text:find("%s") then return nil end
        if not text:match("^[%w_%-]+$") or #text < 3 then return nil end
        return text
    end

    -- UI-Suche nach dem bewährten Ablauf aus "Exe Code Sniper.txt":
    -- zuerst PlayerGui.Codes, danach Code-Buttons öffnen und sichtbare TextBoxen suchen.
    local function sniperIsOurGui(instance)
        local current = instance
        for _ = 1, 10 do
            if not current then break end
            if current.Name == UI_NAME or current.Name == "ExeCodeSniperUI"
                or current.Name == "SourcesHubRedeemerGui"
                or current.Name == "ExeCodeSniperSettingsUI" then
                return true
            end
            current = current.Parent
        end
        return false
    end

    local function sniperIsVisibleChain(instance)
        local current = instance
        while current do
            if current:IsA("GuiObject") and not current.Visible then return false end
            if current:IsA("ScreenGui") then return current.Enabled end
            current = current.Parent
        end
        return true
    end

    local function sniperSetVisibleChain(instance)
        local current = instance
        while current and current ~= playerGui do
            if current:IsA("ScreenGui") then
                current.Enabled = true
            elseif current:IsA("GuiObject") then
                current.Visible = true
            end
            current = current.Parent
        end
    end

    local function sniperFindAllTextBoxes()
        local boxes = {}
        for _, gui in ipairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and not sniperIsOurGui(gui) then
                for _, item in ipairs(gui:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        boxes[#boxes + 1] = item
                    end
                end
            end
        end
        return boxes
    end

    local function sniperFindCodeButtons()
        local buttons = {}
        for _, gui in ipairs(playerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and not sniperIsOurGui(gui) then
                for _, item in ipairs(gui:GetDescendants()) do
                    if (item:IsA("TextButton") or item:IsA("ImageButton")) and not sniperIsOurGui(item) then
                        local name = tostring(item.Name):lower()
                        local parentName = (item.Parent and tostring(item.Parent.Name) or ""):lower()
                        if (name:find("code", 1, true) or name:find("redeem", 1, true)
                            or parentName:find("code", 1, true) or parentName:find("redeem", 1, true))
                            and sniperIsVisibleChain(item) then
                            buttons[#buttons + 1] = item
                        end
                    end
                end
            end
        end
        return buttons
    end

    local function sniperClickButton(button)
        if not button then return false end
        -- Port of clickButton() from Exe Code Sniper.txt. It tries the same
        -- Roblox button signals and executor-supported click helpers.
        local methods = {
            function() button.MouseButton1Click:Fire() end,
            function() button.Activated:Fire() end,
        }
        if type(firesignal) == "function" then
            methods[#methods + 1] = function() firesignal(button.MouseButton1Click) end
            methods[#methods + 1] = function() firesignal(button.Activated) end
        end
        if type(getconns) == "function" then
            methods[#methods + 1] = function()
                local ok1, connections1 = pcall(getconns, button.MouseButton1Click)
                if ok1 and type(connections1) == "table" then
                    for _, connection in ipairs(connections1) do pcall(function() connection:Fire() end) end
                end
                local ok2, connections2 = pcall(getconns, button.Activated)
                if ok2 and type(connections2) == "table" then
                    for _, connection in ipairs(connections2) do pcall(function() connection:Fire() end) end
                end
            end
        end
        if type(fireclick) == "function" then
            methods[#methods + 1] = function() fireclick(button) end
        end
        local anyOk = false
        for _, method in ipairs(methods) do
            local ok = pcall(method)
            anyOk = anyOk or ok
        end
        if not anyOk then
            anyOk = pcall(function() button:Activate() end)
        end
        return anyOk
    end

    local function sniperFireBoxFocusLost(box)
        if not box then return false end
        local anyFired = false
        if type(firesignal) == "function" then
            local ok = pcall(firesignal, box.FocusLost, true)
            anyFired = anyFired or ok
        end
        if type(getconns) == "function" then
            local ok, connections = pcall(getconns, box.FocusLost)
            if ok and type(connections) == "table" then
                for _, connection in ipairs(connections) do
                    local callback
                    pcall(function() callback = connection.Function end)
                    if callback and type(getupvalues) == "function" and type(setupv) == "function" then
                        local upOk, upvalues = pcall(getupvalues, callback)
                        if upOk and type(upvalues) == "table" then
                            for index, value in pairs(upvalues) do
                                if type(value) == "boolean" and value == true then
                                    pcall(setupv, callback, index, false)
                                end
                            end
                        end
                    end
                    local fireOk = pcall(function()
                        if connection.Enabled ~= false then connection:Fire(true) end
                    end)
                    anyFired = anyFired or fireOk
                end
            end
        end
        if not anyFired then
            anyFired = pcall(function() box:ReleaseFocus(true) end)
        end
        return anyFired
    end

    local function sniperFindCodeBox()
        local codesGui = playerGui:FindFirstChild("Codes")
        if codesGui then
            if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
            local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
            if codesFrame then
                if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
                local current = codesFrame
                while current and current ~= codesGui do
                    if current:IsA("GuiObject") then current.Visible = true end
                    current = current.Parent
                end
                for _, item in ipairs(codesFrame:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        sniperSetVisibleChain(item)
                        return item, codesFrame
                    end
                end
            end
        end

        -- As in Exe Code Sniper: open visible Code/Redeem tabs first.
        for _, button in ipairs(sniperFindCodeButtons()) do
            sniperClickButton(button)
            task.wait(0)
        end

        local box = nil
        local deadline = os.clock() + 2
        repeat
            local allBoxes = sniperFindAllTextBoxes()
            for _, item in ipairs(allBoxes) do
                if sniperIsVisibleChain(item) then
                    local name = tostring(item.Name):lower()
                    local parentName = (item.Parent and tostring(item.Parent.Name) or ""):lower()
                    if name:find("code", 1, true) or parentName:find("code", 1, true)
                        or name:find("redeem", 1, true) or parentName:find("redeem", 1, true)
                        or name:find("input", 1, true) or parentName:find("textbox", 1, true)
                        or name:find("enter", 1, true) then
                        box = item
                        break
                    end
                end
            end
            if not box then
                for _, item in ipairs(allBoxes) do
                    if sniperIsVisibleChain(item) then box = item; break end
                end
            end
            if box then break end
            task.wait()
        until os.clock() >= deadline

        if box then return box, box:FindFirstAncestorOfClass("ScreenGui") end
        return nil, nil
    end

    local function sniperFindSubmitButton(root, allowFallback)
        if not root then return nil end
        local acceptedLabels = {
            "submit", "redeem", "claim", "confirm", "enter", "send", "apply", "ok", "use", "go", "check",
            "absenden", "einlösen", "loesen", "lösen", "bestätigen", "bestaetigen", "senden"
        }
        local buttons = {}
        for _, item in ipairs(root:GetDescendants()) do
            if (item:IsA("TextButton") or item:IsA("ImageButton"))
                and not sniperIsOurGui(item) and sniperIsVisibleChain(item) then
                local name = tostring(item.Name):lower()
                local label = ""
                pcall(function() label = tostring(item.Text):lower() end)
                for _, word in ipairs(acceptedLabels) do
                    if name:find(word, 1, true) or label:find(word, 1, true) then
                        return item
                    end
                end
                buttons[#buttons + 1] = item
            end
        end
        if allowFallback then
            for _, item in ipairs(buttons) do
                local name = tostring(item.Name):lower()
                if not name:find("close", 1, true) and not name:find("toggle", 1, true)
                    and name ~= "x" then
                    return item
                end
            end
        end
        return nil
    end

    -- Gemeinsamer sichtbarer Codes-UI-Weg: Riddle-Antworten und Code Sniper
    -- verwenden dieselbe echte Codes-Box und den dazugehörigen Submit-Button.
    local function submitVisibleGameCode(code)
        local playerGuiNow = playerGui or player:FindFirstChildOfClass("PlayerGui")
        if not playerGuiNow then return false, "no PlayerGui" end

        local codesGui = playerGuiNow:FindFirstChild("Codes")
        if codesGui then
            if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
            local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
            if codesFrame then
                if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
                local current = codesFrame
                while current and current ~= codesGui do
                    if current:IsA("GuiObject") then current.Visible = true end
                    current = current.Parent
                end
                local box
                for _, item in ipairs(codesFrame:GetDescendants()) do
                    if item:IsA("TextBox") and not sniperIsOurGui(item) then
                        box = item
                        sniperSetVisibleChain(box)
                        break
                    end
                end
                if box then
                    local okSet, setError = pcall(function() box.Text = tostring(code) end)
                    if not okSet then return false, "could not fill Codes input: " .. tostring(setError) end
                    local button = sniperFindSubmitButton(codesFrame, true)
                    if button then sniperClickButton(button) end
                    sniperFireBoxFocusLost(box)
                    if not button then
                        return false, "Codes input was filled, but no submit button was found in PlayerGui.Codes"
                    end
                    return true, "submitted via PlayerGui.Codes"
                end
            end
        end

        -- Fallback wie im Original: Code-Tabs öffnen, dann sichtbare TextBox suchen.
        for _, button in ipairs(sniperFindCodeButtons()) do
            sniperClickButton(button)
            task.wait(0)
        end
        local box = sniperFindCodeBox()
        if not box then return false, "no codebox visible" end
        local okSet, setError = pcall(function() box.Text = tostring(code) end)
        if not okSet then return false, "could not fill codebox: " .. tostring(setError) end

        local redeemButton = nil
        local parent = box.Parent
        for _ = 1, 8 do
            if not parent then break end
            redeemButton = sniperFindSubmitButton(parent, false)
            if redeemButton then break end
            parent = parent.Parent
        end
        if not redeemButton then
            local screen = box:FindFirstAncestorOfClass("ScreenGui")
            if screen then redeemButton = sniperFindSubmitButton(screen, true) end
        end
        if not redeemButton then
            return false, "codebox was filled, but no visible submit button was found"
        end
        sniperClickButton(redeemButton)
        sniperFireBoxFocusLost(box)
        return true, "submitted via dynamic search"
    end

    submitRiddleAnswer = function(answer)
        return submitVisibleGameCode(answer)
    end

    local function sniperSubmitCode(code, generationAtStart, clearGenerationAtStart)
        if generationAtStart ~= sniperGeneration or clearGenerationAtStart ~= sniperClearGeneration or not sniperEnabled then
            return false
        end
        local submitted, reason = submitVisibleGameCode(code)
        if not submitted then
            logLine("Code Sniper could not submit: " .. tostring(reason), Theme.Warn)
            return false
        end

        if sniperSpamRedeem then
            -- Bounded retries with a cooldown; never run the source's rapid-fire loop.
            for attempt = 1, SNIPER_MAX_RETRIES do
                task.wait(SNIPER_RETRY_DELAY)
                if generationAtStart ~= sniperGeneration or clearGenerationAtStart ~= sniperClearGeneration or not sniperEnabled then break end
                local currentBox = sniperFindCodeBox()
                if not currentBox then break end
                pcall(function() currentBox.Text = code end)
                local currentRoot = currentBox:FindFirstAncestorOfClass("ScreenGui")
                local currentButton = sniperFindSubmitButton(currentRoot)
                if currentButton then
                    pcall(function() currentButton:Activate() end)
                else
                    break
                end
            end
        end
        logLine("Code Sniper submitted: " .. code, Theme.Emerald)
        return true
    end

    local function sniperAppendPart(part)
        if not sniperEnabled or not part then return end
        -- Do not deduplicate individual parts: a valid code may repeat a word.
        -- The reference implementation deduplicates only the completed code.
        sniperParts[#sniperParts + 1] = part
        local combined = table.concat(sniperParts)
        local count = #sniperParts
        LastOutputBox.Text = combined

        -- Mirror the original Exe Code Sniper behavior: every part is pasted
        -- into the game's visible code field immediately; submit only at N/N.
        local box = sniperFindCodeBox()
        if box and box.Parent then
            pcall(function() box.Text = combined end)
        end
        logLine("Code " .. count .. "/" .. sniperSubmitAfter .. " captured: " .. part .. " | current code: " .. combined, Theme.Cyan)
        if not box then
            logLine("Code part saved; the game's Codes input is not currently available. It will be filled when found.", Theme.Warn)
        end

        sniperSequenceGeneration = sniperSequenceGeneration + 1
        local sequenceAtStart = sniperSequenceGeneration
        task.delay(20, function()
            if sequenceAtStart == sniperSequenceGeneration and #sniperParts > 0 then
                table.clear(sniperParts)
                logLine("Code sequence expired; waiting for a fresh code.", Theme.Dim)
            end
        end)

        if count >= sniperSubmitAfter then
            local completedCode = combined
            table.clear(sniperParts)
            sniperSequenceGeneration = sniperSequenceGeneration + 1
            local completeKey = completedCode:lower()
            if sniperSeen[completeKey] then
                logLine("Duplicate completed code ignored: " .. completedCode, Theme.Dim)
                return
            end
            sniperSeen[completeKey] = true
            task.delay(1.25, function() sniperSeen[completeKey] = nil end)
            if sniperAutoSubmit then
                local myGeneration = sniperGeneration
                local myClearGeneration = sniperClearGeneration
                task.spawn(function()
                    if myClearGeneration ~= sniperClearGeneration then return end
                    local ok, submitted, reason = pcall(sniperSubmitCode, completedCode, myGeneration, myClearGeneration)
                    if not ok then
                        logLine("Code Sniper submit error: " .. tostring(submitted), Theme.Warn)
                    elseif not submitted and reason then
                        logLine("Code Sniper could not submit: " .. tostring(reason), Theme.Warn)
                    end
                end)
            else
                logLine("Complete code ready: " .. completedCode .. " (Auto Submit is OFF).", Theme.Emerald)
            end
        end
    end

    local function sniperOnAnnouncement(...)
        if not sniperEnabled then return end
        -- Exe Code Sniper reads the notification's first argument as the code token.
        local raw = (...)
        if type(raw) ~= "string" then return end
        local text = raw:gsub("<[^>]->", "")
        text = text:match("^%s*(.-)%s*$") or ""
        if text == "" or text:find("%s") then return end
        local part = sniperCleanPart(text)
        if part then sniperAppendPart(part) end
    end

    local function stopSniperListener()
        sniperGeneration = sniperGeneration + 1
        sniperResolving = false
        table.clear(sniperParts)
        if sniperConnection then
            pcall(function() sniperConnection:Disconnect() end)
            sniperConnection = nil
        end
    end

    function PHANTIX_SNIPER.setEnabled(enabled)
        sniperEnabled = enabled == true
        if not sniperEnabled then
            stopSniperListener()
            logLine("Code Sniper OFF.", Theme.Dim)
            return
        end
        if sniperConnection or sniperResolving then return end
        sniperResolving = true
        local myGeneration = sniperGeneration
        logLine("Code Sniper ON. Attaching its independent announcement listener…", Theme.Emerald)
        task.spawn(function()
            local okResolve, remote = pcall(resolveNotifyRemote)
            sniperResolving = false
            if not sniperEnabled or myGeneration ~= sniperGeneration then return end
            if not okResolve or not remote
                or (not remote:IsA("RemoteEvent") and not remote:IsA("UnreliableRemoteEvent")) then
                logLine("Code Sniper could not find the public announcement event.", Theme.Warn)
                return
            end
            local okConnect, connection = pcall(function()
                return remote.OnClientEvent:Connect(function(...)
                    pcall(sniperOnAnnouncement, ...)
                end)
            end)
            if not okConnect or not connection then
                logLine("Code Sniper could not attach its listener.", Theme.Red)
                return
            end
            sniperConnection = connection
            logLine("Code Sniper listener attached independently: " .. remote.Name .. ".", Theme.Emerald)
        end)
    end

    function PHANTIX_SNIPER.setAutoSubmit(enabled)
        sniperAutoSubmit = enabled == true
        logLine("Code Sniper Auto Submit " .. (sniperAutoSubmit and "ON." or "OFF."), sniperAutoSubmit and Theme.Emerald or Theme.Dim)
    end

    function PHANTIX_SNIPER.setSpamRedeem(enabled)
        sniperSpamRedeem = enabled == true
        logLine("Code Sniper bounded retry " .. (sniperSpamRedeem and "ON (maximum 2 retries)." or "OFF."), sniperSpamRedeem and Theme.Warn or Theme.Dim)
    end

    function PHANTIX_SNIPER.setSubmitAfter(value)
        sniperSubmitAfter = math.clamp(math.floor(tonumber(value) or 3), 1, 5)
        table.clear(sniperParts)
        table.clear(sniperSeen)
        sniperSequenceGeneration = sniperSequenceGeneration + 1
        sniperClearGeneration = sniperClearGeneration + 1
        logLine("Code Sniper Submit After set to " .. sniperSubmitAfter .. " parts.", Theme.Cyan)
        return sniperSubmitAfter
    end

    function PHANTIX_SNIPER.clear()
        table.clear(sniperParts)
        table.clear(sniperSeen)
        sniperSequenceGeneration = sniperSequenceGeneration + 1
        sniperClearGeneration = sniperClearGeneration + 1
    end

    clearPendingSniperParts = function()
        PHANTIX_SNIPER.clear()
    end

    function PHANTIX_SOLVER.shutdown()
        aiEnabled = false
        listenerEnabled = false
        generation = generation + 1
        stopListening()
        sniperEnabled = false
        stopSniperListener()
    end
end

applyPowerState = function(enabled)
    PHANTIX_SOLVER.setListener(enabled)
    PHANTIX_SNIPER.setEnabled(enabled)
    logLine(enabled and "PHANTIX listeners enabled." or "PHANTIX listeners stopped.", enabled and Theme.Emerald or Theme.Dim)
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

-- Appearance toggles removed: keep the dashboard clean and reduce Settings clutter.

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

makeSettingToggle(4, "SNIPE / GLOBAL MESSAGES", false, function(enabled)
    -- One visible switch controls both independent listeners.
    PHANTIX_SOLVER.setListener(enabled)
    PHANTIX_SNIPER.setEnabled(enabled)
end)

makeSettingToggle(5, "AI Fallback (Cloudflare)", false, function(enabled)
    PHANTIX_SOLVER.setAi(enabled)
end)

-- Code Sniper listener is controlled by the single SNIPE / GLOBAL MESSAGES toggle.

makeSettingToggle(7, "SNIPER AUTO SUBMIT", true, function(enabled)
    PHANTIX_SNIPER.setAutoSubmit(enabled)
end)

makeSettingToggle(8, "SNIPER SPAM REDEEM (SAFE RETRIES)", false, function(enabled)
    PHANTIX_SNIPER.setSpamRedeem(enabled)
end)

do
    local selectedParts = 3
    local row = new("Frame", {
        Name = "SniperSubmitAfterRow",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.CardGlass,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        LayoutOrder = 9,
        ZIndex = 6,
    }, SettingsContent)
    corner(row, 10)
    stroke(row, Theme.PurpleLight, 1, 0.4)

    local caption = makeLabel(row, "SNIPER SUBMIT AFTER: 3 PARTS", 10, Theme.Text, Enum.Font.GothamSemibold)
    caption.Size = UDim2.new(1, -104, 1, 0)
    caption.Position = UDim2.fromOffset(12, 0)
    caption.ZIndex = 7

    local minus = new("TextButton", {
        Size = UDim2.fromOffset(30, 26),
        Position = UDim2.new(1, -76, 0.5, -13),
        BackgroundColor3 = Theme.BgMid,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "−",
        TextSize = fontSize(14),
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        ZIndex = 7,
    }, row)
    corner(minus, 7)

    local plus = new("TextButton", {
        Size = UDim2.fromOffset(30, 26),
        Position = UDim2.new(1, -40, 0.5, -13),
        BackgroundColor3 = Theme.BgMid,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "+",
        TextSize = fontSize(14),
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        ZIndex = 7,
    }, row)
    corner(plus, 7)

    local function updateSubmitAfter(nextValue)
        selectedParts = PHANTIX_SNIPER.setSubmitAfter(nextValue)
        caption.Text = "SNIPER SUBMIT AFTER: " .. selectedParts .. (selectedParts == 1 and " PART" or " PARTS")
    end
    bindClick(minus, function() updateSubmitAfter(selectedParts - 1) end)
    bindClick(plus, function() updateSubmitAfter(selectedParts + 1) end)
end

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
logLine("Local database: " .. PHANTIX_ENGINE.dbCount .. " entries. Local answers are used first.", Theme.Emerald)
logLine("Cloudflare AI fallback is OFF. Enable it in Settings; a token is needed (see file header).", Theme.Dim)
task.spawn(loadBackgroundImage)
task.spawn(loadTitleImage)

print("[PHANTIX] " .. PHANTIX_VERSION .. " Nebula Luxe Colorwave loaded.")
