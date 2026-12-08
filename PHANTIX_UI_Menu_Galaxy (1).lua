-- PHANTIX UI-Menü (eigenständig, NICHT die Main-Datei): rechteckiges Menü + Bild-Kopfstück oben
-- USE_GALAXY = true  -> mit Hintergrund wie in der Main-Datei (Galaxy-Bild + Nebula-Farbwolken)
-- USE_GALAXY = false -> ohne Bild-Hintergrund (nur dunkler Verlauf)
local USE_GALAXY = true
local HEADER_ID = "rbxassetid://132075514003531"   -- Kopfstück (Zacken + Logo + Krone)
local GALAXY_ASSET_ID = "rbxassetid://90923178598005"  -- gleicher Hintergrund wie in der Main-Datei
local GLASS = USE_GALAXY and 0.55 or 0.1          -- Durchsichtigkeit der Karten (Galaxy: Bild scheint durch)
local HEADER_RATIO = 232 / 1575                    -- Höhe/Breite des PNG
local W, H = 560, 360                              -- Menügröße in Pixel
local HEADER_W = 600
local HEADER_H = math.floor(HEADER_W * HEADER_RATIO + 0.5)

local VIOLET  = Color3.fromRGB(104, 1, 236)
local PURPLE  = Color3.fromRGB(168, 85, 247)
local MAGENTA = Color3.fromRGB(219, 7, 249)
local CYAN    = Color3.fromRGB(2, 244, 239)
local GREEN   = Color3.fromRGB(1, 241, 86)
local BODY    = Color3.fromRGB(8, 7, 22)
local TAB     = Color3.fromRGB(23, 14, 58)
local CARD    = Color3.fromRGB(20, 15, 50)
local TEXT    = Color3.fromRGB(249, 247, 255)
local DIM     = Color3.fromRGB(165, 168, 205)

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local parent
pcall(function() if gethui then parent = gethui() end end)
if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
if not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
pcall(function() local old = parent:FindFirstChild("PhantixUIMenu"); if old then old:Destroy() end end)

local function new(class, props, par)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if par then o.Parent = par end
    return o
end
local function round(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function outline(o, color, th, tr) return new("UIStroke", { Color = color, Thickness = th or 2, Transparency = tr or 0 }, o) end
local function gradient(o, c0, c1, rot, c2)
    local keys = { ColorSequenceKeypoint.new(0, c0) }
    if c2 then keys[#keys + 1] = ColorSequenceKeypoint.new(0.5, c1); keys[#keys + 1] = ColorSequenceKeypoint.new(1, c2)
    else keys[#keys + 1] = ColorSequenceKeypoint.new(1, c1) end
    return new("UIGradient", { Color = ColorSequence.new(keys), Rotation = rot or 0 }, o)
end
local function tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
local function label(par, props)
    local d = { BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }
    for k, v in pairs(props) do d[k] = v end
    return new("TextLabel", d, par)
end

local gui = new("ScreenGui", { Name = "PhantixUIMenu", ResetOnSpawn = false, IgnoreGuiInset = true }, parent)

local win = new("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, math.floor(HEADER_H / 2 - 17)),
    BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)
-- Passt das Menü auf kleine Bildschirme (Handy): automatisch verkleinern
local winScale = new("UIScale", { Scale = 1 }, win)
pcall(function()
    local view = workspace.CurrentCamera.ViewportSize
    winScale.Scale = math.max(0.45, math.min(1, view.Y / (H + HEADER_H + 40), view.X / (W + 40)))
end)
local baseScale = winScale.Scale
winScale.Scale = baseScale * 0.82
tween(winScale, 0.5, { Scale = baseScale }, Enum.EasingStyle.Back)

-- ── Hintergrund: Verlauf (+ Nebula-Wolken und Galaxy-Bild bei USE_GALAXY) ──
local bg = new("Frame", {
    Name = "Background", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BODY, BorderSizePixel = 0,
    ClipsDescendants = true, ZIndex = 1,
}, win)
round(bg, 14)
gradient(bg, Color3.fromRGB(22, 9, 53), Color3.fromRGB(7, 6, 25), 135, Color3.fromRGB(4, 22, 39))
local galaxyImage
if USE_GALAXY then
    local function blob(name, color, size, pos, tr)
        local f = new("Frame", { Name = name, Size = size, Position = pos, BackgroundColor3 = color,
            BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = 1 }, bg)
        round(f, 200)
        return f
    end
    blob("NebulaPurple", PURPLE, UDim2.new(0.9, 0, 0.7, 0), UDim2.new(-0.25, 0, -0.15, 0), 0.82)
    blob("NebulaEmerald", Color3.fromRGB(0, 225, 158), UDim2.new(0.7, 0, 0.6, 0), UDim2.new(0.55, 0, 0.55, 0), 0.88)
    blob("NebulaCyan", Color3.fromRGB(42, 211, 255), UDim2.new(0.6, 0, 0.5, 0), UDim2.new(0.55, 0, -0.2, 0), 0.88)
    blob("NebulaMagenta", Color3.fromRGB(239, 72, 190), UDim2.new(0.6, 0, 0.5, 0), UDim2.new(-0.2, 0, 0.6, 0), 0.88)
    galaxyImage = new("ImageLabel", {
        Name = "GalaxyImage", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "",
        ImageTransparency = 0, ScaleType = Enum.ScaleType.Crop, ZIndex = 2,
    }, bg)
    new("Frame", { Name = "ReadabilityOverlay", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(7, 6, 25),
        BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 3 }, bg)
end

-- Rand mit Farbverlauf, dreht sich
local border = outline(win, Color3.new(1, 1, 1), 3, 0)
round(win, 14)
local borderGradient = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(0.35, MAGENTA),
        ColorSequenceKeypoint.new(0.7, CYAN), ColorSequenceKeypoint.new(1, GREEN),
    }), Rotation = 35,
}, border)
TweenService:Create(borderGradient, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 395 }):Play()

