-- PHANTIX UI-Menü v3 (eigenständig, NICHT die Main-Datei): rundes Glas-Menü + Bild-Kopfstück oben
-- USE_GALAXY = true  -> Hintergrund wie in der Main-Datei (Galaxy-Bild + Nebula-Farbwolken)
-- USE_GALAXY = false -> ohne Bild-Hintergrund (nur dunkler Verlauf)
local USE_GALAXY = true
local HEADER_ID = "rbxassetid://132075514003531"        -- Kopfstück (Zacken + Logo + Krone)
local GALAXY_ASSET_ID = "rbxassetid://90923178598005"   -- Main-Hintergrund (bleibt unverändert)
local INNER_ASSET_ID = "rbxassetid://88418350516296"    -- Innenseite des Menüs (schwarz-weiß, wird eingefärbt)

-- Durchsichtigkeit (0 = fest, 1 = unsichtbar). Hier kannst du alles feinjustieren.
local BG_TRANSPARENCY = 0.30             -- Fensterhintergrund: Spiel scheint durch
local GALAXY_IMAGE_TRANSPARENCY = 0.25   -- Galaxy-Bild im Fenster
local CONTENT_GLASS = 0.62               -- Innenfläche rechts (hinter dem Inner-Bild)
local INNER_IMAGE_TRANSPARENCY = 0.42    -- Inner-Bild (88418350516296)
local INNER_WASH = 0.62                  -- dunkler Schleier über dem Inner-Bild (Lesbarkeit)
local GLASS = USE_GALAXY and 0.55 or 0.1 -- Karten, Tabs, Pillen

local HEADER_RATIO = 232 / 1575                    -- Höhe/Breite des PNG
local W, H = 560, 380                              -- Menügröße in Pixel
local HEADER_W = 600
local HEADER_H = math.floor(HEADER_W * HEADER_RATIO + 0.5)
local R_WIN, R_PANEL, R_CARD = 34, 24, 16          -- Rundungen: Fenster, Innenfläche, Karten
local PILL = 999                                   -- volle Rundung (Pille / Kreis)

local VIOLET  = Color3.fromRGB(104, 1, 236)
local PURPLE  = Color3.fromRGB(168, 85, 247)
local MAGENTA = Color3.fromRGB(219, 7, 249)
local CYAN    = Color3.fromRGB(2, 244, 239)
local GREEN   = Color3.fromRGB(1, 241, 86)
local WHITE   = Color3.new(1, 1, 1)
local RED     = Color3.fromRGB(255, 110, 130)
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

-- ── Schrift: Montserrat (modern, klar). Fällt auf Gotham zurück, falls FontFace fehlt ──
local FONT_FAMILY = "rbxasset://fonts/families/Montserrat.json"
local WEIGHTS = {
    Regular  = { Enum.FontWeight.Regular,  Enum.Font.Gotham },
    Medium   = { Enum.FontWeight.Medium,   Enum.Font.GothamMedium },
    SemiBold = { Enum.FontWeight.SemiBold, Enum.Font.GothamBold },
    Bold     = { Enum.FontWeight.Bold,     Enum.Font.GothamBold },
}
local function applyFont(o, weight)
    local w = WEIGHTS[weight] or WEIGHTS.Medium
    local ok = pcall(function() o.FontFace = Font.new(FONT_FAMILY, w[1]) end)
    if not ok then pcall(function() o.Font = w[2] end) end
end

local function new(class, props, par)
    local o = Instance.new(class)
    local weight
    for k, v in pairs(props or {}) do
        if k == "Weight" then weight = v else o[k] = v end
    end
    if weight then applyFont(o, weight) end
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
    local d = { BackgroundTransparency = 1, Weight = "Medium", TextSize = 13, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }
    for k, v in pairs(props) do d[k] = v end
    return new("TextLabel", d, par)
end
-- CanvasGroup mit runden Ecken: klippt Ripple/Glanz sauber an der Rundung und lässt sich als Ganzes einblenden
local function clipBox(par, props, radius)
    local d = { BackgroundColor3 = WHITE, BorderSizePixel = 0, GroupTransparency = 0 }
    for k, v in pairs(props) do d[k] = v end
    local g = new("CanvasGroup", d, par)
    round(g, radius)
    return g
end

local gui = new("ScreenGui", { Name = "PhantixUIMenu", ResetOnSpawn = false, IgnoreGuiInset = true }, parent)
local conns = {}
gui.Destroying:Connect(function() for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end end)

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
winScale.Scale = baseScale * 0.88
tween(winScale, 0.65, { Scale = baseScale }, Enum.EasingStyle.Back)

