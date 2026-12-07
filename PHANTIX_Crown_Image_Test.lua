-- PHANTIX - Crown Image Test
-- Purpose: Display ONLY the Crown image at a normal UI size.
-- No buttons, menus, or additional features.

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
if not player then
    warn("PHANTIX: LocalPlayer was not available.")
    return
end

-- Remove an earlier copy so repeated execution does not stack UIs.
for _, container in ipairs({ player:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
    if container then
        local oldGui = container:FindFirstChild("PHANTIX_Crown_Image_Test")
        if oldGui then
            oldGui:Destroy()
        end
    end
end

local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PHANTIX_Crown_Image_Test"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999
screenGui.Parent = playerGui

local crownImage = Instance.new("ImageLabel")
crownImage.Name = "CrownImage"
crownImage.BackgroundTransparency = 1
crownImage.BorderSizePixel = 0
crownImage.AnchorPoint = Vector2.new(0.5, 0.5)
crownImage.Position = UDim2.fromScale(0.5, 0.5)
crownImage.Size = UDim2.fromOffset(520, 360)
crownImage.ScaleType = Enum.ScaleType.Fit
crownImage.Image = "rbxassetid://92615661611870"
crownImage.Parent = screenGui

print("PHANTIX Crown Image Test loaded. If the image is blank, check the asset ID and image permissions.")
