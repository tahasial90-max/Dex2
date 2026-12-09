-- PHANTIX UI-Menü FINAL
-- Originales PHANTIX-FERTIG-Layout beibehalten, mit Background-Auswahl ergänzt.
-- Visuelle Basis: Original FERTIG + Bild-ID aus v14A/v14B.
-- Hinweis: Die Bildschärfe hängt von der tatsächlich hochgeladenen Roblox-Textur ab.

--// Konfiguration
local TITLE_ID = "rbxassetid://110409364396262"
local BG_ID = "rbxassetid://74980072313771" -- höher aufgelöstes Bild aus v14A/v14B
local HEADER_RATIO = 68 / 190
local W, H = 560, 360
local HEADER_W = 250
local HEADER_H = math.floor(HEADER_W * HEADER_RATIO + 0.5)

local GLASS = 0.72
local ART_TRANSPARENCY = 0
local BG_FIT = true
local BG_SCALE = 1
local CONTENT_GLASS = 0.88
local RADIUS = 28

local VIOLET  = Color3.fromRGB(104, 1, 236)
local PURPLE  = Color3.fromRGB(168, 85, 247)
local MAGENTA = Color3.fromRGB(219, 7, 249)
local CYAN    = Color3.fromRGB(2, 244, 239)
local GREEN   = Color3.fromRGB(1, 241, 86)
local ART_A   = Color3.fromRGB(150, 100, 255)
local ART_B   = Color3.fromRGB(70, 200, 255)
local ART_C   = Color3.fromRGB(240, 90, 200)
local BODY    = Color3.fromRGB(8, 7, 22)
local TAB     = Color3.fromRGB(16, 12, 36)
local CARD    = Color3.fromRGB(16, 12, 38)
local TEXT    = Color3.fromRGB(249, 247, 255)
local DIM     = Color3.fromRGB(176, 180, 214)

-- Alle hier verwendeten Hintergründe stammen aus deinen drei UI-Versionen
-- bzw. aus der Nebula-Quelldatei. Keine erfundenen Asset-IDs.
local BACKGROUNDS = {
    { Name = "PHANTIX HD", Id = "rbxassetid://74980072313771", Shape = "Rectangle" },
    { Name = "Original",   Id = "rbxassetid://88418350516296", Shape = "Circle" },
    { Name = "Nebula",     Id = "rbxassetid://90923178598005", Shape = "Rectangle" },
}

--// Services und GUI-Parent
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local QUINT, QUAD, BACK, SINE =
    Enum.EasingStyle.Quint, Enum.EasingStyle.Quad, Enum.EasingStyle.Back, Enum.EasingStyle.Sine

local player = Players.LocalPlayer
if not player then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end

local parent
pcall(function()
    if gethui then parent = gethui() end
end)
if not parent then
    pcall(function() parent = game:GetService("CoreGui") end)
end
if not parent then
    parent = player:WaitForChild("PlayerGui")
end

pcall(function()
    local old = parent:FindFirstChild("PhantixUIMenu")
    if old then old:Destroy() end
end)

--// Originale Helfer
local function new(class, props, par)
    local object = Instance.new(class)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    if par then object.Parent = par end
    return object
end