-- ── Hintergrund: durchsichtiger Verlauf (+ Nebula-Wolken und Galaxy-Bild), ruhig, ohne Dauer-Animation ──
local bg = new("CanvasGroup", {
    Name = "Background", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    ZIndex = 1, GroupTransparency = 0,
}, win)
round(bg, R_WIN)
local bgFill = new("Frame", { Name = "BgFill", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE,
    BackgroundTransparency = BG_TRANSPARENCY, BorderSizePixel = 0, ZIndex = 1 }, bg)
gradient(bgFill, Color3.fromRGB(22, 9, 53), Color3.fromRGB(7, 6, 25), 135, Color3.fromRGB(4, 22, 39))
local galaxyImage
if USE_GALAXY then
    local function blob(name, color, size, pos, tr)
        local f = new("Frame", { Name = name, Size = size, Position = pos, BackgroundColor3 = color,
            BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = 1 }, bg)
        round(f, 200)
        return f
    end
    blob("NebulaPurple", PURPLE, UDim2.new(0.9, 0, 0.7, 0), UDim2.new(-0.25, 0, -0.15, 0), 0.84)
    blob("NebulaEmerald", Color3.fromRGB(0, 225, 158), UDim2.new(0.7, 0, 0.6, 0), UDim2.new(0.55, 0, 0.55, 0), 0.9)
    blob("NebulaCyan", Color3.fromRGB(42, 211, 255), UDim2.new(0.6, 0, 0.5, 0), UDim2.new(0.55, 0, -0.2, 0), 0.9)
    blob("NebulaMagenta", Color3.fromRGB(239, 72, 190), UDim2.new(0.6, 0, 0.5, 0), UDim2.new(-0.2, 0, 0.6, 0), 0.9)
    galaxyImage = new("ImageLabel", {
        Name = "GalaxyImage", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "",
        ImageTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 2,
    }, bg)
    new("Frame", { Name = "ReadabilityOverlay", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(7, 6, 25),
        BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 3 }, bg)
end

-- Rand mit festem Farbverlauf (keine Dauer-Drehung mehr)
local border = outline(win, WHITE, 2, 0.05)
round(win, R_WIN)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(0.35, MAGENTA),
        ColorSequenceKeypoint.new(0.7, CYAN), ColorSequenceKeypoint.new(1, GREEN),
    }), Rotation = 35,
}, border)

-- ── Touch-/Klick-Animation ──────────────────────────────────────────────
-- Weiche Welle ab Berührungspunkt (an der Rundung des Elements geklippt)
local function ripple(host, input, color)
    pcall(function()
        local sc = winScale.Scale
        local rx = (input.Position.X - host.AbsolutePosition.X) / sc
        local ry = (input.Position.Y - host.AbsolutePosition.Y) / sc
        local big = math.max(host.AbsoluteSize.X, host.AbsoluteSize.Y) / sc * 2.6
        local r = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry), Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = color, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6,
        }, host)
        round(r, PILL)
        tween(r, 0.75, { Size = UDim2.fromOffset(big, big), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint)
        task.delay(0.8, function() pcall(function() r:Destroy() end) end)
    end)
