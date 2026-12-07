-- PHANTIX - Crown Image Test (Main Script image-loader method)
-- Standalone image-only test for Delta. No buttons, menus, or external script downloads.

local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
if not player then
    player = Players.PlayerAdded:Wait()
end
local playerGui = player:WaitForChild("PlayerGui")

local ASSET_ID = "rbxassetid://92615661611870"
local ASSET_NUMBER = ASSET_ID:match("%d+")

-- Remove only an earlier copy of this test.
local previous = playerGui:FindFirstChild("PHANTIX_Crown_Image_Test")
if previous then
    previous:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "PHANTIX_Crown_Image_Test"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local image = Instance.new("ImageLabel")
image.Name = "CrownImage"
image.AnchorPoint = Vector2.new(0.5, 0.5)
image.Position = UDim2.fromScale(0.5, 0.5)
image.Size = UDim2.fromOffset(360, 250)
image.BackgroundTransparency = 1
image.BorderSizePixel = 0
image.Image = ""
image.ImageTransparency = 0
image.ScaleType = Enum.ScaleType.Fit
image.Visible = true
image.ZIndex = 10
image.Parent = gui

local function log(message)
    print("[PHANTIX Crown] " .. tostring(message))
end

local function tryLoad(candidate, label, strict)
    image.Image = candidate
    image.Visible = true

    local fetchStatus
    local completed = false
    task.spawn(function()
        local ok, err = pcall(function()
            ContentProvider:PreloadAsync({ image }, function(_, status)
                fetchStatus = status
            end)
        end)
        if not ok then
            fetchStatus = tostring(err)
        end
        completed = true
    end)

    local started = os.clock()
    while not completed and os.clock() - started < 10 do
        task.wait(0.1)
    end

    if fetchStatus == Enum.AssetFetchStatus.Success then
        local loadedStarted = os.clock()
        while not image.IsLoaded and os.clock() - loadedStarted < 3 do
            task.wait(0.1)
        end
    end

    if image.IsLoaded or (fetchStatus == Enum.AssetFetchStatus.Success and not strict) then
        log("Image loaded using " .. label .. ".")
        return true
    end

    log("Attempt '" .. label .. "' did not load. Status: " .. tostring(fetchStatus or (completed and "no result" or "timeout")))
    return false
end

local candidates = {}

-- Match the main PHANTIX script: if the ID is a Decal, use its Texture value.
if ASSET_NUMBER then
    local objects
    local ok = pcall(function()
        objects = game:GetObjects("rbxassetid://" .. ASSET_NUMBER)
    end)

    if ok and type(objects) == "table" then
        for _, object in ipairs(objects) do
            local texture
            pcall(function()
                if object:IsA("Decal") or object:IsA("Texture") then
                    texture = object.Texture
                end
            end)
            if type(texture) == "string" and texture ~= "" then
                table.insert(candidates, { texture, "Decal Texture", false })
            end
            pcall(function() object:Destroy() end)
        end
    else
        log("Decal lookup unavailable; trying direct image loading.")
    end
end

table.insert(candidates, { ASSET_ID, "rbxassetid", true })
if ASSET_NUMBER then
    table.insert(candidates, { "http://www.roblox.com/asset/?id=" .. ASSET_NUMBER, "Roblox asset URL", true })
end

log("Starting image test for " .. ASSET_ID)
for _, candidate in ipairs(candidates) do
    if tryLoad(candidate[1], candidate[2], candidate[3]) then
        log("SUCCESS: Crown image should now be visible.")
        return
    end
end

image.Image = ""
log("FAILED: Roblox/Delta did not load this asset as an image.")
log("Check that the ID belongs to an image/decal and that the experience has permission to use it.")
