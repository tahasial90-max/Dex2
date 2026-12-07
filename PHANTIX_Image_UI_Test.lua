-- PHANTIX Image-Based UI Test
-- LocalScript: StarterPlayer > StarterPlayerScripts
-- This is a standalone visual UI test. It does not modify or replace the PHANTIX main script.
-- The crown asset is used as the central visual/logo. The panel and controls are real Roblox UI.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Avoid creating duplicate copies if the script is run more than once.
local oldGui = playerGui:FindFirstChild("PHANTIX_Image_UI")
if oldGui then
    oldGui:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "PHANTIX_Image_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "MainPanel"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromScale(0.78, 0.68)
main.BackgroundColor3 = Color3.fromRGB(13, 10, 28)
main.BorderSizePixel = 0
main.Parent = gui

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(280, 300)
sizeConstraint.MaxSize = Vector2.new(620, 520)
sizeConstraint.Parent = main

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 18)
corner.Parent = main

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(153, 91, 255)
outline.Thickness = 2
outline.Transparency = 0.12
outline.Parent = main

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(31, 17, 58)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 12, 31))
})
gradient.Rotation = 35
gradient.Parent = main

-- Top bar
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 58)
topBar.BackgroundColor3 = Color3.fromRGB(25, 16, 47)
topBar.BackgroundTransparency = 0.08
topBar.BorderSizePixel = 0
topBar.Parent = main

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 18)
topCorner.Parent = topBar

local topCover = Instance.new("Frame")
topCover.Position = UDim2.new(0, 0, 1, -18)
topCover.Size = UDim2.new(1, 0, 0, 18)
topCover.BackgroundColor3 = topBar.BackgroundColor3
topCover.BackgroundTransparency = topBar.BackgroundTransparency
topCover.BorderSizePixel = 0
topCover.Parent = topBar

local crown = Instance.new("ImageLabel")
crown.Name = "CrownLogo"
crown.BackgroundTransparency = 1
crown.Size = UDim2.fromOffset(42, 42)
crown.Position = UDim2.new(0, 14, 0.5, -21)
crown.ScaleType = Enum.ScaleType.Fit
crown.Image = "rbxassetid://92615661611870"
crown.Parent = topBar

local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 65, 0, 0)
title.Size = UDim2.new(1, -125, 1, 0)
title.Font = Enum.Font.GothamBold
title.Text = "PHANTIX"
title.TextColor3 = Color3.fromRGB(245, 239, 255)
title.TextSize = 23
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, -13, 0.5, 0)
closeButton.Size = UDim2.fromOffset(32, 32)
closeButton.BackgroundColor3 = Color3.fromRGB(92, 48, 132)
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "×"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 22
closeButton.Parent = topBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 9)
closeCorner.Parent = closeButton

closeButton.Activated:Connect(function()
    gui:Destroy()
end)

-- Main visual area: the crown is deliberately large so the image is the focus.
local visual = Instance.new("ImageLabel")
visual.Name = "CrownVisual"
visual.BackgroundColor3 = Color3.fromRGB(18, 12, 35)
visual.BackgroundTransparency = 0.08
visual.BorderSizePixel = 0
visual.AnchorPoint = Vector2.new(0.5, 0)
visual.Position = UDim2.new(0.5, 0, 0, 78)
visual.Size = UDim2.new(0.72, 0, 0.52, 0)
visual.Image = "rbxassetid://92615661611870"
visual.ScaleType = Enum.ScaleType.Fit
visual.Parent = main

local visualCorner = Instance.new("UICorner")
visualCorner.CornerRadius = UDim.new(0, 14)
visualCorner.Parent = visual

local visualStroke = Instance.new("UIStroke")
visualStroke.Color = Color3.fromRGB(112, 71, 190)
visualStroke.Transparency = 0.35
visualStroke.Thickness = 1
visualStroke.Parent = visual

local caption = Instance.new("TextLabel")
caption.Name = "Caption"
caption.BackgroundTransparency = 1
caption.AnchorPoint = Vector2.new(0.5, 0)
caption.Position = UDim2.new(0.5, 0, 0.72, 0)
caption.Size = UDim2.new(0.9, 0, 0, 28)
caption.Font = Enum.Font.GothamMedium
caption.Text = "IMAGE-BASED INTERFACE"
caption.TextColor3 = Color3.fromRGB(190, 166, 230)
caption.TextSize = 13
caption.Parent = main

-- Example image-style navigation buttons. These are functional test buttons;
-- connect their Activated events to real PHANTIX functions when integrating.
local buttonHolder = Instance.new("Frame")
buttonHolder.Name = "ImageButtons"
buttonHolder.BackgroundTransparency = 1
buttonHolder.AnchorPoint = Vector2.new(0.5, 1)
buttonHolder.Position = UDim2.new(0.5, 0, 1, -18)
buttonHolder.Size = UDim2.new(0.9, 0, 0, 48)
buttonHolder.Parent = main

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 10)
layout.Parent = buttonHolder

local function makeButton(name, label)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(0.31, 0, 1, 0)
    button.BackgroundColor3 = Color3.fromRGB(58, 34, 91)
    button.BorderSizePixel = 0
    button.AutoButtonColor = true
    button.Font = Enum.Font.GothamSemibold
    button.Text = label
    button.TextColor3 = Color3.fromRGB(248, 243, 255)
    button.TextSize = 13
    button.Parent = buttonHolder

    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, 10)
    buttonCorner.Parent = button

    local buttonStroke = Instance.new("UIStroke")
    buttonStroke.Color = Color3.fromRGB(142, 91, 210)
    buttonStroke.Transparency = 0.35
    buttonStroke.Thickness = 1
    buttonStroke.Parent = button

    button.Activated:Connect(function()
        local original = button.BackgroundColor3
        TweenService:Create(button, TweenInfo.new(0.12), {
            BackgroundColor3 = Color3.fromRGB(105, 65, 155)
        }):Play()
        task.delay(0.15, function()
            if button.Parent then
                TweenService:Create(button, TweenInfo.new(0.15), {
                    BackgroundColor3 = original
                }):Play()
            end
        end)
        print("[PHANTIX UI TEST] Clicked: " .. label)
    end)

    return button
end

makeButton("DashboardButton", "DASHBOARD")
makeButton("SettingsButton", "SETTINGS")
makeButton("ConsoleButton", "CONSOLE")

-- Small entrance animation
main.Size = UDim2.fromScale(0.72, 0.62)
main.BackgroundTransparency = 0.15
TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
    Size = UDim2.fromScale(0.78, 0.68),
    BackgroundTransparency = 0
}):Play()
