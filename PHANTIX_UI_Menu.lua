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
    BackgroundColor3 = BODY, BorderSizePixel = 0,
}, gui)
-- Passt das Menü auf kleine Bildschirme (Handy): automatisch verkleinern
local winScale = new("UIScale", { Scale = 1 }, win)
pcall(function()
    local view = workspace.CurrentCamera.ViewportSize
    local needH = H + HEADER_H - 34 + 24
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
    local b = new("TextButton", {
        Name = name, Text = label, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT,
        BackgroundColor3 = TAB, AutoButtonColor = true, ZIndex = 30,
        Size = UDim2.fromOffset(34, 26), Position = UDim2.fromOffset(x, 8),
    }, win)
    round(b, 8); outline(b, color, 2, 0)
    b.Activated:Connect(onClick)
    return b
end
local minimised = false
winButton("Minimize", "-", W - 3 * 40 - 4, VIOLET, function()
    minimised = not minimised
    body.Visible = not minimised
    win.Size = minimised and UDim2.fromOffset(W, 44) or UDim2.fromOffset(W, H)
end)
winButton("Maximize", "[]", W - 2 * 40 - 4, VIOLET, function() end)
winButton("Close", "X", W - 1 * 40 - 4, MAGENTA, function() gui:Destroy() end)

-- Tabs links
local TABS = { "Redeem", "Farm", "Tools", "Logs", "Test", "Info" }
local tabButtons, tabStrokes, pages = {}, {}, {}
local contentFrame = new("Frame", {
    Name = "Content", Position = UDim2.fromOffset(158, 50), Size = UDim2.fromOffset(388, 236),
    BackgroundColor3 = Color3.fromRGB(4, 4, 12), ClipsDescendants = true, ZIndex = 3,
}, body)
round(contentFrame, 12); outline(contentFrame, VIOLET, 2, 0)

local function select(index)
    for i, s in ipairs(tabStrokes) do s.Color = (i == index) and GREEN or CYAN; s.Thickness = (i == index) and 3 or 2 end
    for i, p in ipairs(pages) do p.Visible = (i == index) end
end
for i, name in ipairs(TABS) do
    local b = new("TextButton", {
        Name = "Tab_" .. name, Text = name, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TEXT,
        BackgroundColor3 = TAB, AutoButtonColor = true, ZIndex = 3,
        Position = UDim2.fromOffset(14, 50 + (i - 1) * 40), Size = UDim2.fromOffset(130, 34),
    }, body)
    round(b, 10)
    tabStrokes[i] = outline(b, CYAN, 2, 0)
    tabButtons[i] = b
    local page = new("Frame", { Name = "Page_" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, contentFrame)
    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 8),
        Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Left,
        Text = name, ZIndex = 5,
    }, page)
    new("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 44),
        Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = Color3.fromRGB(150, 150, 190), TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true, Text = "Platzhalter: hier kommt der Inhalt von " .. name .. " hinein.", ZIndex = 5,
    }, page)
    pages[i] = page
    b.Activated:Connect(function() select(i) end)
end
select(1)

-- Status + Discord unten
local status = new("Frame", { Name = "Status", Position = UDim2.fromOffset(158, 298), Size = UDim2.fromOffset(190, 40), BackgroundColor3 = Color3.fromRGB(15, 15, 38), ZIndex = 3 }, body)
round(status, 10); outline(status, GREEN, 2, 0)
local dot = new("Frame", { Position = UDim2.fromOffset(12, 15), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = GREEN, ZIndex = 4 }, status)
round(dot, 5)
local statusLabel = new("TextLabel", {
    Name = "StatusText", BackgroundTransparency = 1, Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0),
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true, RichText = true, Text = 'Status: <font color="rgb(1,241,86)">Ready</font>', ZIndex = 4,
}, status)

local discord = new("Frame", { Name = "Discord", Position = UDim2.fromOffset(356, 298), Size = UDim2.fromOffset(190, 40), BackgroundColor3 = Color3.fromRGB(15, 15, 38), ZIndex = 3 }, body)
round(discord, 10); outline(discord, MAGENTA, 2, 0)
new("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -56, 1, 0),
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(220, 220, 235), TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true, Text = "Discord: discord.gg/R6mhzMSZC", ZIndex = 4,
}, discord)
local copy = new("TextButton", {
    Name = "CopyDiscord", Text = "Copy", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
    BackgroundColor3 = TAB, Position = UDim2.new(1, -46, 0, 6), Size = UDim2.fromOffset(40, 28), ZIndex = 4,
}, discord)
round(copy, 8); outline(copy, MAGENTA, 2, 0)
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