local function round(object, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function outline(object, color, thickness, transparency)
    return new("UIStroke", {
        Color = color,
        Thickness = thickness or 2,
        Transparency = transparency or 0,
    }, object)
end

local function gradient(object, c0, c1, rotation, c2)
    local keys = { ColorSequenceKeypoint.new(0, c0) }
    if c2 then
        keys[#keys + 1] = ColorSequenceKeypoint.new(0.5, c1)
        keys[#keys + 1] = ColorSequenceKeypoint.new(1, c2)
    else
        keys[#keys + 1] = ColorSequenceKeypoint.new(1, c1)
    end
    return new("UIGradient", {
        Color = ColorSequence.new(keys),
        Rotation = rotation or 0,
    }, object)
end

local function tween(object, duration, properties, style, direction)
    local animation = TweenService:Create(
        object,
        TweenInfo.new(duration, style or QUINT, direction or Enum.EasingDirection.Out),
        properties
    )
    animation:Play()
    return animation
end

local function typo(object, weight)
    local fallback = (weight == "Bold" or weight == "Heavy")
        and Enum.Font.GothamBold or Enum.Font.GothamMedium
    pcall(function() object.Font = fallback end)
    pcall(function()
        object.FontFace = Font.fromName("Montserrat", Enum.FontWeight[weight])
    end)
end

local function label(par, properties, weight)
    local defaults = {
        BackgroundTransparency = 1,
        TextSize = 13,
        TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
        TextStrokeColor3 = Color3.new(0, 0, 0),
        TextStrokeTransparency = 0.65,
    }
    for key, value in pairs(properties) do
        defaults[key] = value
    end
    local object = new("TextLabel", defaults, par)
    typo(object, weight or "Medium")
    return object
end

--// ScreenGui und Fenster
local gui = new("ScreenGui", {
    Name = "PhantixUIMenu",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)

local win = new("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(W, H),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, math.floor(HEADER_H / 2 - 17)),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, gui)

local winScale = new("UIScale", { Scale = 1 }, win)
pcall(function()
    local view = workspace.CurrentCamera.ViewportSize
    winScale.Scale = math.max(0.45, math.min(1,
        view.Y / (H + HEADER_H + 40), view.X / (W + 40)))
end)
local baseScale = winScale.Scale
winScale.Scale = baseScale * 0.85
tween(winScale, 0.55, { Scale = baseScale }, BACK)

--// Hintergrundfläche und Foto
local bg = new("Frame", {
    Name = "Background",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(3, 3, 6),
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 1,
}, win)
round(bg, RADIUS)

local bgImage = new("ImageLabel", {
    Name = "BackgroundImage",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(BG_SCALE, 0, BG_SCALE, 0),
    BackgroundTransparency = 1,
    Image = "",
    ImageTransparency = 0.99,
    ImageColor3 = Color3.new(1, 1, 1),
    ScaleType = BG_FIT and Enum.ScaleType.Fit or Enum.ScaleType.Crop,
    ZIndex = 2,
}, bg)
round(bgImage, RADIUS)
gradient(bgImage, ART_A, ART_B, 40, ART_C)

local border = outline(win, Color3.new(1, 1, 1), 3, 0)
round(win, RADIUS)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.35, ART_A),
        ColorSequenceKeypoint.new(0.7, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, ART_B),
    }),
    Rotation = 35,
}, border)

--// Touch-Animationen
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function localPos(host, input)
    local scale = winScale.Scale
    return (input.Position.X - host.AbsolutePosition.X) / scale,
        (input.Position.Y - host.AbsolutePosition.Y) / scale
end

local function ripple(host, input, color)
    pcall(function()
        local x, y = localPos(host, input)
        local diameter = math.max(host.AbsoluteSize.X, host.AbsoluteSize.Y)
            / winScale.Scale * 2.6
        local wave = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(0, 0),
            BackgroundColor3 = color,
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, host)
        round(wave, 999)
        tween(wave, 0.75, {
            Size = UDim2.fromOffset(diameter, diameter),
            BackgroundTransparency = 1,
        }, QUINT)

        local ring = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(6, 6),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, host)
        round(ring, 999)
        local ringStroke = outline(ring, Color3.new(1, 1, 1), 2, 0.1)
        tween(ring, 0.55, { Size = UDim2.fromOffset(diameter * 0.6, diameter * 0.6) }, QUINT)
        tween(ringStroke, 0.55, { Transparency = 1 }, QUAD)
        task.delay(0.8, function()
            pcall(function()
                wave:Destroy()
                ring:Destroy()
            end)
        end)
    end)
end

local function pressFx(button, target, color)
    local scale = new("UIScale", { Scale = 1 }, target)
    local film = new("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, target)
    local corner = target:FindFirstChildOfClass("UICorner")
    if corner then round(film, corner.CornerRadius.Offset) end

    button.InputBegan:Connect(function(input)
        if isPress(input) then
            tween(scale, 0.1, { Scale = 0.93 }, QUAD)
            tween(film, 0.1, { BackgroundTransparency = 0.82 }, QUAD)
            ripple(target, input, color or Color3.new(1, 1, 1))
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            tween(scale, 0.2, { Scale = 1.04 })
        end
    end)

    button.InputEnded:Connect(function(input)
        if isPress(input) then
            tween(scale, 0.45, { Scale = 1 }, BACK)
            tween(film, 0.4, { BackgroundTransparency = 1 }, QUAD)
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            tween(scale, 0.25, { Scale = 1 })
        end
    end)
    return scale
end

local fxLayer = new("Frame", {
    Name = "TouchFx",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    ZIndex = 45,
}, win)

UIS.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        pcall(function()
            local x, y = localPos(win, input)
            if x < 0 or y < 0 or x > W or y > H then return end
            local ring = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(10, 10),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 45,
            }, fxLayer)
            round(ring, 999)
            local ringStroke = outline(ring, CYAN, 2, 0.2)
            tween(ring, 0.6, { Size = UDim2.fromOffset(64, 64) }, QUINT)
            tween(ringStroke, 0.6, { Transparency = 1 }, QUAD)
            task.delay(0.65, function()
                pcall(function() ring:Destroy() end)
            end)
        end)
    end
end)

--// Buttons
local function gradButton(par, name, text, x, y, width, height, c0, c1, onClick)
    local base = new("Frame", {
        Name = name .. "Base",
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = Color3.new(1, 1, 1),
        ClipsDescendants = true,
        ZIndex = 5,
    }, par)
    round(base, math.floor(height / 2))
    gradient(base, c0, c1, 20)
    outline(base, Color3.new(1, 1, 1), 1, 0.7)

    local button = new("TextButton", {
        Name = name,
        Text = text,
        TextSize = 14,
        TextColor3 = TEXT,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 8,
    }, base)
    typo(button, "Bold")
    pressFx(button, base, Color3.new(1, 1, 1))
    button.Activated:Connect(function()
        if onClick then onClick(button) end
    end)
    return button, base
end