end
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
-- Drücken: einfedern + Aufleuchten + Welle. Loslassen: federnd zurück. Tippen: Glanzstreifen läuft drüber.
-- Maus: sanftes Anheben beim Darüberfahren. target muss ein CanvasGroup sein.
local function pressFx(button, target, color, opts)
    opts = opts or {}
    local sc = new("UIScale", { Scale = 1 }, target)
    local strokeObj = target:FindFirstChildOfClass("UIStroke")
    local baseThick, baseTr = 2, 0
    if strokeObj then baseThick, baseTr = strokeObj.Thickness, strokeObj.Transparency end
    local film = new("Frame", { Name = "PressFilm", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6 }, target)
    local shine = new("Frame", { Name = "Shine", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE,
        BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 7 }, target)
    local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.78),
        NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, shine)
    local pressing = false
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            pressing = true
            tween(sc, 0.12, { Scale = opts.pressScale or 0.94 }, Enum.EasingStyle.Quad)
            tween(film, 0.12, { BackgroundTransparency = 0.87 }, Enum.EasingStyle.Quad)
            if strokeObj then tween(strokeObj, 0.12, { Thickness = baseThick + 1.5, Transparency = 0 }, Enum.EasingStyle.Quad) end
            ripple(target, input, color or WHITE)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement and not pressing then
            tween(sc, 0.22, { Scale = 1.035 })
            if strokeObj then tween(strokeObj, 0.22, { Transparency = math.max(0, baseTr - 0.3) }) end
        end
    end)
    button.InputEnded:Connect(function(input)
        if isPress(input) then
            if not pressing then return end
            pressing = false
            tween(sc, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
            tween(film, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
            if strokeObj then tween(strokeObj, 0.45, { Thickness = baseThick, Transparency = baseTr }) end
        elseif input.UserInputType == Enum.UserInputType.MouseMovement and not pressing then
            tween(sc, 0.25, { Scale = 1 })
            if strokeObj then tween(strokeObj, 0.25, { Transparency = baseTr }) end
        end
    end)
    button.Activated:Connect(function()
        shineG.Offset = Vector2.new(-1, 0)
        tween(shineG, 0.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    end)
    return sc
end

-- Globaler Tipp-Effekt im Fenster: ein weicher Ring plus Lichtpunkt (bewusst dezent, keine Funken/Spur)
local fxLayer = new("Frame", { Name = "TouchFx", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 45 }, win)
local PALETTE = { VIOLET, MAGENTA, CYAN, GREEN, PURPLE }
local colorStep = 0
local function winLocal(input)
    local sc = winScale.Scale
    return (input.Position.X - win.AbsolutePosition.X) / sc, (input.Position.Y - win.AbsolutePosition.Y) / sc
end
local function inWindow(x, y) return x >= 0 and y >= 0 and x <= W and y <= H end
local function fxCircle(x, y, size, color, ring)
    local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = color, BackgroundTransparency = ring and 1 or 0.35, BorderSizePixel = 0, ZIndex = 45 }, fxLayer)
    round(f, PILL)
    if ring then outline(f, color, 2, 0.15) end
    return f
end
local function tapEffect(x, y)
    local color = PALETTE[(colorStep % #PALETTE) + 1]; colorStep = colorStep + 1
    local ring = fxCircle(x, y, 10, color, true)
    tween(ring, 0.6, { Size = UDim2.fromOffset(64, 64) }, Enum.EasingStyle.Quint)
    tween(ring:FindFirstChildOfClass("UIStroke"), 0.6, { Transparency = 1, Thickness = 0.5 }, Enum.EasingStyle.Quad)
    local core = fxCircle(x, y, 14, WHITE, false)
    tween(core, 0.4, { Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
    task.delay(0.65, function() pcall(function() ring:Destroy() end); pcall(function() core:Destroy() end) end)
end
conns[#conns + 1] = UIS.InputBegan:Connect(function(input)
    if isPress(input) then
        local x, y = winLocal(input)
        if inWindow(x, y) then pcall(tapEffect, x, y) end
    end
end)

-- ── Animations-Helfer ───────────────────────────────────────────────────
local homePos = {}
local function home(o)
    if not homePos[o] then homePos[o] = o.Position end
    return homePos[o]
end
-- Element gleitet von (dx, dy) an seinen Platz; CanvasGroups blenden dabei ein
local function slideIn(obj, dx, dy, delay, dur)
    local h = home(obj)
    local isGroup = obj:IsA("CanvasGroup")
    obj.Position = h + UDim2.fromOffset(dx, dy)
    if isGroup then obj.GroupTransparency = 1 end
    task.delay(delay, function()
        if not obj.Parent then return end
        local goal = { Position = h }
        if isGroup then goal.GroupTransparency = 0 end
        tween(obj, dur or 0.55, goal, Enum.EasingStyle.Quint)
    end)
end
-- Text blendet mit kleinem Hüpfer ein
local function popText(lbl, text, color)
    local h = home(lbl)
    if text then lbl.Text = text end
    if color then lbl.TextColor3 = color end
    lbl.TextTransparency = 1
    lbl.Position = h + UDim2.fromOffset(0, 7)
    tween(lbl, 0.4, { TextTransparency = 0, Position = h }, Enum.EasingStyle.Back)
end
local function shake(obj)
    local h = home(obj)
    local steps = { 7, -7, 5, -5, 2, 0 }
    for i, dx in ipairs(steps) do
        task.delay((i - 1) * 0.05, function()
            if obj.Parent then tween(obj, 0.05, { Position = h + UDim2.fromOffset(dx, 0) }, Enum.EasingStyle.Quad) end
        end)
    end
end

-- Fertiger runder Button mit Verlauf (CanvasGroup klippt Welle/Glanz an der Rundung, Text-Button liegt darüber)
local function gradButton(par, name, text, x, y, w, h, c0, c1, onClick)
    local base = clipBox(par, { Name = name .. "Base", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, ZIndex = 5 }, PILL)
    local fill = new("Frame", { Name = "Fill", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, base)
    gradient(fill, c0, c1, 20)
    outline(base, WHITE, 1, 0.7)
    local b = new("TextButton", { Name = name, Text = text, Weight = "Bold", TextSize = 13, TextColor3 = TEXT,
        BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 8 }, base)
    pressFx(b, base, WHITE)
    b.Activated:Connect(function() if onClick then onClick(b) end end)
    return b, base
end

local body = new("Frame", { Name = "Body", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, win)

-- Kopfstück: ragt über den oberen Rand wie der Titel in der Main-Datei (unverändert)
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
    Weight = "Bold", TextSize = 24, TextColor3 = MAGENTA, Text = "PHANTIX", ZIndex = 21,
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

-- Fenster-Buttons oben rechts: runde Kreise
local function winButton(name, text, x, color, onClick)
    local holder = clipBox(win, { Name = name .. "Base", BackgroundColor3 = TAB, BackgroundTransparency = 0.15, ZIndex = 29,
        Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(x, 12) }, PILL)
    outline(holder, color, 2, 0)
    local b = new("TextButton", { Name = name, Text = text, Weight = "Bold", TextSize = 14, TextColor3 = TEXT,
        BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 31, Size = UDim2.new(1, 0, 1, 0) }, holder)
    pressFx(b, holder, color, { pressScale = 0.86 })
    b.Activated:Connect(onClick)
    return holder
end
local minimised = false
local btnMin = winButton("Minimize", "-", W - 3 * 34 - 14, VIOLET, function()
    minimised = not minimised
    if minimised then
        body.Visible = false
        tween(win, 0.4, { Size = UDim2.fromOffset(W, 52) }, Enum.EasingStyle.Quint)
    else
        tween(win, 0.5, { Size = UDim2.fromOffset(W, H) }, Enum.EasingStyle.Back)
        task.delay(0.18, function() body.Visible = true end)
    end
end)
local btnMax = winButton("Maximize", "+", W - 2 * 34 - 14, VIOLET, function() end)
local btnClose = winButton("Close", "X", W - 1 * 34 - 14, MAGENTA, function()
    tween(winScale, 0.3, { Scale = baseScale * 0.8 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    task.delay(0.32, function() gui:Destroy() end)
end)

-- ── Layout: Tabs links, Inhalt rechts, Status/Discord als Pillen unten ──
local TAB_X, TAB_Y, TAB_W, TAB_H, TAB_STEP = 18, 54, 132, 36, 40
local CONTENT_X, CONTENT_Y, CONTENT_W, CONTENT_H = 162, 54, 380, 236
local BOTTOM_Y = 306
local TABS = {
    { "Redeem", GREEN }, { "Farm", CYAN }, { "Tools", Color3.fromRGB(167, 120, 255) },
    { "Logs", MAGENTA }, { "Test", CYAN }, { "Info", GREEN },
}

-- Innenfläche: Glas + Inner-Bild (schwarz-weiß, mit Verlauf in die Galaxy-Farben eingefärbt)
local contentFrame = clipBox(body, {
    Name = "Content", Position = UDim2.fromOffset(CONTENT_X, CONTENT_Y), Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
    BackgroundColor3 = Color3.fromRGB(6, 5, 18), BackgroundTransparency = CONTENT_GLASS, ZIndex = 3,
}, R_PANEL)
local contentStroke = outline(contentFrame, GREEN, 2, 0.1)
local innerImage = new("ImageLabel", {
    Name = "InnerImage", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "", ImageTransparency = 1,
    ImageColor3 = WHITE, ScaleType = Enum.ScaleType.Crop, ZIndex = 1,
}, contentFrame)
gradient(innerImage, Color3.fromRGB(190, 140, 255), Color3.fromRGB(70, 190, 255), 35, Color3.fromRGB(239, 90, 200))
new("Frame", { Name = "InnerWash", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(7, 6, 25),
    BackgroundTransparency = INNER_WASH, BorderSizePixel = 0, ZIndex = 2 }, contentFrame)

-- Auswahl-Pille hinter den Tabs (gleitet mit Überschwinger)
local selector = clipBox(body, { Name = "Selector", Position = UDim2.fromOffset(TAB_X, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
    BackgroundTransparency = 1, ZIndex = 3 }, PILL)
local selFill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, selector)
gradient(selFill, VIOLET, MAGENTA, 0, CYAN)
outline(selector, WHITE, 1.5, 0.35)

local pages, tabLabels, tabBases, tabPips, current = {}, {}, {}, {}, 0
local pageToken = {}
-- Seiteninhalt baut sich gestaffelt auf: jede Karte gleitet kurz hoch und blendet ein
local function animatePage(page)
    pageToken[page] = (pageToken[page] or 0) + 1
    local token = pageToken[page]
    local order = 0
    local function alive() return page.Parent and pageToken[page] == token end
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") then
            order = order + 1
            local delay = (order - 1) * 0.055
            local h = home(child)
            child.Position = h + UDim2.fromOffset(0, 16)
            if child:IsA("CanvasGroup") then
                child.GroupTransparency = 1
                task.delay(delay, function()
                    if alive() then tween(child, 0.5, { Position = h, GroupTransparency = 0 }) end
                end)
            elseif child:IsA("TextLabel") then
                local tr = child.TextTransparency
                child.TextTransparency = 1
                task.delay(delay, function()
                    if alive() then tween(child, 0.5, { Position = h, TextTransparency = tr }) end
                end)
            elseif child:IsA("ScrollingFrame") then
                local tr = child.BackgroundTransparency
                child.BackgroundTransparency = 1
                task.delay(delay, function()
                    if alive() then tween(child, 0.5, { Position = h, BackgroundTransparency = tr }) end
                end)
                for j, line in ipairs(child:GetChildren()) do
                    if line:IsA("TextLabel") then
                        local lh = home(line)
                        local ltr = line.TextTransparency
                        line.TextTransparency = 1
                        line.Position = lh + UDim2.fromOffset(-14, 0)
                        task.delay(delay + 0.12 + j * 0.045, function()
                            if alive() then tween(line, 0.4, { Position = lh, TextTransparency = ltr }) end
                        end)
                    end
                end
            else
                local tr = child.BackgroundTransparency
                child.BackgroundTransparency = 1
                task.delay(delay, function()
                    if alive() then tween(child, 0.5, { Position = h, BackgroundTransparency = tr }) end
                end)
            end
        end
    end
end
local function selectTab(index)
    if index == current then return end
    current = index
    tween(selector, 0.45, { Position = UDim2.fromOffset(TAB_X, TAB_Y + (index - 1) * TAB_STEP) }, Enum.EasingStyle.Back)
    tween(contentStroke, 0.35, { Color = TABS[index][2] })
    for i, l in ipairs(tabLabels) do
        tween(l, 0.25, { TextColor3 = (i == index) and TEXT or Color3.fromRGB(190, 190, 225) })
        tween(tabBases[i], 0.3, { BackgroundTransparency = (i == index) and 1 or GLASS }, Enum.EasingStyle.Quad)
        tween(tabPips[i], 0.35, { Size = (i == index) and UDim2.fromOffset(11, 11) or UDim2.fromOffset(8, 8) }, Enum.EasingStyle.Back)
    end
    for i, p in ipairs(pages) do p.Visible = (i == index) end
    animatePage(pages[index])
end

-- Bausteine für die Seiten
local function pageHeader(page, name, accent, subtitle)
    label(page, { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 0, 26), Weight = "Bold",
        TextSize = 20, TextColor3 = accent, Text = name })
    local line = new("Frame", { Position = UDim2.fromOffset(18, 40), Size = UDim2.new(1, -36, 0, 2),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 6 }, page)
    gradient(line, accent, VIOLET, 0)
    label(page, { Position = UDim2.fromOffset(18, 46), Size = UDim2.new(1, -36, 0, 18), TextSize = 11, TextColor3 = DIM, Text = subtitle })
end
local function card(page, y, h)
    local c = clipBox(page, { Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, h), BackgroundColor3 = CARD,
        BackgroundTransparency = GLASS, ZIndex = 5 }, R_CARD)
    outline(c, WHITE, 1, 0.85)
    return c
end
local OFF_COLOR = Color3.fromRGB(45, 40, 80)
local function toggleRow(page, y, text, accent)
    local c = card(page, y, 36)
    label(c, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -90, 1, 0), TextSize = 13, Weight = "SemiBold", Text = text })
    local track = new("TextButton", { Name = "Toggle_" .. text, Text = "", AutoButtonColor = false, Position = UDim2.new(1, -58, 0.5, -12),
        Size = UDim2.fromOffset(46, 24), BackgroundColor3 = OFF_COLOR, ZIndex = 7 }, c)
    round(track, PILL)
    local glow = outline(track, accent, 2, 1)
    local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TEXT, ZIndex = 8 }, track)
    round(knob, PILL)
    local on = false
    -- Beim Drücken dehnt sich der Knopf, beim Loslassen schnappt er mit Überschwinger auf die andere Seite
    track.InputBegan:Connect(function(input)
        if isPress(input) then tween(knob, 0.1, { Size = UDim2.fromOffset(26, 18), Position = UDim2.fromOffset(on and 17 or 3, 3) }, Enum.EasingStyle.Quad) end
    end)
    track.Activated:Connect(function()
        on = not on
        tween(knob, 0.4, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(on and 25 or 3, 3) }, Enum.EasingStyle.Back)
        tween(track, 0.25, { BackgroundColor3 = on and accent or OFF_COLOR }, Enum.EasingStyle.Quad)
        tween(glow, 0.3, { Transparency = on and 0.35 or 1 }, Enum.EasingStyle.Quad)
    end)
end
local function demoNote(page)
    label(page, { Position = UDim2.fromOffset(18, CONTENT_H - 24), Size = UDim2.new(1, -36, 0, 16), TextSize = 9,
        TextColor3 = Color3.fromRGB(150, 154, 190), Text = "Design-Vorschau – noch nicht mit den Funktionen verbunden" })
end

local builders = {}
builders.Redeem = function(page, accent)
    pageHeader(page, "Redeem", accent, "Code eingeben und einlösen")
    local c = card(page, 74, 56)
    local box = new("TextBox", { Name = "CodeBox", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -124, 0, 36),
        BackgroundColor3 = Color3.fromRGB(9, 10, 30), Weight = "Medium", TextSize = 13, TextColor3 = TEXT,
        PlaceholderText = "Code eingeben…", PlaceholderColor3 = Color3.fromRGB(130, 134, 170), Text = "",
        ClearTextOnFocus = false, ZIndex = 7 }, c)
    round(box, PILL)
    local boxStroke = outline(box, accent, 1.5, 0.5)
    box.Focused:Connect(function()
        tween(boxStroke, 0.25, { Thickness = 2.5, Transparency = 0 })
        tween(box, 0.25, { BackgroundColor3 = Color3.fromRGB(16, 17, 46) })
    end)
    box.FocusLost:Connect(function()
        tween(boxStroke, 0.3, { Thickness = 1.5, Transparency = 0.5, Color = accent })
        tween(box, 0.3, { BackgroundColor3 = Color3.fromRGB(9, 10, 30) })
    end)
    local r = card(page, 140, 46)
    local resultLabel = label(r, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0), TextSize = 12, TextColor3 = DIM,
        TextWrapped = true, Text = "Ergebnis erscheint hier." })
    gradButton(c, "RedeemGo", "Redeem", CONTENT_W - 36 - 106, 10, 98, 36, VIOLET, MAGENTA, function()
        local code = box.Text
        if (code:gsub("%s", "")) == "" then
            shake(box)
            boxStroke.Color = RED
            tween(boxStroke, 0.15, { Transparency = 0, Thickness = 2.5 })
            popText(resultLabel, "Bitte zuerst einen Code eingeben.", RED)
        else
            popText(resultLabel, "Code „" .. code .. "“ gesendet (Vorschau).", GREEN)
        end
    end)
    demoNote(page)