-- Touch-/Klick-Welle und Druck-Animation (wie in v3, unverändert)
local function ripple(host, input, color)
    pcall(function()
        local sc = winScale.Scale
        local rx = (input.Position.X - host.AbsolutePosition.X) / sc
        local ry = (input.Position.Y - host.AbsolutePosition.Y) / sc
        local big = math.max(host.AbsoluteSize.X, host.AbsoluteSize.Y) / sc * 2.4
        local r = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = color, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 6,
        }, host)
        round(r, 999)
        tween(r, 0.55, { Size = UDim2.fromOffset(big, big), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
        task.delay(0.6, function() pcall(function() r:Destroy() end) end)
    end)
end
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
local function pressFx(button, target, color)
    local sc = new("UIScale", { Scale = 1 }, target)
    local strokeObj = target:FindFirstChildOfClass("UIStroke")
    local baseThick, baseTr = 2, 0
    if strokeObj then baseThick, baseTr = strokeObj.Thickness, strokeObj.Transparency end
    -- weißer Aufleucht-Film beim Drücken
    local flashFilm = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6 }, target)
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            tween(sc, 0.08, { Scale = 0.9 }, Enum.EasingStyle.Quad)
            tween(flashFilm, 0.08, { BackgroundTransparency = 0.78 }, Enum.EasingStyle.Quad)
            if strokeObj then tween(strokeObj, 0.1, { Thickness = baseThick + 2, Transparency = 0 }, Enum.EasingStyle.Quad) end
            ripple(target, input, color or Color3.new(1, 1, 1))
            task.delay(0.09, function() pcall(function() ripple(target, input, Color3.new(1, 1, 1)) end) end)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            tween(sc, 0.15, { Scale = 1.04 })
        end
    end)
    button.InputEnded:Connect(function(input)
        if isPress(input) then
            tween(sc, 0.12, { Scale = 1.08 }, Enum.EasingStyle.Quad)
            task.delay(0.12, function() tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
            tween(flashFilm, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
            if strokeObj then tween(strokeObj, 0.4, { Thickness = baseThick, Transparency = baseTr }) end
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then tween(sc, 0.2, { Scale = 1 }) end
    end)
    return sc
end

-- Globale Touch-Effekte im ganzen Fenster: Tipp-Ringe, Funken und Finger-Spur
local fxLayer = new("Frame", { Name = "TouchFx", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 45 }, win)
local PALETTE = { VIOLET, MAGENTA, CYAN, GREEN, PURPLE }
local touchDown, lastTrail, colorStep = false, 0, 0
local function winLocal(input)
    local sc = winScale.Scale
    return (input.Position.X - win.AbsolutePosition.X) / sc, (input.Position.Y - win.AbsolutePosition.Y) / sc
end
local function inWindow(x, y) return x >= 0 and y >= 0 and x <= W and y <= H end
local function fxCircle(x, y, size, color, ring)
    local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = color, BackgroundTransparency = ring and 1 or 0.1, BorderSizePixel = 0, ZIndex = 45 }, fxLayer)
    round(f, 999)
    if ring then outline(f, color, 3, 0) end
    return f