local body = new("Frame", {
    Name = "Body",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, win)

--// Robuster Bild-Lader
local function runWithTimeout(seconds, work)
    local finished = false
    task.spawn(function()
        pcall(work)
        finished = true
    end)
    local started = os.clock()
    while not finished and os.clock() - started < seconds do
        task.wait(0.1)
    end
    return finished
end

local function normId(id)
    local value = tostring(id or "")
    if value:match("^%d+$") then
        return "rbxassetid://" .. value
    end
    return value
end

local function loadImage(imageObject, assetId, tag, onDone)
    assetId = normId(assetId)
    local assetNumber = tostring(assetId):match("%d+")
    if not assetNumber then
        if onDone then onDone(false, "ungültige ID") end
        return
    end

    local candidates = {}
    local objects
    runWithTimeout(8, function()
        objects = game:GetObjects("rbxassetid://" .. assetNumber)
    end)

    if type(objects) == "table" then
        for _, object in ipairs(objects) do
            local ok, texture = pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then
                    return object.Texture
                end
                return nil
            end)
            if ok and type(texture) == "string" and texture ~= "" then
                table.insert(candidates, { texture, "decal image" })
            end
            pcall(function() object:Destroy() end)
        end
    end

    table.insert(candidates, { "rbxassetid://" .. assetNumber, "rbxassetid" })
    table.insert(candidates, {
        "http://www.roblox.com/asset/?id=" .. assetNumber,
        "asset url",
    })

    local lastReason = "kein Ergebnis"
    for _, candidate in ipairs(candidates) do
        if not imageObject.Parent then return end
        imageObject.Image = candidate[1]

        local fetchOk, statusName
        local finished = runWithTimeout(10, function()
            ContentProvider:PreloadAsync({ imageObject }, function(_, status)
                fetchOk = status == Enum.AssetFetchStatus.Success
                statusName = status and status.Name or "unknown"
            end)
        end)

        if fetchOk == true or imageObject.IsLoaded then
            print("[PHANTIX] " .. tag .. " geladen (" .. candidate[2] .. ")")
            if onDone then onDone(true, candidate[2]) end
            return
        end

        lastReason = (not finished) and "timeout"
            or (fetchOk == false and ("Roblox " .. tostring(statusName))
            or "geladen, nicht angezeigt")
    end

    imageObject.Image = ""
    print("[PHANTIX] " .. tag .. " nicht ladbar: " .. tostring(assetId))
    if onDone then onDone(false, lastReason) end
end

--// Header-Logo
local header = new("ImageLabel", {
    Name = "HeaderImage",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = "",
    ScaleType = Enum.ScaleType.Fit,
    Size = UDim2.fromOffset(HEADER_W, HEADER_H),
    Position = UDim2.fromOffset((W - HEADER_W) / 2, -HEADER_H + 34),
    ZIndex = 20,
}, win)

local fallback = label(win, {
    Name = "HeaderFallback",
    Size = UDim2.fromOffset(240, 34),
    Position = UDim2.fromOffset((W - 240) / 2, 4),
    TextSize = 26,
    TextColor3 = MAGENTA,
    Text = "PHANTIX",
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 21,
}, "Bold")

--// Fenster-Buttons und Minimieren
local function winButton(name, text, x, color, onClick)
    local holder = new("Frame", {
        Name = name .. "Base",
        BackgroundColor3 = TAB,
        ClipsDescendants = true,
        ZIndex = 29,
        Size = UDim2.fromOffset(34, 26),
        Position = UDim2.fromOffset(x, 8),
    }, win)
    round(holder, 13)
    outline(holder, color, 2, 0)

    local button = new("TextButton", {
        Name = name,
        Text = text,
        TextSize = 16,
        TextColor3 = TEXT,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = 31,
        Size = UDim2.new(1, 0, 1, 0),
    }, holder)
    typo(button, "Bold")
    pressFx(button, holder, color)
    button.Activated:Connect(onClick)
    return button
end

local minimised = false
local miniLogo = new("ImageButton", {
    Name = "MiniLogo",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(W / 2, 4),
    Size = UDim2.fromOffset(190, 68),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Image = "",
    ScaleType = Enum.ScaleType.Fit,
    Visible = false,
    ZIndex = 60,
}, win)
local miniScale = new("UIScale", { Scale = 1 }, miniLogo)
local miniFallback = label(miniLogo, {
    Size = UDim2.new(1, 0, 1, 0),
    TextSize = 26,
    TextColor3 = MAGENTA,
    Text = "PHANTIX",
    TextXAlignment = Enum.TextXAlignment.Center,
    ZIndex = 61,
    Visible = false,
}, "Bold")

local miniBob
local hiddenParts = {}

local function setMinimised(state)
    minimised = state
    if state then
        hiddenParts = {}
        for _, child in ipairs(win:GetChildren()) do
            local ok, isGui = pcall(function()
                return child:IsA("GuiObject")
            end)
            if ok and isGui and child ~= miniLogo and child ~= fxLayer then
                hiddenParts[#hiddenParts + 1] = { child, child.Visible }
                child.Visible = false
            end
        end

        border.Enabled = false
        miniLogo.Visible = true
        miniLogo.ImageTransparency = 1
        miniLogo.Position = UDim2.fromOffset(W / 2, 4)
        miniScale.Scale = 0.4
        tween(miniScale, 0.6, { Scale = 1 }, BACK)
        tween(miniLogo, 0.45, { ImageTransparency = 0 }, QUAD)

        if miniBob then miniBob:Cancel() end
        task.delay(0.65, function()
            if minimised and miniLogo.Parent then
                miniBob = TweenService:Create(
                    miniLogo,
                    TweenInfo.new(1.6, SINE, Enum.EasingDirection.InOut, -1, true),
                    { Position = UDim2.fromOffset(W / 2, 0) }
                )
                miniBob:Play()
            end
        end)
    else
        if miniBob then
            miniBob:Cancel()
            miniBob = nil
        end
        tween(miniScale, 0.2, { Scale = 0.5 }, QUAD)
        task.delay(0.2, function()
            if miniLogo.Parent then miniLogo.Visible = false end
        end)
        for _, entry in ipairs(hiddenParts) do
            if entry[1] and entry[1].Parent then
                entry[1].Visible = entry[2]
            end
        end
        border.Enabled = true
        winScale.Scale = baseScale * 0.9
        tween(winScale, 0.5, { Scale = baseScale }, BACK)
    end
end

local miniDown, miniMoved, miniStart, miniWinStart = false, 0, nil, nil
miniLogo.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        miniDown = true
        miniMoved = 0
        miniStart = input.Position
        miniWinStart = win.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if miniDown and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - miniStart
        miniMoved = math.max(miniMoved, math.abs(delta.X) + math.abs(delta.Y))
        if miniMoved > 8 then
            win.Position = UDim2.new(
                miniWinStart.X.Scale, miniWinStart.X.Offset + delta.X,
                miniWinStart.Y.Scale, miniWinStart.Y.Offset + delta.Y
            )
        end
    end
end)

