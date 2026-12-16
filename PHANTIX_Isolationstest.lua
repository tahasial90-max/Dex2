-- PHANTIX Isolationstest: nur der Original-Code aus Exe Code Sniper, ohne Menü
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace
local player = Players.LocalPlayer
local savedConfig = { antiRagdoll = false, autoBuy = false, antiRagdollKeybind = "R", autoBuyKeybind = "K" }
local function saveConfig() end
local _antiRagdollEnabled = savedConfig.antiRagdoll
local _ragdollConnection = nil
local _ragdollCooldown = 0
-- DZ AUTO BUY BACKEND (integrated)
-- ============================================================
local _autoBuyEnabled = savedConfig.autoBuy
local _autoBuyActive = false
local _autoBuyRange = 17
local _autoBuyKeybind = savedConfig.autoBuyKeybind or "K"
local _autoBuyLockedTarget = nil
local _autoBuyBodyPos = nil
local _autoBuyCarpetConn = nil
local _autoBuyRingPart = nil
local _autoBuyPurchaseRemote = nil
local _autoBuyConveyorCache = {}
local _autoBuyBuyLoop = nil
local _autoBuyScanLoop = nil
local _autoBuyRingUpdateConn = nil
local HOVER_HEIGHT = 5
local BUY_INTERVAL = 0.08

local function autoBuyCreateRing()
    if _autoBuyRingPart then _autoBuyRingPart:Destroy() end
    local r = Instance.new("Part")
    r.Name = "DZAutoBuyRing"
    r.Shape = Enum.PartType.Cylinder
    r.Anchored = true
    r.CanCollide = false
    r.CanTouch = false
    r.CanQuery = false
    r.CastShadow = false
    r.Material = Enum.Material.Neon
    r.Transparency = 0.5
    r.Color = Color3.fromRGB(255, 255, 255)
    r.Size = Vector3.new(0.5, _autoBuyRange * 2, _autoBuyRange * 2)
    r.Parent = Workspace
    _autoBuyRingPart = r
end

local function autoBuyDestroyRing()
    if _autoBuyRingPart then _autoBuyRingPart:Destroy(); _autoBuyRingPart = nil end
end

local function autoBuyEquipCarpet()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local toolName = "Flying Carpet"
    if not char:FindFirstChild(toolName) then
        local tool = player.Backpack:FindFirstChild(toolName)
        if tool then hum:EquipTool(tool) end
    end
end

local function autoBuyStartCarpetLock()
    if _autoBuyCarpetConn then _autoBuyCarpetConn:Disconnect() end
    _autoBuyCarpetConn = RunService.Heartbeat:Connect(function()
        if _autoBuyActive then autoBuyEquipCarpet() end
    end)
    autoBuyEquipCarpet()
end

local function autoBuyStopCarpetLock()
    if _autoBuyCarpetConn then _autoBuyCarpetConn:Disconnect(); _autoBuyCarpetConn = nil end
end

local function autoBuyEnsureBodyPos(hrp)
    if _autoBuyBodyPos and _autoBuyBodyPos.Parent == hrp then return _autoBuyBodyPos end
    if _autoBuyBodyPos then _autoBuyBodyPos:Destroy() end
    local bp = Instance.new("BodyPosition", hrp)
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 20000
    bp.D = 1000
    bp.Position = hrp.Position
    _autoBuyBodyPos = bp
    return bp
end

local function autoBuyDestroyBodyPos()
    if _autoBuyBodyPos then _autoBuyBodyPos:Destroy(); _autoBuyBodyPos = nil end
end

local function autoBuyResolveRemote()
    if _autoBuyPurchaseRemote and _autoBuyPurchaseRemote.Parent then return _autoBuyPurchaseRemote end
    pcall(function()
        local net = ReplicatedStorage:FindFirstChild("Packages") and ReplicatedStorage.Packages:FindFirstChild("Net")
        if net then
            for _, v in ipairs(net:GetChildren()) do
                local nl = (v.Name or ""):lower()
                if nl:find("buy") or nl:find("purchase") or nl:find("acquire") then
                    _autoBuyPurchaseRemote = v; return
                end
            end
        end
    end)
    return _autoBuyPurchaseRemote
end

local function autoBuyFirePurchase(prompt)
    if not prompt or not prompt.Parent or not prompt.Enabled then return end
    pcall(function() if fireproximityprompt then fireproximityprompt(prompt) end end)
    task.spawn(function()
        local remote = autoBuyResolveRemote()
        if remote then
            pcall(function()
                if remote:IsA("RemoteFunction") then
                    remote:InvokeServer(prompt.Parent)
                elseif remote:IsA("RemoteEvent") then
                    remote:FireServer(prompt.Parent)
                end
            end)
        end
    end)
end

local function autoBuyScanConveyor()
    local results = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local action = (obj.ActionText or ""):lower()
            if action:find("purchase") or action:find("buy") or action:find("comprar") then
                local part = obj.Parent
                if not part then continue end
                local realPart = part:IsA("Attachment") and part.Parent or part
                if not (realPart and realPart:IsA("BasePart")) then continue end
                local model = nil
                local cur = realPart
                for _ = 1, 6 do
                    if cur and cur:IsA("Model") then model = cur; break end
                    cur = cur and cur.Parent
                end
                local name = "Brainrot"
                if model then
                    for _, bb in ipairs(model:GetDescendants()) do
                        if bb:IsA("BillboardGui") then
                            for _, lbl in ipairs(bb:GetDescendants()) do
                                if lbl:IsA("TextLabel") and lbl.Text and lbl.Text ~= "" then
                                    local t = lbl.Text:gsub("<[^>]+>", ""):match("^%s*(.-)%s*$")
                                    if t and #t > 1 and not t:match("^%$") and not t:match("/s$") and not t:match("^[%d%.]+") then
                                        name = t; break
                                    end
                                end
                            end
                        end
                    end
                end
                table.insert(results, { prompt = obj, part = realPart, model = model, name = name })
            end
        end
    end
    return results