end
local function tapBurst(x, y)
    local color = PALETTE[(colorStep % #PALETTE) + 1]; colorStep = colorStep + 1
    local r1 = fxCircle(x, y, 8, color, true)
    tween(r1, 0.5, { Size = UDim2.fromOffset(78, 78) }, Enum.EasingStyle.Quad)
    tween(r1:FindFirstChildOfClass("UIStroke"), 0.5, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Quad)
    task.delay(0.55, function() pcall(function() r1:Destroy() end) end)
    task.delay(0.09, function()
        local r2 = fxCircle(x, y, 6, Color3.new(1, 1, 1), true)
        tween(r2, 0.4, { Size = UDim2.fromOffset(46, 46) }, Enum.EasingStyle.Quad)
        tween(r2:FindFirstChildOfClass("UIStroke"), 0.4, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Quad)
        task.delay(0.45, function() pcall(function() r2:Destroy() end) end)
    end)
    for k = 1, 8 do
        local ang = math.rad(k * 45 + math.random(-12, 12))
        local dist = math.random(26, 50)
        local p = fxCircle(x, y, math.random(3, 5), PALETTE[math.random(1, #PALETTE)], false)
        tween(p, 0.5, { Position = UDim2.fromOffset(x + math.cos(ang) * dist, y + math.sin(ang) * dist), BackgroundTransparency = 1,
            Size = UDim2.fromOffset(1, 1) }, Enum.EasingStyle.Quad)
        task.delay(0.55, function() pcall(function() p:Destroy() end) end)
    end
end
local function trailDot(x, y)
    colorStep = colorStep + 1
    local d = fxCircle(x, y, 12, PALETTE[(colorStep % #PALETTE) + 1], false)
    tween(d, 0.4, { Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
    task.delay(0.45, function() pcall(function() d:Destroy() end) end)
end
UIS.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        local x, y = winLocal(input)
        if inWindow(x, y) then touchDown = true; pcall(tapBurst, x, y) end
    end
end)
UIS.InputChanged:Connect(function(input)
    if touchDown and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local now = os.clock()
        if now - lastTrail > 0.03 then
            lastTrail = now
            local x, y = winLocal(input)
            if inWindow(x, y) then pcall(trailDot, x, y) end
        end
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then touchDown = false end
end)

-- Fertiger Button mit Verlauf (Basis klippt die Welle, Text-Button liegt darüber)
local function gradButton(par, name, text, x, y, w, h, c0, c1, onClick)
    local base = new("Frame", { Name = name .. "Base", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 5 }, par)
    round(base, 9); gradient(base, c0, c1, 20); outline(base, Color3.new(1, 1, 1), 1, 0.7)
    local b = new("TextButton", { Name = name, Text = text, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TEXT,
        BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 8 }, base)
    pressFx(b, base, Color3.new(1, 1, 1))
    b.Activated:Connect(function() if onClick then onClick(b) end end)
    return b, base
end

local body = new("Frame", { Name = "Body", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, win)

-- Kopfstück: ragt über den oberen Rand wie der Titel in der Main-Datei
local header = new("ImageLabel", {
    Name = "HeaderImage", BackgroundTransparency = 1, BorderSizePixel = 0,
    Image = "", ScaleType = Enum.ScaleType.Fit,
    Size = UDim2.fromOffset(HEADER_W, HEADER_H),
    Position = UDim2.fromOffset((W - HEADER_W) / 2, -HEADER_H + 34),
    ZIndex = 20,
}, win)

local fallback = new("TextLabel", {
    Name = "HeaderFallback", BackgroundTransparency = 1, Visible = true,
    Size = UDim2.fromOffset(240, 34), Position = UDim2.fromOffset((W - 240) / 2, 4),
    Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = MAGENTA, Text = "PHANTIX", ZIndex = 21,
}, win)
-- Kopfstück laden wie der Titel in der Main-Datei: Decal-Prüfung -> direkt -> Asset-URL,
-- jeweils mit PreloadAsync + IsLoaded. Das Ergebnis steht im Status-Feld und im Log.
local setHeaderStatus = function() end
local function runWithTimeout(seconds, work)
    local finished = false
    task.spawn(function() pcall(work); finished = true end)
    local startedAt = os.clock()
    while not finished and os.clock() - startedAt < seconds do task.wait(0.1) end
    return finished
end
local function loadHeader()
    local assetNumber = tostring(HEADER_ID):match("%d+")
    if not assetNumber then setHeaderStatus("Header: ungültige ID", true) return end
    setHeaderStatus("Header: lädt…", false)
    local candidates = {}
    local objects
    runWithTimeout(8, function() objects = game:GetObjects("rbxassetid://" .. assetNumber) end)
    if type(objects) == "table" and #objects > 0 then
        for _, object in ipairs(objects) do
            local ok, texture = pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then return object.Texture end
                return nil
            end)
            if ok and type(texture) == "string" and texture ~= "" then
                table.insert(candidates, { texture, "decal image" })
            end
            pcall(function() object:Destroy() end)
        end
    end
    table.insert(candidates, { HEADER_ID, "rbxassetid" })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url" })

    local lastReason = "kein Ergebnis"
    for _, candidate in ipairs(candidates) do
        if not header.Parent then return end
        local image, label = candidate[1], candidate[2]
        header.Image = image
        local fetchOk, statusName
        local finished = runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ header }, function(_, status)
                fetchOk = (status == Enum.AssetFetchStatus.Success)
                statusName = status and status.Name or "unknown"
            end)
        end)
        if fetchOk ~= false then
            local startedAt = os.clock()
            while not header.IsLoaded and os.clock() - startedAt < 3 do task.wait(0.1) end
        end
        if header.IsLoaded then
            fallback.Visible = false
            header.ImageTransparency = 0
            setHeaderStatus("Header: geladen (" .. label .. ")", false)
            print("[UI-Menu] Kopfstück geladen (" .. label .. ")")
            return
        end
        lastReason = (not finished) and "timeout" or (fetchOk == false and ("Roblox " .. tostring(statusName)) or "geholt, nicht angezeigt")
        print("[UI-Menu] Versuch '" .. label .. "' fehlgeschlagen: " .. lastReason)
    end
    header.Image = ""
    fallback.Visible = true
    setHeaderStatus("Header: Fehler (" .. lastReason .. ")", true)
    print("[UI-Menu] Kopfstück nicht ladbar: " .. HEADER_ID .. " - ID-Typ/Moderation prüfen. Text-Titel bleibt.")
end

-- Fenster-Buttons oben rechts
local function winButton(name, text, x, color, onClick)
    local holder = new("Frame", { Name = name .. "Base", BackgroundColor3 = TAB, ClipsDescendants = true, ZIndex = 29,
        Size = UDim2.fromOffset(34, 26), Position = UDim2.fromOffset(x, 8) }, win)
    round(holder, 8); outline(holder, color, 2, 0)
    local b = new("TextButton", { Name = name, Text = text, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT,
        BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 31, Size = UDim2.new(1, 0, 1, 0) }, holder)
    pressFx(b, holder, color)
    b.Activated:Connect(onClick)
end
local minimised = false
winButton("Minimize", "-", W - 3 * 40 - 4, VIOLET, function()
    minimised = not minimised
    if minimised then
        body.Visible = false
        tween(win, 0.35, { Size = UDim2.fromOffset(W, 44) })
    else
        tween(win, 0.4, { Size = UDim2.fromOffset(W, H) }, Enum.EasingStyle.Back)
        task.delay(0.15, function() body.Visible = true end)
    end
end)
winButton("Maximize", "[]", W - 2 * 40 - 4, VIOLET, function() end)
winButton("Close", "X", W - 1 * 40 - 4, MAGENTA, function()
    tween(winScale, 0.25, { Scale = baseScale * 0.8 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.delay(0.28, function() gui:Destroy() end)
end)

-- ── Layout: Tabs links, Inhalt rechts, Status/Discord unten ──
local TAB_X, TAB_Y, TAB_W, TAB_H, TAB_STEP = 14, 54, 136, 36, 40
local CONTENT_X, CONTENT_Y, CONTENT_W, CONTENT_H = 162, 54, 384, 232
local TABS = {
    { "Redeem", GREEN }, { "Farm", CYAN }, { "Tools", Color3.fromRGB(167, 120, 255) },
    { "Logs", MAGENTA }, { "Test", CYAN }, { "Info", GREEN },
}

local contentFrame = new("Frame", {
    Name = "Content", Position = UDim2.fromOffset(CONTENT_X, CONTENT_Y), Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
    BackgroundColor3 = Color3.fromRGB(6, 5, 18), BackgroundTransparency = GLASS, ClipsDescendants = true, ZIndex = 3,
}, body)
round(contentFrame, 12)
local contentStroke = outline(contentFrame, GREEN, 2, 0.1)

local selector = new("Frame", { Name = "Selector", Position = UDim2.fromOffset(TAB_X, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, body)
round(selector, 10)
gradient(selector, VIOLET, MAGENTA, 0, CYAN)
outline(selector, Color3.new(1, 1, 1), 1.5, 0.35)

local pages, tabLabels, current = {}, {}, 0
local function fadeIn(page)
    page.Position = UDim2.fromOffset(28, 0)
    tween(page, 0.38, { Position = UDim2.fromOffset(0, 0) })
    for _, d in ipairs(page:GetDescendants()) do
        if d.ClassName == "TextLabel" then
            local target = d.TextTransparency
            d.TextTransparency = 1
            tween(d, 0.4, { TextTransparency = target }, Enum.EasingStyle.Quad)
        end
    end
end
local function selectTab(index)
    if index == current then return end
    current = index
    tween(selector, 0.38, { Position = UDim2.fromOffset(TAB_X, TAB_Y + (index - 1) * TAB_STEP) }, Enum.EasingStyle.Back)
    tween(contentStroke, 0.3, { Color = TABS[index][2] })
    for i, l in ipairs(tabLabels) do
        tween(l, 0.25, { TextColor3 = (i == index) and TEXT or Color3.fromRGB(190, 190, 225) })
    end
    for i, p in ipairs(pages) do p.Visible = (i == index) end
    fadeIn(pages[index])
end

-- Bausteine für die Seiten
local function pageHeader(page, name, accent, subtitle)
    label(page, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 26), Font = Enum.Font.GothamBlack,
        TextSize = 21, TextColor3 = accent, Text = name })
    local line = new("Frame", { Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 2),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 }, page)
    gradient(line, accent, VIOLET, 0)
    label(page, { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 18), TextSize = 12, TextColor3 = DIM, Text = subtitle })
end
local function card(page, y, h)
    local c = new("Frame", { Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, h), BackgroundColor3 = CARD,
        BackgroundTransparency = GLASS, ZIndex = 5 }, page)
    round(c, 10); outline(c, Color3.new(1, 1, 1), 1, 0.85)
    return c
end
local function toggleRow(page, y, text, accent)
    local c = card(page, y, 34)
    label(c, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -80, 1, 0), TextSize = 14, Text = text })
    local track = new("TextButton", { Name = "Toggle_" .. text, Text = "", AutoButtonColor = false, Position = UDim2.new(1, -54, 0.5, -11),
        Size = UDim2.fromOffset(42, 22), BackgroundColor3 = Color3.fromRGB(45, 40, 80), ZIndex = 7 }, c)
    round(track, 11)
    local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = TEXT, ZIndex = 8 }, track)
    round(knob, 8)
    local on = false
    track.Activated:Connect(function()
        on = not on
        tween(knob, 0.22, { Position = UDim2.fromOffset(on and 23 or 3, 3) }, Enum.EasingStyle.Back)
        tween(track, 0.2, { BackgroundColor3 = on and accent or Color3.fromRGB(45, 40, 80) }, Enum.EasingStyle.Quad)
    end)
end
local function demoNote(page)
    label(page, { Position = UDim2.fromOffset(14, CONTENT_H - 24), Size = UDim2.new(1, -28, 0, 16), TextSize = 10,
        TextColor3 = Color3.fromRGB(120, 124, 160), Text = "Design-Vorschau – noch nicht mit den Funktionen verbunden" })
end

local builders = {}
builders.Redeem = function(page, accent)
    pageHeader(page, "Redeem", accent, "Code eingeben und einlösen")
    local c = card(page, 74, 54)
    local box = new("TextBox", { Name = "CodeBox", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -124, 0, 34),
        BackgroundColor3 = Color3.fromRGB(9, 10, 30), Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = TEXT,
        PlaceholderText = "Code eingeben…", PlaceholderColor3 = Color3.fromRGB(120, 124, 160), Text = "",
        ClearTextOnFocus = false, ZIndex = 7 }, c)
    round(box, 8); outline(box, accent, 1.5, 0.5)
    gradButton(c, "RedeemGo", "Redeem", CONTENT_W - 28 - 104, 10, 94, 34, VIOLET, MAGENTA)
    local r = card(page, 138, 44)
    label(r, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), TextSize = 12, TextColor3 = DIM, Text = "Ergebnis erscheint hier." })
    demoNote(page)
