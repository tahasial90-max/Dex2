-- PHANTIX UI-Menü (eigenständig, NICHT die Main-Datei): rechteckiges Menü + Bild-Kopfstück oben
local HEADER_ID = "rbxassetid://132075514003531"   -- Kopfstück (Zacken + Logo + Krone)
local HEADER_RATIO = 232 / 1575                    -- Höhe/Breite des PNG
local W, H = 560, 360                              -- Menügröße in Pixel
local HEADER_W = 600
local HEADER_H = math.floor(HEADER_W * HEADER_RATIO + 0.5)

local VIOLET  = Color3.fromRGB(104, 1, 236)
local MAGENTA = Color3.fromRGB(219, 7, 249)
local CYAN    = Color3.fromRGB(2, 244, 239)
local GREEN   = Color3.fromRGB(1, 241, 86)
local BODY    = Color3.fromRGB(10, 10, 26)
local TAB     = Color3.fromRGB(23, 9, 58)
local TEXT    = Color3.fromRGB(255, 255, 255)
local TweenService = game:GetService("TweenService")

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")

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

local gui = new("ScreenGui", { Name = "PhantixUIMenu", ResetOnSpawn = false, IgnoreGuiInset = true }, parent)

local win = new("Frame", {
    Name = "Window", Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, math.floor(HEADER_H / 2 - 17)),
    BackgroundColor3 = BODY, BorderSizePixel = 0, ClipsDescendants = false,
}, gui)
-- Passt das Menü auf kleine Bildschirme (Handy): automatisch verkleinern
local winScale = new("UIScale", { Scale = 1 }, win)
pcall(function()
    local view = workspace.CurrentCamera.ViewportSize
    local needH = H + HEADER_H + 40
    local needW = W + 40
    winScale.Scale = math.max(0.45, math.min(1, view.Y / needH, view.X / needW))
end)
round(win, 14)
local border = outline(win, Color3.new(1, 1, 1), 3, 0)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(0.35, MAGENTA),
        ColorSequenceKeypoint.new(0.7, CYAN), ColorSequenceKeypoint.new(1, GREEN),
    }),
    Rotation = 35,
}, border)

-- Hintergrund-Verlauf des Fensters
new("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 10, 50)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(9, 9, 24)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 22, 30)) }), Rotation = 65 }, win)
-- Rand-Verlauf dreht sich dauerhaft
do
    local g = border:FindFirstChildOfClass("UIGradient")
    if g then TweenService:Create(g, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 395 }):Play() end
end
-- Öffnungsanimation: Fenster wächst mit Federung ein
local baseScale = winScale.Scale
winScale.Scale = baseScale * 0.82
TweenService:Create(winScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()

local function tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
-- Touch-/Klick-Welle: Kreis breitet sich ab Berührungspunkt aus; host muss ClipsDescendants haben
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
-- Druck-Animation: Element schrumpft beim Drücken und federt zurück; Hover hellt auf (Maus)
local function pressFx(button, target, color)
    local sc = new("UIScale", { Scale = 1 }, target)
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            tween(sc, 0.08, { Scale = 0.92 }, Enum.EasingStyle.Quad)
            ripple(target, input, color or Color3.new(1, 1, 1))
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            tween(sc, 0.15, { Scale = 1.04 })
        end
    end)
    button.InputEnded:Connect(function(input)
        if isPress(input) then tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then tween(sc, 0.2, { Scale = 1 }) end
    end)
    return sc
end

-- Inhalt (wird beim Minimieren ausgeblendet)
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
local function winButton(name, label, x, color, onClick)
    local holder = new("Frame", {
        Name = name .. "Base", BackgroundColor3 = TAB, ClipsDescendants = true, ZIndex = 29,
        Size = UDim2.fromOffset(34, 26), Position = UDim2.fromOffset(x, 8),
    }, win)
    round(holder, 8); outline(holder, color, 2, 0)
    local b = new("TextButton", {
        Name = name, Text = label, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT,
        BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 31, Size = UDim2.new(1, 0, 1, 0),
    }, holder)
    pressFx(b, holder, color)
    b.Activated:Connect(onClick)
    return b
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