miniLogo.InputEnded:Connect(function(input)
    if miniDown and (input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch) then
        miniDown = false
        if miniMoved <= 8 then setMinimised(false) end
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        miniDown = false
    end
end)

--// Layout: Originale Tabs und Content-Abmessungen
local TAB_X, TAB_Y, TAB_W, TAB_H, TAB_STEP = 14, 54, 136, 36, 40
local CONTENT_X, CONTENT_Y, CONTENT_W, CONTENT_H = 162, 54, 384, 232
local TABS = {
    { "Redeem", GREEN },
    { "Farm", CYAN },
    { "Tools", Color3.fromRGB(167, 120, 255) },
    { "Logs", MAGENTA },
    { "Test", CYAN },
    { "Info", GREEN },
}

local contentFrame = new("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(CONTENT_X, CONTENT_Y),
    Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
    BackgroundColor3 = Color3.fromRGB(6, 5, 16),
    BackgroundTransparency = CONTENT_GLASS,
    ClipsDescendants = true,
    ZIndex = 3,
}, body)
round(contentFrame, 22)
local contentStroke = outline(contentFrame, GREEN, 2, 0.1)

local selector = new("Frame", {
    Name = "Selector",
    Position = UDim2.fromOffset(TAB_X, TAB_Y),
    Size = UDim2.fromOffset(TAB_W, TAB_H),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 4,
}, body)
round(selector, TAB_H // 2)
gradient(selector, ART_A, ART_C, 0, ART_B)
outline(selector, Color3.new(1, 1, 1), 1.5, 0.35)

local pages, tabLabels, current = {}, {}, 0

local function enterPage(page)
    local index = 0
    for _, child in ipairs(page:GetChildren()) do
        local ok, isGui = pcall(function()
            return child:IsA("GuiObject")
        end)
        if ok and isGui then
            index = index + 1
            local position = child.Position
            child.Position = UDim2.new(
                position.X.Scale, position.X.Offset,
                position.Y.Scale, position.Y.Offset + 18
            )
            task.delay(0.045 * index, function()
                if child.Parent then tween(child, 0.5, { Position = position }, QUINT) end
            end)
            if child.ClassName == "TextLabel" then
                local target = child.TextTransparency
                child.TextTransparency = 1
                task.delay(0.045 * index, function()
                    if child.Parent then
                        tween(child, 0.45, { TextTransparency = target }, QUAD)
                    end
                end)
            end
        end
    end
end

local function selectTab(index)
    if index == current then return end
    current = index
    tween(selector, 0.45, {
        Position = UDim2.fromOffset(TAB_X, TAB_Y + (index - 1) * TAB_STEP),
    }, BACK)
    tween(contentStroke, 0.35, { Color = TABS[index][2] })
    for i, tabLabel in ipairs(tabLabels) do
        tween(tabLabel, 0.3, {
            TextColor3 = (i == index) and TEXT or Color3.fromRGB(196, 196, 228),
        })
    end
    for i, page in ipairs(pages) do
        page.Visible = i == index
    end
    enterPage(pages[index])
end

--// Page-Bausteine
local function pageHeader(page, name, accent, subtitle)
    label(page, {
        Position = UDim2.fromOffset(16, 10),
        Size = UDim2.new(1, -32, 0, 28),
        TextSize = 21,
        TextColor3 = accent,
        Text = name,
    }, "Bold")

    local line = new("Frame", {
        Position = UDim2.fromOffset(16, 42),
        Size = UDim2.new(1, -32, 0, 2),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 6,
    }, page)
    gradient(line, accent, ART_A, 0)

    label(page, {
        Position = UDim2.fromOffset(16, 48),
        Size = UDim2.new(1, -32, 0, 18),
        TextSize = 12,
        TextColor3 = DIM,
        Text = subtitle,
    })
end

local function card(page, y, height)
    local frame = new("Frame", {
        Position = UDim2.fromOffset(14, y),
        Size = UDim2.new(1, -28, 0, height),
        BackgroundColor3 = CARD,
        BackgroundTransparency = GLASS,
        ZIndex = 5,
    }, page)
    round(frame, 16)
    outline(frame, Color3.new(1, 1, 1), 1, 0.8)
    return frame
end

local function toggleRow(page, y, text, accent)
    local frame = card(page, y, 36)
    label(frame, {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -90, 1, 0),
        TextSize = 14,
        Text = text,
    }, "SemiBold")

    local track = new("TextButton", {
        Name = "Toggle_" .. text,
        Text = "",
        AutoButtonColor = false,
        Position = UDim2.new(1, -58, 0.5, -12),
        Size = UDim2.fromOffset(46, 24),
        BackgroundColor3 = Color3.fromRGB(45, 40, 80),
        ZIndex = 7,
    }, frame)
    round(track, 12)

    local knob = new("Frame", {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = TEXT,
        ZIndex = 8,
    }, track)
    round(knob, 9)

    local on = false
    track.Activated:Connect(function()
        on = not on
        tween(knob, 0.3, {
            Position = UDim2.fromOffset(on and 25 or 3, 3),
            Size = UDim2.fromOffset(22, 18),
        }, QUAD)
        task.delay(0.1, function()
            if knob.Parent then tween(knob, 0.3, { Size = UDim2.fromOffset(18, 18) }, BACK) end
        end)
        tween(track, 0.25, {
            BackgroundColor3 = on and accent or Color3.fromRGB(45, 40, 80),
        }, QUAD)
    end)