end

local function autoBuyRefreshConveyor()
    local ok, found = pcall(autoBuyScanConveyor)
    if ok then _autoBuyConveyorCache = found end
end

local function autoBuyUpdate()
    if not _autoBuyActive then
        if _autoBuyLockedTarget then _autoBuyLockedTarget = nil end
        autoBuyDestroyBodyPos()
        autoBuyStopCarpetLock()
        return
    end
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local radius = _autoBuyRange
    local best = nil
    local bestDist = math.huge
    for _, entry in ipairs(_autoBuyConveyorCache) do
        if entry.prompt and entry.prompt.Parent and entry.prompt.Enabled and entry.part and entry.part.Parent then
            local dist = (hrp.Position - entry.part.Position).Magnitude
            if dist <= radius and dist < bestDist then
                bestDist = dist
                best = entry
            end
        end
    end
    if best then
        if not _autoBuyLockedTarget or _autoBuyLockedTarget.prompt ~= best.prompt then
            _autoBuyLockedTarget = best
        end
        local targetPos = best.part.Position + Vector3.new(0, HOVER_HEIGHT, 0)
        local bp = autoBuyEnsureBodyPos(hrp)
        if bp then bp.Position = targetPos end
        autoBuyFirePurchase(best.prompt)
    else
        if _autoBuyLockedTarget then
            _autoBuyLockedTarget = nil
            autoBuyDestroyBodyPos()
        end
    end
end

local function autoBuyStart()
    if _autoBuyActive then return end
    _autoBuyActive = true
    savedConfig.autoBuy = true
    saveConfig()
    autoBuyCreateRing()
    autoBuyStartCarpetLock()
    autoBuyRefreshConveyor()
    if not _autoBuyBuyLoop then
        _autoBuyBuyLoop = task.spawn(function()
            while true do
                task.wait(BUY_INTERVAL)
                if _autoBuyActive then pcall(autoBuyUpdate) end
            end
        end)
    end
    if not _autoBuyScanLoop then
        _autoBuyScanLoop = task.spawn(function()
            while true do
                task.wait(0.5)
                if _autoBuyActive then pcall(autoBuyRefreshConveyor) end
            end
        end)
    end
    if not _autoBuyRingUpdateConn then
        _autoBuyRingUpdateConn = RunService.Heartbeat:Connect(function()
            if not _autoBuyActive then return end
            local char = player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and _autoBuyRingPart then
                _autoBuyRingPart.CFrame = hrp.CFrame * CFrame.Angles(0, 0, math.rad(90)) + Vector3.new(0, -2.5, 0)
                local r = _autoBuyRange
                if _autoBuyRingPart.Size.Y ~= r * 2 then
                    _autoBuyRingPart.Size = Vector3.new(0.5, r * 2, r * 2)
                end
            end
        end)
    end
end

local function autoBuyStop()
    if not _autoBuyActive then return end
    _autoBuyActive = false
    savedConfig.autoBuy = false
    saveConfig()
    autoBuyDestroyRing()
    autoBuyStopCarpetLock()
    autoBuyDestroyBodyPos()
    _autoBuyLockedTarget = nil
    if _autoBuyBuyLoop then task.cancel(_autoBuyBuyLoop); _autoBuyBuyLoop = nil end
    if _autoBuyScanLoop then task.cancel(_autoBuyScanLoop); _autoBuyScanLoop = nil end
    if _autoBuyRingUpdateConn then _autoBuyRingUpdateConn:Disconnect(); _autoBuyRingUpdateConn = nil end
end

local function toggleAutoBuy()
    if _autoBuyActive then autoBuyStop() else autoBuyStart() end
end

player.CharacterAdded:Connect(function()
    if _autoBuyActive then
        task.wait(0.5)
        if _autoBuyActive then
            autoBuyStartCarpetLock()
            autoBuyCreateRing()
        end
    end
end)
-- ============================================================
local function forceReset()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end
    pcall(function()
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        root.Velocity = Vector3.zero
        root.RotVelocity = Vector3.zero
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        for _, obj in ipairs(char:GetDescendants()) do
            if obj:IsA("Motor6D") then obj.Enabled = true end
            if obj:IsA("Constraint") then obj.Enabled = true end
        end
        workspace.CurrentCamera.CameraSubject = hum
        local PM = player.PlayerScripts:FindFirstChild("PlayerModule")
        if PM then
            local CM = require(PM:FindFirstChild("ControlModule"))
            if CM then CM:Enable() end
        end
        hum.AutoRotate = true
        hum.PlatformStand = false
        hum.Sit = false
    end)
end

local function startAntiRagdoll()
    if _ragdollConnection then return end
    _antiRagdollEnabled = true
    _ragdollConnection = RunService.Heartbeat:Connect(function()
        if not _antiRagdollEnabled then return end
        local char = player.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local state = hum:GetState()
        local isRagdolled = (state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown)
        if isRagdolled then
            local now = tick()
            if now - _ragdollCooldown > 0.15 then
                _ragdollCooldown = now
                forceReset()
            end
        end
    end)
end

local function stopAntiRagdoll()
    _antiRagdollEnabled = false
    if _ragdollConnection then _ragdollConnection:Disconnect(); _ragdollConnection = nil end
end

print("PHANTIX Isolationstest: starte Anti Ragdoll und Auto Buy")
startAntiRagdoll()
autoBuyStart()
print("PHANTIX Isolationstest: gestartet. Ragdoll an:", _antiRagdollEnabled, "Auto Buy an:", _autoBuyActive)