end
builders.Farm = function(page, accent)
    pageHeader(page, "Farm", accent, "Automatische Funktionen")
    toggleRow(page, 74, "Auto Farm", accent)
    toggleRow(page, 116, "Auto Collect", accent)
    toggleRow(page, 158, "Auto Rebirth", accent)
    demoNote(page)
end
builders.Tools = function(page, accent)
    pageHeader(page, "Tools", accent, "Werkzeuge")
    local bw = (CONTENT_W - 28 - 10) / 2
    gradButton(page, "Tool1", "Tool 1", 14, 76, bw, 44, VIOLET, MAGENTA)
    gradButton(page, "Tool2", "Tool 2", 24 + bw, 76, bw, 44, Color3.fromRGB(0, 120, 200), CYAN)
    gradButton(page, "Tool3", "Tool 3", 14, 130, bw, 44, Color3.fromRGB(0, 140, 90), GREEN)
    gradButton(page, "Tool4", "Tool 4", 24 + bw, 130, bw, 44, MAGENTA, VIOLET)
    demoNote(page)
end
builders.Logs = function(page, accent)
    pageHeader(page, "Logs", accent, "Ereignisse")
    local scroll = new("ScrollingFrame", { Name = "LogList", Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 134),
        BackgroundColor3 = Color3.fromRGB(5, 5, 14), BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.fromOffset(0, 8 * 22 + 8), ZIndex = 5 }, page)
    round(scroll, 8)
    local lines = { { "PHANTIX UI geladen.", GREEN }, { "Kopfstück: ok", CYAN }, { "Status: Ready", GREEN },
        { "Beispielzeile 4", DIM }, { "Beispielzeile 5", DIM }, { "Beispielzeile 6", DIM }, { "Beispielzeile 7", DIM }, { "Beispielzeile 8", DIM } }
    for i, l in ipairs(lines) do
        label(scroll, { Position = UDim2.fromOffset(8, 4 + (i - 1) * 22), Size = UDim2.new(1, -16, 0, 20), TextSize = 12,
            Font = Enum.Font.Code, TextColor3 = l[2], Text = "> " .. l[1] })
    end
    demoNote(page)
