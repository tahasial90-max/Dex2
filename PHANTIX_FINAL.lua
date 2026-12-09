--[[
    PHANTIX FINAL
    Single-file UI build
    Base visual direction: PHANTIX UI Menu FERTIG + v14A/v14B
    Includes:
      - Responsive PHANTIX window
      - Background image selector with live previews
      - Rounded and rectangular thumbnail styles
      - Mobile-friendly buttons and drag support
      - Minimize / restore / close
      - Safe cleanup and image preloading

    Note:
      This is a LocalScript UI. Place it in StarterPlayerScripts or run it
      in a compatible local test environment. Background image quality is
      limited by the resolution of the uploaded Roblox image assets.
]]

--// Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
if not player then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    player = Players.LocalPlayer
end

local playerGui = player:WaitForChild("PlayerGui")

--// Clean up previous copy
local previous = playerGui:FindFirstChild("PHANTIX_FINAL")
if previous then
    previous:Destroy()
end

--// Configuration
local CONFIG = {
    WindowWidth = 570,
    WindowHeight = 390,
    CornerRadius = 24,
    DefaultBackground = "rbxassetid://74980072313771",
    Logo = "rbxassetid://110409364396262",
    Accent = Color3.fromRGB(165, 92, 255),
    Accent2 = Color3.fromRGB(35, 213, 255),
    Text = Color3.fromRGB(248, 247, 255),
    Muted = Color3.fromRGB(170, 176, 205),
    Panel = Color3.fromRGB(12, 12, 28),
    Panel2 = Color3.fromRGB(20, 17, 43),
}

--// Background library
-- Add more entries here when you have additional Roblox image asset IDs.
local BACKGROUNDS = {
    {
        Name = "Nebula HD",
        Id = "rbxassetid://74980072313771",
        Shape = "Circle",
        Description = "Main PHANTIX artwork",
    },
    {
        Name = "Original",
        Id = "rbxassetid://88418350516296",
        Shape = "Rectangle",
        Description = "Original menu background",
    },
    {
        Name = "Galaxy",
        Id = "rbxassetid://90923178598005",
        Shape = "Circle",
        Description = "Nebula galaxy artwork",
    },
}

--// Helpers
local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function addCorner(object, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or CONFIG.CornerRadius)
    }, object)
end

local function addStroke(object, color, thickness, transparency)
    return create("UIStroke", {
        Color = color or CONFIG.Accent,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, object)
end

local function addGradient(object, first, second, rotation)
    return create("UIGradient", {
        Color = ColorSequence.new(first, second),
        Rotation = rotation or 0,
    }, object)
end

local function animate(object, duration, properties, style)
    local tween = TweenService:Create(
        object,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    )
    tween:Play()
    return tween
end

local function makeLabel(parent, text, size, color, font, position, dimensions)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextSize = size or 13,
        TextColor3 = color or CONFIG.Text,
        Font = font or Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = position or UDim2.fromOffset(0, 0),
        Size = dimensions or UDim2.new(1, 0, 0, 22),
    }, parent)
end

--// Root GUI
local gui = create("ScreenGui", {
    Name = "PHANTIX_FINAL",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local scale = create("UIScale", { Scale = 1 }, gui)
local camera = workspace.CurrentCamera
if camera then
    local viewport = camera.ViewportSize
    scale.Scale = math.clamp(math.min(viewport.X / 650, viewport.Y / 500), 0.55, 1)
end

local window = create("Frame", {
    Name = "MainWindow",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CONFIG.WindowWidth, CONFIG.WindowHeight),
    BackgroundColor3 = Color3.fromRGB(5, 5, 15),
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)
addCorner(window, CONFIG.CornerRadius)
local windowStroke = addStroke(window, CONFIG.Accent, 2, 0.08)
addGradient(windowStroke, CONFIG.Accent, CONFIG.Accent2, 35)

--// Main background
local background = create("ImageLabel", {
    Name = "MainBackground",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Color3.fromRGB(5, 5, 15),
    BackgroundTransparency = 0,
    Image = CONFIG.DefaultBackground,
    ImageTransparency = 0.08,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 1,
}, window)
addCorner(background, CONFIG.CornerRadius)

local darkOverlay = create("Frame", {
    Name = "DarkOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(3, 4, 14),
    BackgroundTransparency = 0.34,
    BorderSizePixel = 0,
    ZIndex = 2,
}, window)
addCorner(darkOverlay, CONFIG.CornerRadius)

--// Header
local header = create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, -24, 0, 58),
    Position = UDim2.fromOffset(12, 8),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, window)

local logo = create("ImageLabel", {
    Name = "Logo",
    BackgroundTransparency = 1,
    Image = CONFIG.Logo,
    ScaleType = Enum.ScaleType.Fit,
    Position = UDim2.fromOffset(5, 0),
    Size = UDim2.fromOffset(145, 52),
    ZIndex = 6,
}, header)