end
builders.Farm = function(page, accent)
    pageHeader(page, "Farm", accent, "Automatische Funktionen")
    toggleRow(page, 74, "Auto Farm", accent)
    toggleRow(page, 118, "Auto Collect", accent)
    toggleRow(page, 162, "Auto Rebirth", accent)
    demoNote(page)
end
builders.Tools = function(page, accent)
    pageHeader(page, "Tools", accent, "Werkzeuge")
    local bw = (CONTENT_W - 36 - 10) / 2
    local bh = 46
    local g1 = clipBox(page, { Name = "ToolRow1", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, 0)
    g1:Destroy()
    gradButton(page, "Tool1", "Tool 1", 18, 76, bw, bh, VIOLET, MAGENTA)
    gradButton(page, "Tool2", "Tool 2", 28 + bw, 76, bw, bh, Color3.fromRGB(0, 120, 200), CYAN)
    gradButton(page, "Tool3", "Tool 3", 18, 132, bw, bh, Color3.fromRGB(0, 140, 90), GREEN)
    gradButton(page, "Tool4", "Tool 4", 28 + bw, 132, bw, bh, MAGENTA, VIOLET)
    demoNote(page)
end
builders.Logs = function(page, accent)
    pageHeader(page, "Logs", accent, "Ereignisse")
    local scroll = new("ScrollingFrame", { Name = "LogList", Position = UDim2.fromOffset(18, 72), Size = UDim2.new(1, -36, 0, 136),
        BackgroundColor3 = Color3.fromRGB(5, 5, 14), BackgroundTransparency = 0.35, BorderSizePixel = 0, ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent, CanvasSize = UDim2.fromOffset(0, 8 * 22 + 8), ZIndex = 5 }, page)
    round(scroll, R_CARD)
    local lines = { { "PHANTIX UI geladen.", GREEN }, { "Kopfstück: ok", CYAN }, { "Status: Ready", GREEN },
        { "Beispielzeile 4", DIM }, { "Beispielzeile 5", DIM }, { "Beispielzeile 6", DIM }, { "Beispielzeile 7", DIM }, { "Beispielzeile 8", DIM } }
    for i, l in ipairs(lines) do
        label(scroll, { Position = UDim2.fromOffset(12, 4 + (i - 1) * 22), Size = UDim2.new(1, -24, 0, 20), TextSize = 12,
            Font = Enum.Font.RobotoMono, TextColor3 = l[2], Text = "> " .. l[1] })
    end
    demoNote(page)
end
builders.Test = function(page, accent)
    pageHeader(page, "Test", accent, "Funktionstest")
    local c = card(page, 74, 48)
    local result = label(c, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -150, 1, 0), TextSize = 12, TextColor3 = DIM, Text = "Noch nicht gestartet." })
    local busy = false
    gradButton(c, "TestGo", "Test starten", CONTENT_W - 36 - 122, 7, 114, 34, Color3.fromRGB(0, 120, 200), CYAN, function()
        if busy then return end
        busy = true
        task.spawn(function()
            for i = 1, 6 do
                if not result.Parent then return end
                result.TextColor3 = DIM
                result.Text = "Test läuft" .. string.rep(".", i % 4)
                task.wait(0.18)
            end
            if result.Parent then popText(result, "Test ok (Vorschau).", GREEN) end
            busy = false
        end)
    end)
    demoNote(page)