end

local function demoNote(page)
    label(page, {
        Position = UDim2.fromOffset(16, CONTENT_H - 24),
        Size = UDim2.new(1, -32, 0, 16),
        TextSize = 10,
        TextColor3 = Color3.fromRGB(135, 138, 175),
        Text = "Design-Vorschau – noch nicht mit Spielfunktionen verbunden",
    })
end

local function shake(object)
    local position = object.Position
    task.spawn(function()
        for i = 1, 4 do
            tween(object, 0.05, {
                Position = UDim2.new(
                    position.X.Scale,
                    position.X.Offset + ((i % 2 == 0) and -6 or 6),
                    position.Y.Scale,
                    position.Y.Offset
                ),
            }, QUAD)
            task.wait(0.05)
        end
        tween(object, 0.1, { Position = position }, QUAD)
    end)
end

local bgStatusLabel
local builders = {}

builders.Redeem = function(page, accent)
    pageHeader(page, "Redeem", accent, "Code eingeben und einlösen")
    local frame = card(page, 76, 56)

    local box = new("TextBox", {
        Name = "CodeBox",
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.new(1, -128, 0, 36),
        BackgroundColor3 = Color3.fromRGB(9, 10, 30),
        TextSize = 14,
        TextColor3 = TEXT,
        PlaceholderText = "Code eingeben…",
        PlaceholderColor3 = Color3.fromRGB(125, 128, 165),
        Text = "",
        ClearTextOnFocus = false,
        ZIndex = 7,
    }, frame)
    typo(box, "Medium")
    round(box, 18)
    outline(box, accent, 1.5, 0.5)

    local resultFrame = card(page, 142, 44)
    local result = label(resultFrame, {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 1, 0),
        TextSize = 12,
        TextColor3 = DIM,
        Text = "Ergebnis erscheint hier.",
    })

    gradButton(frame, "RedeemGo", "Redeem",
        CONTENT_W - 28 - 106, 10, 96, 36, ART_A, ART_C, function()
            if box.Text == "" then
                shake(box)
                result.Text = "Bitte zuerst einen Code eingeben."
                result.TextColor3 = Color3.fromRGB(255, 110, 130)
            else
                result.Text = "UI-Vorschau: keine Anfrage gesendet."
                result.TextColor3 = GREEN
            end
        end)
    demoNote(page)
end

builders.Farm = function(page, accent)
    pageHeader(page, "Farm", accent, "Automatische Funktionen")
    toggleRow(page, 76, "Auto Farm", accent)
    toggleRow(page, 120, "Auto Collect", accent)
    toggleRow(page, 164, "Auto Rebirth", accent)
    demoNote(page)
end

builders.Tools = function(page, accent)
    pageHeader(page, "Tools", accent, "Werkzeuge")
    local buttonWidth = (CONTENT_W - 28 - 10) / 2
    gradButton(page, "Tool1", "Tool 1", 14, 78, buttonWidth, 44, ART_A, ART_C)
    gradButton(page, "Tool2", "Tool 2", 24 + buttonWidth, 78, buttonWidth, 44,
        Color3.fromRGB(0, 120, 200), ART_B)
    gradButton(page, "Tool3", "Tool 3", 14, 132, buttonWidth, 44,
        Color3.fromRGB(0, 140, 90), GREEN)
    gradButton(page, "Tool4", "Tool 4", 24 + buttonWidth, 132, buttonWidth, 44, ART_C, ART_A)
    demoNote(page)
end

builders.Logs = function(page, accent)
    pageHeader(page, "Logs", accent, "Ereignisse")
    local scroll = new("ScrollingFrame", {
        Name = "LogList",
        Position = UDim2.fromOffset(14, 74),
        Size = UDim2.new(1, -28, 0, 130),
        BackgroundColor3 = Color3.fromRGB(5, 5, 14),
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = accent,
        CanvasSize = UDim2.fromOffset(0, 8 * 22 + 8),
        ZIndex = 5,
    }, page)
    round(scroll, 14)

    local lines = {
        { "PHANTIX UI geladen.", GREEN },
        { "Titel: wird geladen", CYAN },
        { "Status: Ready", GREEN },
        { "Background selector bereit", DIM },
        { "Mobile UI bereit", DIM },
        { "Animationssystem bereit", DIM },
        { "Bildbibliothek bereit", DIM },
        { "Warte auf Eingabe", DIM },
    }
    for i, entry in ipairs(lines) do
        label(scroll, {
            Position = UDim2.fromOffset(12, 4 + (i - 1) * 22),
            Size = UDim2.new(1, -24, 0, 20),
            TextSize = 12,
            TextColor3 = entry[2],
            Text = "> " .. entry[1],
        })
    end
    demoNote(page)
