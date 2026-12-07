-- PHANTIX Crown UI
-- LocalScript: StarterPlayer > StarterPlayerScripts
-- Displays only the Crown image. No buttons, menus, or extra UI.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PHANTIX_Crown_UI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

local crownImage = Instance.new("ImageLabel")
crownImage.Name = "Crown"
crownImage.BackgroundTransparency = 1
crownImage.AnchorPoint = Vector2.new(0.5, 0.5)
crownImage.Position = UDim2.fromScale(0.5, 0.5)
crownImage.Size = UDim2.fromScale(0.35, 0.35)
crownImage.ScaleType = Enum.ScaleType.Fit
crownImage.Image = "rbxassetid://92615661611870"
crownImage.Parent = screenGui