end
builders.Info = function(page, accent)
    pageHeader(page, "Info", accent, "Über PHANTIX")
    local c = card(page, 74, 100)
    local rows = { { "Version", "UI-Vorschau" }, { "Discord", "discord.gg/R6mhzMSZC" }, { "Status", "Ready" } }
    for i, r in ipairs(rows) do
        label(c, { Position = UDim2.fromOffset(16, 9 + (i - 1) * 28), Size = UDim2.fromOffset(80, 22), TextSize = 11, TextColor3 = DIM, Text = r[1] })
        label(c, { Position = UDim2.fromOffset(98, 9 + (i - 1) * 28), Size = UDim2.new(1, -112, 0, 22), TextSize = 12, Weight = "SemiBold", Text = r[2] })
    end
    demoNote(page)
end

for i, info in ipairs(TABS) do
    local name, accent = info[1], info[2]
    local y = TAB_Y + (i - 1) * TAB_STEP
    local base = clipBox(body, { Name = "TabBase_" .. name, Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H),
        BackgroundColor3 = TAB, BackgroundTransparency = GLASS, ZIndex = 4 }, PILL)
    outline(base, accent, 1.5, 0.6)
    local pip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20, TAB_H / 2), Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 5 }, base)
    round(pip, PILL)
    local b = new("TextButton", { Name = "Tab_" .. name, Text = name, Weight = "SemiBold", TextSize = 14,
        TextColor3 = Color3.fromRGB(190, 190, 225), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 7,
        Size = UDim2.new(1, 0, 1, 0) }, base)
    tabLabels[i], tabBases[i], tabPips[i] = b, base, pip
    pressFx(b, base, accent, { pressScale = 0.95 })
    b.Activated:Connect(function() selectTab(i) end)
    local page = new("Frame", { Name = "Page_" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, contentFrame)
    builders[name](page, accent)
    pages[i] = page
end
current = 1
pages[1].Visible = true
tabLabels[1].TextColor3 = TEXT
tabBases[1].BackgroundTransparency = 1
tabPips[1].Size = UDim2.fromOffset(11, 11)
contentStroke.Color = TABS[1][2]

-- Info-Pille unter den Tabs
local tag = clipBox(body, { Name = "Tag", Position = UDim2.fromOffset(TAB_X, BOTTOM_Y), Size = UDim2.fromOffset(TAB_W, 44),
    BackgroundColor3 = CARD, BackgroundTransparency = GLASS, ZIndex = 3 }, PILL)
outline(tag, VIOLET, 1.5, 0.3)
label(tag, { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center,
    Weight = "Bold", TextSize = 13, TextColor3 = PURPLE, Text = "PHANTIX" })
label(tag, { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center,
    TextSize = 9, TextColor3 = DIM, Text = "Nebula Luxe" })

-- Status + Discord unten als Pillen
local function bottomBox(name, x, w, color)
    local f = clipBox(body, { Name = name, Position = UDim2.fromOffset(x, BOTTOM_Y), Size = UDim2.fromOffset(w, 44),
        BackgroundColor3 = Color3.fromRGB(12, 11, 32), BackgroundTransparency = GLASS, ZIndex = 3 }, PILL)
    outline(f, color, 2, 0.1)
    return f
end
local status = bottomBox("Status", CONTENT_X, 188, GREEN)
local dot = new("Frame", { Position = UDim2.fromOffset(18, 17), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = GREEN, ZIndex = 4 }, status)
round(dot, PILL)
TweenService:Create(dot, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.65 }):Play()
local statusLabel = label(status, { Name = "StatusText", Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -46, 1, 0),
    Weight = "SemiBold", TextSize = 11, TextWrapped = true, RichText = true, ZIndex = 4,
    Text = 'Status: <font color="rgb(1,241,86)">Ready</font>' })

