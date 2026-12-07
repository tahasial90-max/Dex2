-- PHANTIX UI-Test: nur das Bild-UI, eigenständig (nicht Teil der Main-Datei)
local IMAGE_ID = "rbxassetid://121300760068343"   -- hier die Bild-ID eintragen
local IMG_W, IMG_H = 1670, 941                    -- Originalgröße des Bildes
local WIN_W = 640                                 -- Fensterbreite in Pixel
local WIN_H = math.floor(WIN_W * IMG_H / IMG_W + 0.5)

local Players = game:GetService("Players")
local function px(x, y, w, h)                     -- Bildpixel -> Anteil (0..1)
    return UDim2.new(x / IMG_W, 0, y / IMG_H, 0), UDim2.new(w / IMG_W, 0, h / IMG_H, 0)
end

local parent
pcall(function() if gethui then parent = gethui() end end)
if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
if not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
pcall(function() local old = parent:FindFirstChild("PhantixUITest"); if old then old:Destroy() end end)

local gui = Instance.new("ScreenGui")
gui.Name = "PhantixUITest"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.Parent = parent

local win = Instance.new("Frame")
win.Name = "Window"; win.Size = UDim2.fromOffset(WIN_W, WIN_H)
win.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2)
win.BackgroundTransparency = 1; win.BorderSizePixel = 0; win.Parent = gui

local img = Instance.new("ImageLabel")
img.Name = "Skin"; img.Size = UDim2.new(1, 0, 1, 0); img.BackgroundTransparency = 1
img.BorderSizePixel = 0; img.Image = IMAGE_ID; img.ScaleType = Enum.ScaleType.Stretch
img.ZIndex = 1; img.Parent = win

-- Fallback-Hinweis, falls das Bild nicht lädt
local note = Instance.new("TextLabel")
note.Size = UDim2.new(1, 0, 0, 24); note.BackgroundColor3 = Color3.fromRGB(40, 10, 10)
note.TextColor3 = Color3.new(1, 1, 1); note.Font = Enum.Font.GothamBold; note.TextSize = 13
note.Text = "Bild laedt nicht - ID/Moderation pruefen"; note.Visible = false; note.ZIndex = 50; note.Parent = win
task.spawn(function()
    task.wait(4)
    local ok, loaded = pcall(function() return img.IsLoaded end)
    if ok and not loaded then note.Visible = true; print("[UI-Test] Bild nicht geladen: " .. IMAGE_ID) end
end)

-- Inhaltsfeld (schwarzes Fenster im Bild)
local cp, cs = px(392, 285, 1190, 470)
local content = Instance.new("Frame")
content.Name = "Content"; content.Position = cp; content.Size = cs
content.BackgroundTransparency = 1; content.ClipsDescendants = true; content.ZIndex = 5; content.Parent = win
local contentText = Instance.new("TextLabel")
contentText.Size = UDim2.new(1, 0, 1, 0); contentText.BackgroundTransparency = 1
contentText.TextColor3 = Color3.fromRGB(200, 170, 255); contentText.Font = Enum.Font.GothamBold
contentText.TextScaled = true; contentText.Text = "Redeem"; contentText.ZIndex = 6; contentText.Parent = content

-- Hervorhebung des aktiven Tabs
local hp, hs = px(80, 262, 278, 94)
local hi = Instance.new("Frame")
hi.Name = "ActiveTab"; hi.Position = hp; hi.Size = hs; hi.BackgroundTransparency = 1; hi.ZIndex = 8; hi.Parent = win
local hiCorner = Instance.new("UICorner"); hiCorner.CornerRadius = UDim.new(0, 12); hiCorner.Parent = hi
local hiStroke = Instance.new("UIStroke"); hiStroke.Color = Color3.fromRGB(255, 255, 255)
hiStroke.Thickness = 2; hiStroke.Transparency = 0.15; hiStroke.Parent = hi

local function hotspot(name, x, y, w, h, onClick)
    local p, s = px(x, y, w, h)
    local b = Instance.new("TextButton")
    b.Name = name; b.Position = p; b.Size = s; b.BackgroundTransparency = 1
    b.Text = ""; b.AutoButtonColor = false; b.ZIndex = 10; b.Parent = win
    b.Activated:Connect(function() print("[UI-Test] " .. name); onClick() end)
    return b
end

local tabs = {
    { "Redeem", 262, 94 }, { "Farm", 358, 87 }, { "Tools", 446, 86 },
    { "Logs", 532, 84 }, { "Test", 616, 84 }, { "Info", 698, 84 },
}
for _, t in ipairs(tabs) do
    hotspot("Tab_" .. t[1], 80, t[2], 278, t[3], function()
        contentText.Text = t[1]
        local np, ns = px(80, t[2], 278, t[3])
        hi.Position = np; hi.Size = ns
    end)
end
hotspot("Minimize", 1338, 190, 67, 65, function() content.Visible = not content.Visible end)
hotspot("Maximize", 1428, 190, 65, 65, function() end)
hotspot("Close", 1512, 190, 66, 65, function() gui:Destroy() end)
hotspot("CopyDiscord", 1490, 820, 80, 72, function()
    pcall(function() setclipboard("https://discord.gg/R6mhzMSZC") end)
end)

-- Ziehen am oberen Bereich (Zacken/Logo)
local UIS = game:GetService("UserInputService")
local dragZone = Instance.new("Frame")
local dp, ds = px(150, 0, 1150, 190)
dragZone.Position = dp; dragZone.Size = ds; dragZone.BackgroundTransparency = 1; dragZone.ZIndex = 9; dragZone.Parent = win
local dragging, startPos, startInput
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
print("[UI-Test] geladen, Bild-ID " .. IMAGE_ID)