-- Tabs links: Tab-Basis mit Welle, gleitende Auswahl-Leiste, Seiten blenden mit Slide ein
local TABS = {
    { "Redeem", GREEN }, { "Farm", CYAN }, { "Tools", Color3.fromRGB(167, 120, 255) },
    { "Logs", MAGENTA }, { "Test", CYAN }, { "Info", GREEN },
}
local TAB_X, TAB_Y, TAB_H, TAB_STEP, TAB_W = 14, 50, 34, 40, 130
local pages, tabLabels = {}, {}
local contentFrame = new("Frame", {
    Name = "Content", Position = UDim2.fromOffset(158, 50), Size = UDim2.fromOffset(388, 236),
    BackgroundColor3 = Color3.fromRGB(4, 4, 12), ClipsDescendants = true, ZIndex = 3,
}, body)
round(contentFrame, 12)
local contentStroke = outline(contentFrame, VIOLET, 2, 0)
new("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 6, 22)), ColorSequenceKeypoint.new(1, Color3.fromRGB(3, 3, 10)) }), Rotation = 90 }, contentFrame)

-- Auswahl-Leiste (gleitet zum aktiven Tab)
local selector = new("Frame", {
    Name = "Selector", Position = UDim2.fromOffset(TAB_X, TAB_Y), Size = UDim2.fromOffset(TAB_W, TAB_H),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4,
}, body)
round(selector, 10)
new("UIGradient", { Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(0.6, MAGENTA), ColorSequenceKeypoint.new(1, CYAN) }) }, selector)
outline(selector, Color3.new(1, 1, 1), 1.5, 0.35)

local current = 0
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
local function select(index)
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
for i, info in ipairs(TABS) do
    local name, accent = info[1], info[2]
    local y = TAB_Y + (i - 1) * TAB_STEP
    local base = new("Frame", {
        Name = "TabBase_" .. name, Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H),
        BackgroundColor3 = TAB, ClipsDescendants = true, ZIndex = 3,
    }, body)
    round(base, 10)
    outline(base, accent, 1.5, 0.55)
    local dot = new("Frame", { Position = UDim2.fromOffset(10, TAB_H / 2 - 4), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = accent, ZIndex = 5 }, base)
    round(dot, 4)
    local b = new("TextButton", {
        Name = "Tab_" .. name, Text = name, Font = Enum.Font.GothamBold, TextSize = 16,
        TextColor3 = Color3.fromRGB(190, 190, 225), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 7,
        Position = UDim2.fromOffset(TAB_X, y), Size = UDim2.fromOffset(TAB_W, TAB_H),
    }, body)
    tabLabels[i] = b
    pressFx(b, base, accent)
    b.Activated:Connect(function() select(i) end)

    local page = new("Frame", { Name = "Page_" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, contentFrame)
    local card = new("Frame", { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 84), BackgroundColor3 = Color3.fromRGB(18, 14, 46), ZIndex = 5 }, page)
    round(card, 10); outline(card, accent, 1.5, 0.5)
    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 8),
        Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = accent, TextXAlignment = Enum.TextXAlignment.Left,
        Text = name, ZIndex = 6,
    }, card)
    local line = new("Frame", { Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6 }, card)
    new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, accent), ColorSequenceKeypoint.new(1, VIOLET) }) }, line)
    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 46),
        Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.fromRGB(165, 165, 205), TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
        Text = "Platzhalter: hier kommt der Inhalt von " .. name .. " hinein.", ZIndex = 6,
    }, card)
    pages[i] = page
end
-- Startseite ohne Animation-Sprung: Tab 1 direkt aktiv
current = 1
pages[1].Visible = true
tabLabels[1].TextColor3 = TEXT
contentStroke.Color = TABS[1][2]
fadeIn(pages[1])

-- Status + Discord unten
local function bottomBox(name, x, color)
    local f = new("Frame", { Name = name, Position = UDim2.fromOffset(x, 298), Size = UDim2.fromOffset(190, 40), BackgroundColor3 = Color3.fromRGB(15, 15, 38), ZIndex = 3 }, body)
    round(f, 10); outline(f, color, 2, 0)
    return f
end
local status = bottomBox("Status", 158, GREEN)
local dot = new("Frame", { Position = UDim2.fromOffset(12, 15), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = GREEN, ZIndex = 4 }, status)
round(dot, 5)
TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 }):Play()
local statusLabel = new("TextLabel", {
    Name = "StatusText", BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0),
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true, RichText = true, Text = 'Status: <font color="rgb(1,241,86)">Ready</font>', ZIndex = 4,
}, status)

local discord = bottomBox("Discord", 356, MAGENTA)
new("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -56, 1, 0),
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(220, 220, 235), TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true, Text = "Discord: discord.gg/R6mhzMSZC", ZIndex = 4,
}, discord)
local copyBase = new("Frame", { Name = "CopyBase", BackgroundColor3 = TAB, ClipsDescendants = true, Position = UDim2.new(1, -46, 0, 6), Size = UDim2.fromOffset(40, 28), ZIndex = 4 }, discord)
round(copyBase, 8); outline(copyBase, MAGENTA, 2, 0)
local copy = new("TextButton", {
    Name = "CopyDiscord", Text = "Copy", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
    BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 7,
}, copyBase)
pressFx(copy, copyBase, MAGENTA)
copy.Activated:Connect(function()
    local ok = pcall(function() setclipboard("https://discord.gg/R6mhzMSZC") end)
    copy.Text = ok and "OK" or "--"
    task.delay(1.2, function() if copy.Parent then copy.Text = "Copy" end end)
end)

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
print("[UI-Menu] geladen, Kopfstück-ID " .. HEADER_ID)