local discord = bottomBox("Discord", CONTENT_X + 188 + 8, CONTENT_W - 188 - 8, MAGENTA)
label(discord, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -78, 1, 0), TextSize = 10, TextColor3 = Color3.fromRGB(225, 225, 240),
    TextWrapped = true, ZIndex = 4, Text = "Discord: discord.gg/R6mhzMSZC" })
local copyBase = clipBox(discord, { Name = "CopyBase", BackgroundColor3 = TAB, Position = UDim2.new(1, -58, 0, 8),
    Size = UDim2.fromOffset(48, 28), ZIndex = 4 }, PILL)
outline(copyBase, MAGENTA, 2, 0)
local copy = new("TextButton", { Name = "CopyDiscord", Text = "Copy", Weight = "Bold", TextSize = 11, TextColor3 = TEXT,
    BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 7 }, copyBase)
pressFx(copy, copyBase, MAGENTA)
copy.Activated:Connect(function()
    local ok = pcall(function() setclipboard("https://discord.gg/R6mhzMSZC") end)
    copy.Text = ok and "OK" or "--"
    copy.TextTransparency = 1
    tween(copy, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Back)
    task.delay(1.2, function() if copy.Parent then copy.Text = "Copy" end end)
end)

-- Bild in ein ImageLabel laden (gleicher Ablauf wie loadBackgroundImage in der Main-Datei) und weich einblenden
local function loadImageInto(imageLabel, assetId, targetTransparency, tagName)
    if not imageLabel then return end
    local assetNumber = tostring(assetId):match("%d+")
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
    table.insert(candidates, { assetId, "rbxassetid" })
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. assetNumber, "asset url" })
    for _, candidate in ipairs(candidates) do
        if not imageLabel.Parent then return end
        imageLabel.Image = candidate[1]
        local fetchOk
        runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ imageLabel }, function(_, status) fetchOk = (status == Enum.AssetFetchStatus.Success) end)
        end)
        if fetchOk == true or imageLabel.IsLoaded then
            tween(imageLabel, 0.9, { ImageTransparency = targetTransparency }, Enum.EasingStyle.Quad)
            print("[UI-Menu] " .. tagName .. " geladen (" .. candidate[2] .. ")")
            return
        end
    end
    imageLabel.Image = ""
    print("[UI-Menu] " .. tagName .. " nicht ladbar: " .. tostring(assetId) .. " - ID-Typ/Moderation prüfen.")