if CONFIG.Logo == "" then
    makeLabel(header, "PHANTIX", 25, CONFIG.Text, Enum.Font.GothamBlack,
        UDim2.fromOffset(8, 4), UDim2.fromOffset(180, 42)).ZIndex = 6
end

local subtitle = makeLabel(header, "NEBULA INTERFACE  •  FINAL BUILD", 9, CONFIG.Muted,
    Enum.Font.GothamBold, UDim2.fromOffset(165, 20), UDim2.fromOffset(250, 18))
subtitle.ZIndex = 6

local function headerButton(name, text, x, color)
    local button = create("TextButton", {
        Name = name,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = CONFIG.Text,
        AutoButtonColor = false,
        BackgroundColor3 = color,
        BackgroundTransparency = 0.16,
        Position = UDim2.new(1, x, 0, 10),
        Size = UDim2.fromOffset(34, 30),
        ZIndex = 8,
    }, header)
    addCorner(button, 10)
    addStroke(button, color, 1, 0.15)
    button.MouseEnter:Connect(function()
        animate(button, 0.12, { BackgroundTransparency = 0 })
    end)
    button.MouseLeave:Connect(function()
        animate(button, 0.12, { BackgroundTransparency = 0.16 })
    end)
    return button
end

local minimizeButton = headerButton("Minimize", "–", -76, CONFIG.Accent)
local closeButton = headerButton("Close", "×", -36, Color3.fromRGB(190, 55, 105))

--// Content panel
local content = create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(14, 72),
    Size = UDim2.new(1, -28, 1, -86),
    BackgroundColor3 = CONFIG.Panel,
    BackgroundTransparency = 0.16,
    BorderSizePixel = 0,
    ZIndex = 4,
}, window)
addCorner(content, 18)
addStroke(content, Color3.fromRGB(120, 100, 210), 1, 0.55)

local sectionTitle = makeLabel(content, "BACKGROUND LIBRARY", 15, CONFIG.Text,
    Enum.Font.GothamBold, UDim2.fromOffset(16, 10), UDim2.new(1, -32, 0, 25))
sectionTitle.ZIndex = 6

local sectionInfo = makeLabel(content, "Select a preview to change the menu background instantly.",
    10, CONFIG.Muted, Enum.Font.GothamMedium,
    UDim2.fromOffset(16, 36), UDim2.new(1, -32, 0, 20))
sectionInfo.ZIndex = 6

--// Preview of selected background
local preview = create("ImageLabel", {
    Name = "SelectedPreview",
    Position = UDim2.fromOffset(16, 68),
    Size = UDim2.fromOffset(220, 184),
    BackgroundColor3 = Color3.fromRGB(7, 7, 18),
    Image = CONFIG.DefaultBackground,
    ScaleType = Enum.ScaleType.Crop,
    BorderSizePixel = 0,
    ZIndex = 6,
}, content)
addCorner(preview, 16)
addStroke(preview, CONFIG.Accent2, 1.5, 0.15)

local previewShade = create("Frame", {
    Position = UDim2.new(0, 0, 1, -48),
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(3, 4, 14),
    BackgroundTransparency = 0.18,
    BorderSizePixel = 0,
    ZIndex = 7,
}, preview)
addCorner(previewShade, 14)

local selectedName = makeLabel(previewShade, "Nebula HD", 13, CONFIG.Text,
    Enum.Font.GothamBold, UDim2.fromOffset(12, 4), UDim2.new(1, -24, 0, 20))
selectedName.ZIndex = 8
local selectedDescription = makeLabel(previewShade, "Main PHANTIX artwork", 9, CONFIG.Muted,
    Enum.Font.GothamMedium, UDim2.fromOffset(12, 24), UDim2.new(1, -24, 0, 16))
selectedDescription.ZIndex = 8

--// Background list
local listTitle = makeLabel(content, "AVAILABLE BACKGROUNDS", 10, CONFIG.Muted,
    Enum.Font.GothamBold, UDim2.fromOffset(254, 67), UDim2.new(1, -270, 0, 20))
listTitle.ZIndex = 6

local list = create("ScrollingFrame", {
    Name = "BackgroundList",
    Position = UDim2.fromOffset(250, 91),
    Size = UDim2.new(1, -264, 1, -105),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = CONFIG.Accent2,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ZIndex = 6,
}, content)