end
builders.Test = function(page, accent)
    pageHeader(page, "Test", accent, "Funktionstest")
    local result
    local c = card(page, 74, 44)
    result = label(c, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -140, 1, 0), TextSize = 12, TextColor3 = DIM, Text = "Noch nicht gestartet." })
    gradButton(c, "TestGo", "Test starten", CONTENT_W - 28 - 114, 6, 104, 32, Color3.fromRGB(0, 120, 200), CYAN, function()
        result.Text = "Test ok (Vorschau)."; result.TextColor3 = GREEN
    end)
    demoNote(page)
end
builders.Info = function(page, accent)
    pageHeader(page, "Info", accent, "Über PHANTIX")
    local c = card(page, 74, 96)
    local rows = { { "Version", "UI-Vorschau" }, { "Discord", "discord.gg/R6mhzMSZC" }, { "Status", "Ready" } }
    for i, r in ipairs(rows) do
        label(c, { Position = UDim2.fromOffset(12, 8 + (i - 1) * 28), Size = UDim2.fromOffset(90, 22), TextSize = 12, TextColor3 = DIM, Text = r[1] })
        label(c, { Position = UDim2.fromOffset(104, 8 + (i - 1) * 28), Size = UDim2.new(1, -116, 0, 22), TextSize = 13, Font = Enum.Font.GothamBold, Text = r[2] })
    end
    demoNote(page)