end

-- Ziehen: am Kopfbereich (Kopfstück-Zone), Maus und Touch. Beim Ziehen hebt sich das Fenster leicht an.
local dragZone = new("Frame", {
    Name = "DragZone", BackgroundTransparency = 1, ZIndex = 15,
    Position = UDim2.fromOffset(60, -HEADER_H + 34), Size = UDim2.fromOffset(W - 60 - 130, HEADER_H),
}, win)
local dragging, startPos, startInput = false, nil, nil
dragZone.InputBegan:Connect(function(input)
    if isPress(input) then
        dragging = true; startPos = win.Position; startInput = input.Position
        tween(winScale, 0.25, { Scale = baseScale * 1.02 }, Enum.EasingStyle.Back)
    end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - startInput
        win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
    if isPress(input) and dragging then
        dragging = false
        tween(winScale, 0.45, { Scale = baseScale }, Enum.EasingStyle.Back)
    end
end)
setHeaderStatus = function(text, bad)
    statusLabel.Text = 'Status: <font color="' .. (bad and "rgb(255,70,90)" or "rgb(1,241,86)") .. '">' .. text .. '</font>'
    dot.BackgroundColor3 = bad and Color3.fromRGB(255, 70, 90) or GREEN
end

-- ── Einblend-Animation beim Start: alles baut sich gestaffelt auf ──
for i, base in ipairs(tabBases) do slideIn(base, -28, 0, 0.12 + i * 0.05, 0.55) end
slideIn(tag, 0, 24, 0.5, 0.55)
slideIn(status, 0, 24, 0.58, 0.55)
slideIn(discord, 0, 24, 0.66, 0.55)
slideIn(btnMin, 0, -10, 0.45, 0.5)
slideIn(btnMax, 0, -10, 0.5, 0.5)
slideIn(btnClose, 0, -10, 0.55, 0.5)
selector.GroupTransparency = 1
task.delay(0.5, function() if selector.Parent then tween(selector, 0.5, { GroupTransparency = 0 }, Enum.EasingStyle.Quad) end end)
contentFrame.GroupTransparency = 1
task.delay(0.25, function()
    if not contentFrame.Parent then return end
    tween(contentFrame, 0.6, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
    animatePage(pages[1])
end)

task.spawn(loadHeader)
if USE_GALAXY then task.spawn(function() loadImageInto(galaxyImage, GALAXY_ASSET_ID, GALAXY_IMAGE_TRANSPARENCY, "Galaxy-Hintergrund") end) end
task.spawn(function() loadImageInto(innerImage, INNER_ASSET_ID, INNER_IMAGE_TRANSPARENCY, "Inner-Bild") end)
print("[UI-Menu] geladen, Kopfstück-ID " .. HEADER_ID)