end

builders.Test = function(page, accent)
    pageHeader(page, "Test", accent, "Funktionstest")
    local frame = card(page, 76, 48)
    local result = label(frame, {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -150, 1, 0),
        TextSize = 12,
        TextColor3 = DIM,
        Text = "Noch nicht gestartet.",
    })
    gradButton(frame, "TestGo", "Test starten",
        CONTENT_W - 28 - 120, 8, 110, 32, Color3.fromRGB(0, 120, 200), ART_B,
        function()
            result.Text = "UI-Test erfolgreich."
            result.TextColor3 = GREEN
        end)
    demoNote(page)
end

builders.Info = function(page, accent)
    pageHeader(page, "Info", accent, "Über PHANTIX")
    local frame = card(page, 74, 108)
    local rows = {
        { "Version", "PHANTIX FINAL" },
        { "Discord", "discord.gg/R6mhzMSZC" },
        { "Status", "Ready" },
        { "Hintergrund", "lädt…" },
    }
    for i, entry in ipairs(rows) do
        label(frame, {
            Position = UDim2.fromOffset(16, 8 + (i - 1) * 24),
            Size = UDim2.fromOffset(110, 22),
            TextSize = 12,
            TextColor3 = DIM,
            Text = entry[1],
        })
        local value = label(frame, {
            Position = UDim2.fromOffset(130, 8 + (i - 1) * 24),
            Size = UDim2.new(1, -146, 0, 22),
            TextSize = 13,
            Text = entry[2],
        }, "SemiBold")
        if entry[1] == "Hintergrund" then
            bgStatusLabel = value
        end
    end
end