end

for i, info in ipairs(TABS) do
    local name, accent = info[1], info[2]
    local y = TAB_Y + (i - 1) * TAB_STEP
    local base = new("Frame", { Name = "TabBase_" .. name, Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H),
        BackgroundColor3 = TAB, BackgroundTransparency = GLASS, ClipsDescendants = true, ZIndex = 3 }, body)
    round(base, 10); outline(base, accent, 1.5, 0.6)
    local pip = new("Frame", { Position = UDim2.fromOffset(11, TAB_H / 2 - 4), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = accent, ZIndex = 5 }, base)
    round(pip, 4)
    local b = new("TextButton", { Name = "Tab_" .. name, Text = name, Font = Enum.Font.GothamBold, TextSize = 16,
        TextColor3 = Color3.fromRGB(190, 190, 225), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 7,
        Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H) }, body)
    tabLabels[i] = b
    pressFx(b, base, accent)
    b.Activated:Connect(function() selectTab(i) end)
    local page = new("Frame", { Name = "Page_" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, contentFrame)
    builders[name](page, accent)
    pages[i] = page
end
current = 1
pages[1].Visible = true
tabLabels[1].TextColor3 = TEXT
contentStroke.Color = TABS[1][2]
fadeIn(pages[1])

-- Info-Kachel unter den Tabs
local tag = new("Frame", { Name = "Tag", Position = UDim2.fromOffset(TAB_X, 298), Size = UDim2.fromOffset(TAB_W, 44),
    BackgroundColor3 = CARD, BackgroundTransparency = GLASS, ZIndex = 3 }, body)
round(tag, 10); outline(tag, VIOLET, 1.5, 0.3)
label(tag, { Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center,
    Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = PURPLE, Text = "PHANTIX" })
label(tag, { Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center,
    TextSize = 10, TextColor3 = DIM, Text = "Nebula Luxe" })

-- Status + Discord unten
local function bottomBox(name, x, w, color)
    local f = new("Frame", { Name = name, Position = UDim2.fromOffset(x, 298), Size = UDim2.fromOffset(w, 44),
        BackgroundColor3 = Color3.fromRGB(12, 11, 32), BackgroundTransparency = GLASS, ZIndex = 3 }, body)
    round(f, 10); outline(f, color, 2, 0.1)
    return f
end
local status = bottomBox("Status", CONTENT_X, 188, GREEN)
local dot = new("Frame", { Position = UDim2.fromOffset(12, 17), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = GREEN, ZIndex = 4 }, status)
round(dot, 5)
TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 }):Play()
local statusLabel = label(status, { Name = "StatusText", Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0),
    Font = Enum.Font.GothamBold, TextSize = 12, TextWrapped = true, RichText = true, ZIndex = 4,
    Text = 'Status: <font color="rgb(1,241,86)">Ready</font>' })