create("UIListLayout", {
    Padding = UDim.new(0, 9),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local selectedIndex = 1
local thumbnailButtons = {}

local function selectBackground(index)
    local item = BACKGROUNDS[index]
    if not item then return end

    selectedIndex = index
    background.Image = item.Id
    preview.Image = item.Id
    selectedName.Text = item.Name
    selectedDescription.Text = item.Description

    for i, button in ipairs(thumbnailButtons) do
        local stroke = button:FindFirstChildOfClass("UIStroke")
        if stroke then
            animate(stroke, 0.16, {
                Color = (i == index) and CONFIG.Accent2 or Color3.fromRGB(80, 78, 115),
                Transparency = (i == index) and 0 or 0.55,
                Thickness = (i == index) and 2 or 1,
            })
        end
        button.BackgroundTransparency = (i == index) and 0.04 or 0.22
    end
end

for index, item in ipairs(BACKGROUNDS) do
    local card = create("TextButton", {
        Name = "Background_" .. index,
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = CONFIG.Panel2,
        BackgroundTransparency = 0.22,
        Size = UDim2.new(1, -5, 0, 68),
        LayoutOrder = index,
        ZIndex = 7,
    }, list)
    addCorner(card, 13)
    addStroke(card, Color3.fromRGB(80, 78, 115), 1, 0.55)
    table.insert(thumbnailButtons, card)

    local thumb = create("ImageLabel", {
        Name = "Thumbnail",
        Image = item.Id,
        ScaleType = Enum.ScaleType.Crop,
        BackgroundColor3 = Color3.fromRGB(5, 5, 15),
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(7, 7),
        Size = UDim2.fromOffset(54, 54),
        ZIndex = 8,
    }, card)

    if item.Shape == "Circle" then
        addCorner(thumb, 27)
    else
        addCorner(thumb, 8)
    end
    addStroke(thumb, CONFIG.Accent2, 1, 0.45)

    local nameLabel = makeLabel(card, item.Name, 11, CONFIG.Text,
        Enum.Font.GothamBold, UDim2.fromOffset(70, 10), UDim2.new(1, -80, 0, 22))
    nameLabel.ZIndex = 8

    local typeLabel = makeLabel(card,
        (item.Shape == "Circle" and "●  Rounded preview" or "■  Rectangular preview"),
        9, CONFIG.Muted, Enum.Font.GothamMedium,
        UDim2.fromOffset(70, 34), UDim2.new(1, -80, 0, 18))
    typeLabel.ZIndex = 8

    card.Activated:Connect(function()
        selectBackground(index)
    end)
end

--// Footer status
local footer = makeLabel(content, "PHANTIX  •  Backgrounds ready", 9, CONFIG.Muted,
    Enum.Font.GothamMedium, UDim2.new(0, 16, 1, -25), UDim2.new(1, -32, 0, 16))
footer.ZIndex = 7

--// Minimize / restore
local minimized = false
local miniButton

local function restoreWindow()
    if not minimized then return end
    minimized = false
    if miniButton then
        miniButton:Destroy()
        miniButton = nil
    end
    window.Visible = true
    window.Size = UDim2.fromOffset(CONFIG.WindowWidth, CONFIG.WindowHeight)
    animate(scale, 0.25, { Scale = scale.Scale })
end

local function minimizeWindow()
    if minimized then return end
    minimized = true
    window.Visible = false

    miniButton = create("TextButton", {
        Name = "PHANTIX_Restore",
        Text = "P",
        Font = Enum.Font.GothamBlack,
        TextSize = 22,
        TextColor3 = CONFIG.Text,
        BackgroundColor3 = Color3.fromRGB(25, 12, 55),
        BackgroundTransparency = 0.05,
        Size = UDim2.fromOffset(54, 54),
        Position = UDim2.new(1, -75, 0.5, -27),
        AutoButtonColor = false,
        ZIndex = 20,
    }, gui)
    addCorner(miniButton, 27)
    addStroke(miniButton, CONFIG.Accent2, 2, 0.05)
    addGradient(miniButton, CONFIG.Accent, CONFIG.Accent2, 45)
    miniButton.Activated:Connect(restoreWindow)
end

minimizeButton.Activated:Connect(minimizeWindow)
closeButton.Activated:Connect(function()
    gui:Destroy()
end)

--// Drag support (mouse + touch)
local dragging = false
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = window.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        window.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

--// Preload images without blocking the interface
task.spawn(function()
    local assets = { background, preview, logo }
    for _, button in ipairs(thumbnailButtons) do
        local image = button:FindFirstChild("Thumbnail")
        if image then
            table.insert(assets, image)
        end
    end
    pcall(function()
        ContentProvider:PreloadAsync(assets)
    end)
end)

--// Default selection
selectBackground(1)

--// Intro animation
window.Position = UDim2.fromScale(0.5, 0.53)
window.BackgroundTransparency = 1
animate(window, 0.42, {
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 0,
})

print("[PHANTIX] Final UI loaded successfully.")