--// Tabs
for i, info in ipairs(TABS) do
    local name, accent = info[1], info[2]
    local y = TAB_Y + (i - 1) * TAB_STEP

    local base = new("Frame", {
        Name = "TabBase_" .. name,
        Position = UDim2.fromOffset(TAB_X, y),
        Size = UDim2.fromOffset(TAB_W, TAB_H),
        BackgroundColor3 = TAB,
        BackgroundTransparency = GLASS,
        ClipsDescendants = true,
        ZIndex = 3,
    }, body)
    round(base, TAB_H // 2)
    outline(base, accent, 1.5, 0.6)

    local pip = new("Frame", {
        Position = UDim2.fromOffset(14, TAB_H / 2 - 4),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = accent,
        ZIndex = 5,
    }, base)
    round(pip, 4)

    local button = new("TextButton", {
        Name = "Tab_" .. name,
        Text = name,
        TextSize = 15,
        TextColor3 = Color3.fromRGB(196, 196, 228),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = 7,
        Position = UDim2.fromOffset(TAB_X, y),
        Size = UDim2.fromOffset(TAB_W, TAB_H),
    }, body)
    typo(button, "SemiBold")
    tabLabels[i] = button
    pressFx(button, base, accent)
    button.Activated:Connect(function()
        selectTab(i)
    end)

    local page = new("Frame", {
        Name = "Page_" .. name,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 4,
    }, contentFrame)
    builders[name](page, accent)
    pages[i] = page
end

current = 1
pages[1].Visible = true
tabLabels[1].TextColor3 = TEXT
contentStroke.Color = TABS[1][2]
enterPage(pages[1])

--// Untere Marken-Kachel
local tag = new("Frame", {
    Name = "Tag",
    Position = UDim2.fromOffset(TAB_X, 298),
    Size = UDim2.fromOffset(TAB_W, 44),
    BackgroundColor3 = CARD,
    BackgroundTransparency = GLASS,
    ZIndex = 3,
}, body)
round(tag, 22)
outline(tag, ART_A, 1.5, 0.3)
label(tag, {
    Position = UDim2.fromOffset(0, 5),
    Size = UDim2.new(1, 0, 0, 18),
    TextXAlignment = Enum.TextXAlignment.Center,
    TextSize = 14,
    TextColor3 = PURPLE,
    Text = "PHANTIX",
}, "Bold")
label(tag, {
    Position = UDim2.fromOffset(0, 24),
    Size = UDim2.new(1, 0, 0, 14),
    TextXAlignment = Enum.TextXAlignment.Center,
    TextSize = 10,
    TextColor3 = DIM,
    Text = "Nebula Luxe",
})

--// Status und Discord
local function bottomBox(name, x, width, color)
    local frame = new("Frame", {
        Name = name,
        Position = UDim2.fromOffset(x, 298),
        Size = UDim2.fromOffset(width, 44),
        BackgroundColor3 = Color3.fromRGB(12, 11, 32),
        BackgroundTransparency = GLASS,
        ZIndex = 3,
    }, body)
    round(frame, 22)
    outline(frame, color, 2, 0.1)
    return frame
end

local status = bottomBox("Status", CONTENT_X, 188, GREEN)
local dot = new("Frame", {
    Position = UDim2.fromOffset(16, 17),
    Size = UDim2.fromOffset(10, 10),
    BackgroundColor3 = GREEN,
    ZIndex = 4,
}, status)
round(dot, 5)

local statusLabel = label(status, {
    Name = "StatusText",
    Position = UDim2.fromOffset(34, 0),
    Size = UDim2.new(1, -42, 1, 0),
    TextSize = 12,
    TextWrapped = true,
    RichText = true,
    ZIndex = 4,
    Text = 'Status: <font color="rgb(1,241,86)">Ready</font>',
}, "SemiBold")

local discord = bottomBox("Discord", CONTENT_X + 196, CONTENT_W - 196, ART_C)
label(discord, {
    Position = UDim2.fromOffset(16, 0),
    Size = UDim2.new(1, -72, 1, 0),
    TextSize = 11,
    TextColor3 = Color3.fromRGB(225, 225, 240),
    TextWrapped = true,
    ZIndex = 4,
    Text = "Discord: discord.gg/R6mhzMSZC",
})

local copyBase = new("Frame", {
    Name = "CopyBase",
    BackgroundColor3 = TAB,
    ClipsDescendants = true,
    Position = UDim2.new(1, -54, 0, 8),
    Size = UDim2.fromOffset(46, 28),
    ZIndex = 4,
}, discord)
round(copyBase, 14)
outline(copyBase, ART_C, 2, 0)

local copy = new("TextButton", {
    Name = "CopyDiscord",
    Text = "Copy",
    TextSize = 11,
    TextColor3 = TEXT,
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Size = UDim2.new(1, 0, 1, 0),
    ZIndex = 7,
}, copyBase)
typo(copy, "Bold")
pressFx(copy, copyBase, ART_C)
copy.Activated:Connect(function()
    local ok = pcall(function()
        setclipboard("https://discord.gg/R6mhzMSZC")
    end)
    copy.Text = ok and "OK" or "--"
    task.delay(1.2, function()
        if copy.Parent then copy.Text = "Copy" end
    end)
end)

local function setHeaderStatus(text, bad)
    statusLabel.Text = 'Status: <font color="'
        .. (bad and "rgb(255,70,90)" or "rgb(1,241,86)")
        .. '">' .. text .. '</font>'
    tween(dot, 0.3, {
        BackgroundColor3 = bad and Color3.fromRGB(255, 70, 90) or GREEN,
    }, QUAD)
end

--// Background-Auswahl: als Overlay im bestehenden Content-Feld.
-- Die vorhandene Hauptoberfläche bleibt darunter unverändert.
local picker = new("Frame", {
    Name = "BackgroundPicker",
    Position = UDim2.fromOffset(CONTENT_X, CONTENT_Y),
    Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
    BackgroundColor3 = Color3.fromRGB(7, 6, 22),
    BackgroundTransparency = 0.06,
    Visible = false,
    ZIndex = 12,
}, body)
round(picker, 22)
outline(picker, CYAN, 1.5, 0.15)

label(picker, {
    Position = UDim2.fromOffset(16, 8),
    Size = UDim2.new(1, -70, 0, 24),
    TextSize = 16,
    TextColor3 = TEXT,
    Text = "BACKGROUND LIBRARY",
    ZIndex = 14,
}, "Bold")

label(picker, {
    Position = UDim2.fromOffset(16, 32),
    Size = UDim2.new(1, -32, 0, 18),
    TextSize = 10,
    TextColor3 = DIM,
    Text = "Tippe ein Vorschaubild, um den Hintergrund zu wechseln.",
    ZIndex = 14,
})

local pickerClose = new("TextButton", {
    Name = "PickerClose",
    Text = "×",
    TextSize = 20,
    TextColor3 = TEXT,
    BackgroundColor3 = Color3.fromRGB(55, 25, 85),
    BackgroundTransparency = 0.1,
    AutoButtonColor = false,
    Position = UDim2.new(1, -42, 0, 8),
    Size = UDim2.fromOffset(28, 26),
    ZIndex = 16,
}, picker)
round(pickerClose, 13)
outline(pickerClose, MAGENTA, 1, 0.1)

local selectedBackground = 1
local backgroundCards = {}

local function applyBackground(index)
    local item = BACKGROUNDS[index]
    if not item then return end

    selectedBackground = index
    BG_ID = item.Id

    -- Direct assignment first, then use the same robust image loader as the title.
    bgImage.Image = item.Id
    bgImage.ImageTransparency = 0.99

    task.spawn(function()
        loadImage(bgImage, item.Id, "Hintergrund " .. item.Name, function(ok, info)
            if ok and bgImage.Parent then
                tween(bgImage, 0.8, { ImageTransparency = ART_TRANSPARENCY }, QUAD)
                if bgStatusLabel then
                    bgStatusLabel.Text = "geladen (" .. tostring(info) .. ")"
                    bgStatusLabel.TextColor3 = GREEN
                end
            elseif bgStatusLabel then
                bgStatusLabel.Text = "Fehler: " .. tostring(info)
                bgStatusLabel.TextColor3 = Color3.fromRGB(255, 110, 130)
            end
        end)
    end)

    for i, cardFrame in ipairs(backgroundCards) do
        local cardStroke = cardFrame:FindFirstChildOfClass("UIStroke")
        if cardStroke then
            tween(cardStroke, 0.18, {
                Color = (i == index) and CYAN or Color3.fromRGB(90, 82, 125),
                Transparency = (i == index) and 0 or 0.55,
                Thickness = (i == index) and 2 or 1,
            }, QUAD)
        end
    end
end

for index, item in ipairs(BACKGROUNDS) do
    local cardWidth = 108
    local x = 14 + (index - 1) * 120

    local cardFrame = new("TextButton", {
        Name = "BackgroundCard_" .. index,
        Text = "",
        AutoButtonColor = false,
        Position = UDim2.fromOffset(x, 66),
        Size = UDim2.fromOffset(cardWidth, 142),
        BackgroundColor3 = Color3.fromRGB(19, 15, 43),
        BackgroundTransparency = 0.12,
        ZIndex = 14,
    }, picker)
    round(cardFrame, 14)
    outline(cardFrame, Color3.fromRGB(90, 82, 125), 1, 0.55)
    table.insert(backgroundCards, cardFrame)

    local thumbnailSize = item.Shape == "Circle" and UDim2.fromOffset(66, 66)
        or UDim2.fromOffset(92, 66)
    local thumbnailPosition = item.Shape == "Circle" and UDim2.fromOffset(21, 12)
        or UDim2.fromOffset(8, 12)

    local thumbnail = new("ImageLabel", {
        Name = "Thumbnail",
        Image = item.Id,
        ScaleType = Enum.ScaleType.Crop,
        BackgroundColor3 = Color3.fromRGB(4, 4, 12),
        BorderSizePixel = 0,
        Position = thumbnailPosition,
        Size = thumbnailSize,
        ZIndex = 15,
    }, cardFrame)

    if item.Shape == "Circle" then
        round(thumbnail, 33)
    else
        round(thumbnail, 9)
    end
    outline(thumbnail, ART_B, 1, 0.25)

    label(cardFrame, {
        Position = UDim2.fromOffset(5, 88),
        Size = UDim2.new(1, -10, 0, 20),
        TextSize = 11,
        TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Center,
        Text = item.Name,
        ZIndex = 16,
    }, "Bold")

    label(cardFrame, {
        Position = UDim2.fromOffset(5, 109),
        Size = UDim2.new(1, -10, 0, 16),
        TextSize = 9,
        TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Center,
        Text = item.Shape == "Circle" and "● Rund" or "■ Rechteck",
        ZIndex = 16,
    })

    cardFrame.Activated:Connect(function()
        applyBackground(index)
    end)
end

pickerClose.Activated:Connect(function()
    picker.Visible = false
    contentFrame.Visible = true
end)

-- Background-Schaltfläche oben rechts neben Minimieren/Schließen
winButton("Backgrounds", "BG", W - 3 * 40 - 4, CYAN, function()
    local show = not picker.Visible
    picker.Visible = show
    contentFrame.Visible = not show
end)

--// Fenster-Steuerung
winButton("Minimize", "-", W - 2 * 40 - 4, VIOLET, function()
    setMinimised(not minimised)
end)

winButton("Close", "X", W - 1 * 40 - 4, MAGENTA, function()
    tween(winScale, 0.28, { Scale = baseScale * 0.8 }, BACK, Enum.EasingDirection.In)
    task.delay(0.3, function()
        if gui.Parent then gui:Destroy() end
    end)
end)

--// Ziehen: Kopfbereich, Maus und Touch
local dragZone = new("Frame", {
    Name = "DragZone",
    BackgroundTransparency = 1,
    ZIndex = 15,
    Position = UDim2.fromOffset(60, -HEADER_H + 34),
    Size = UDim2.fromOffset(W - 60 - 130, HEADER_H),
}, win)

local dragging, startPos, startInput = false, nil, nil
dragZone.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        startPos = win.Position
        startInput = input.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - startInput
        win.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

--// Bilder laden
setHeaderStatus("Titel lädt…", false)
task.spawn(function()
    if TITLE_ID == "" then
        fallback.Visible = true
        miniFallback.Visible = true
        setHeaderStatus("Titel: Text (keine ID)", false)
        return
    end

    loadImage(header, TITLE_ID, "Titel", function(ok, info)
        if ok then
            fallback.Visible = false
            miniLogo.Image = header.Image
            miniFallback.Visible = false
            setHeaderStatus("Titel: geladen (" .. info .. ")", false)
        else
            fallback.Visible = true
            miniFallback.Visible = true
            setHeaderStatus("Titel: Fehler (" .. tostring(info) .. ")", true)
        end
    end)
end)

local function reportTo(targetLabel)
    return function(ok, info)
        if not targetLabel then return end
        targetLabel.Text = ok and ("geladen (" .. tostring(info) .. ")")
            or ("Fehler: " .. tostring(info))
        targetLabel.TextColor3 = ok and GREEN or Color3.fromRGB(255, 110, 130)
    end
end

task.spawn(function()
    local report = reportTo(bgStatusLabel)
    loadImage(bgImage, BG_ID, "Hintergrund", function(ok, info)
        report(ok, info)
        if ok and bgImage.Parent then
            tween(bgImage, 0.9, { ImageTransparency = ART_TRANSPARENCY }, QUAD)
        end
        if not ok then
            setHeaderStatus("Hintergrund: Fehler (" .. tostring(info) .. ")", true)
        end
    end)
end)

-- Thumbnail-Bilder im Hintergrund vorladen
task.spawn(function()
    local preload = {}
    for _, cardFrame in ipairs(backgroundCards) do
        local thumbnail = cardFrame:FindFirstChild("Thumbnail")
        if thumbnail then
            table.insert(preload, thumbnail)
        end
    end
    pcall(function()
        ContentProvider:PreloadAsync(preload)
    end)
end)

print("[PHANTIX] Original-UI mit Background Library geladen.")