local discord = bottomBox("Discord", CONTENT_X + 188 + 8, CONTENT_W - 188 - 8, MAGENTA)
label(discord, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -62, 1, 0), TextSize = 11, TextColor3 = Color3.fromRGB(225, 225, 240),
    TextWrapped = true, ZIndex = 4, Text = "Discord: discord.gg/R6mhzMSZC" })
local copyBase = new("Frame", { Name = "CopyBase", BackgroundColor3 = TAB, ClipsDescendants = true, Position = UDim2.new(1, -50, 0, 8),
    Size = UDim2.fromOffset(42, 28), ZIndex = 4 }, discord)
round(copyBase, 8); outline(copyBase, MAGENTA, 2, 0)
local copy = new("TextButton", { Name = "CopyDiscord", Text = "Copy", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
    BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 7 }, copyBase)
pressFx(copy, copyBase, MAGENTA)
copy.Activated:Connect(function()
    local ok = pcall(function() setclipboard("https://discord.gg/R6mhzMSZC") end)
    copy.Text = ok and "OK" or "--"
    task.delay(1.2, function() if copy.Parent then copy.Text = "Copy" end end)
end)

-- Galaxy-Hintergrund laden (gleicher Ablauf wie loadBackgroundImage in der Main-Datei)
local function loadGalaxy()
    if not galaxyImage then return end
    local assetNumber = tostring(GALAXY_ASSET_ID):match("%d+")
    if not assetNumber then return end
    local candidates = {}
    local objects
    runWithTimeout(8, function() objects = game:GetObjects("rbxassetid://" .. assetNumber) end)
    if type(objects) == "table" then
        for _, object in ipairs(objects) do
            local ok, texture = pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then return object.Texture end
                return nil
            end)
            if ok and type(texture) == "string" and texture ~= "" then table.insert(candidates, { texture, "decal image" }) end
            pcall(function() object:Destroy() end)
        end
    end
    table.insert(candidates, { GALAXY_ASSET_ID, "rbxassetid" })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url" })
    for _, candidate in ipairs(candidates) do
        if not galaxyImage.Parent then return end
        galaxyImage.Image = candidate[1]
        local fetchOk
        runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ galaxyImage }, function(_, status) fetchOk = (status == Enum.AssetFetchStatus.Success) end)
        end)
        if fetchOk == true or galaxyImage.IsLoaded then
            print("[UI-Menu] Galaxy-Hintergrund geladen (" .. candidate[2] .. ")")
            return
        end
    end
    galaxyImage.Image = ""
    print("[UI-Menu] Galaxy-Hintergrund nicht ladbar - Nebula-Farben bleiben.")
end

-- Ziehen: am Kopfbereich (Kopfstück-Zone), funktioniert mit Maus und Touch
local dragZone = new("Frame", {
    Name = "DragZone", BackgroundTransparency = 1, ZIndex = 15,
    Position = UDim2.fromOffset(60, -HEADER_H + 34), Size = UDim2.fromOffset(W - 60 - 130, HEADER_H),
}, win)
local dragging, startPos, startInput = false, nil, nil
dragZone.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; startPos = win.Position; startInput = input.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - startInput
        win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
setHeaderStatus = function(text, bad)
    statusLabel.Text = 'Status: <font color="' .. (bad and "rgb(255,70,90)" or "rgb(1,241,86)") .. '">' .. text .. '</font>'
    dot.BackgroundColor3 = bad and Color3.fromRGB(255, 70, 90) or GREEN
end
task.spawn(loadHeader)
if USE_GALAXY then task.spawn(loadGalaxy) end
print("[UI-Menu] geladen, Kopfstück-ID " .. HEADER_ID)
