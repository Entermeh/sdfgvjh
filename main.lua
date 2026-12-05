local rayUrl = "https://" .. "raw." .. "githubusercontent.com" .. "/SiriusSoftwareLtd/Rayfield/main/source.lua"
local Rayfield = loadstring(game:HttpGet(rayUrl, true))()
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local cam = workspace.CurrentCamera
local islandCFrame = CFrame.new(-238, 150076, -37, 0.939700544, 0, -0.341998369, 0, 1, 0, 0.341998369, 0, 0.939700544)

local autoFarmEnabled, targetRarity, baseWaitTime, upSpeed, savedBaseCFrame = false, "Ascendant", 10, 50000, nil
local walkSpeedLocked, customWalkSpeed, jumpLocked, customJump = false, 16, false, 50
local infJump, noclip, spinBot, spinSpeed, antiAfk = false, false, false, 15, false
local waypoints = {}

local function saveBase(char)
	local r = char:WaitForChild("HumanoidRootPart", 5)
	if r then task.wait(0.5); savedBaseCFrame = r.CFrame end
end
if player.Character then task.spawn(saveBase, player.Character) end
player.CharacterAdded:Connect(saveBase)

local function isHolding(char, obj, orig)
	if not char then return false end
	if obj and (obj:IsDescendantOf(char) or obj.Parent ~= orig) then return true end
	return char:FindFirstChildWhichIsA("Tool") ~= nil or char:GetAttribute("Carrying") or char:GetAttribute("Holding")
end

local function findRarities()
	local list, target = {}, string.lower(targetRarity)
	for _, obj in ipairs(workspace:GetDescendants()) do
		local r = obj:GetAttribute("Rarity")
		if typeof(r) == "string" and string.lower(r) == target then
			local cf = obj:GetAttribute("CFrame") or (obj:IsA("Model") and obj:GetPivot()) or (obj:IsA("BasePart") and obj.CFrame)
			if typeof(cf) == "CFrame" then table.insert(list, { instance = obj, cframe = cf, orig = obj.Parent }) end
		end
	end
	return list
end

local function holdCarry(char, obj, orig, pos)
	local prompt, bestDist = nil, 20
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled then
			local pPos = (d.Parent:IsA("BasePart") and d.Parent.Position) or (d.Parent:IsA("Attachment") and d.Parent.WorldPosition) or (d.Parent:IsA("Model") and d.Parent:GetPivot().Position)
			if pPos and (d:IsDescendantOf(obj) or (pPos - pos).Magnitude <= bestDist) then
				bestDist = (pPos - pos).Magnitude; prompt = d
			end
		end
	end
	local holdTime = (prompt and prompt.HoldDuration > 0) and (prompt.HoldDuration + 0.4) or 2.0
	if prompt then if typeof(fireproximityprompt) == "function" then fireproximityprompt(prompt) end; prompt:InputHoldBegin() end
	VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
	local t = 0
	while t < holdTime do
		task.wait(0.05); t += 0.05
		if isHolding(char, obj, orig) then break end
	end
	VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
	if prompt then prompt:InputHoldEnd() end
	return isHolding(char, obj, orig)
end

local function tweenUp(root, goal, speed)
	root.Anchored = true
	local tw = TweenService:Create(root, TweenInfo.new(math.max((root.Position - goal.Position).Magnitude / speed, 0.05), Enum.EasingStyle.Linear), { CFrame = goal })
	tw:Play(); tw.Completed:Wait()
	root.Anchored = false
end

local function farmLoop()
	while autoFarmEnabled do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and root then
			if not savedBaseCFrame then savedBaseCFrame = root.CFrame end
			tweenUp(root, islandCFrame, upSpeed); task.wait(0.4)
			if not autoFarmEnabled then break end
			local held = false
			for _, item in ipairs(findRarities()) do
				if not autoFarmEnabled or not char.Parent then break end
				if item.instance and item.instance.Parent then
					char:PivotTo(CFrame.new(item.cframe.Position + Vector3.new(0, 3, 0))); task.wait(0.1)
					if holdCarry(char, item.instance, item.orig, item.cframe.Position) then held = true; break end
				end
			end
			if held then
				root.Anchored = false; char:PivotTo(savedBaseCFrame); task.wait(baseWaitTime)
			else task.wait(0.5) end
		else task.wait(1) end
	end
end

RunService.Stepped:Connect(function()
	local char = player.Character
	if not char then return end
	local hum, root = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
	if hum then
		if walkSpeedLocked then hum.WalkSpeed = customWalkSpeed end
		if jumpLocked then hum.UseJumpPower = true; hum.JumpPower = customJump end
	end
	if noclip then for _, p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end end
	if spinBot and root then root.CFrame *= CFrame.Angles(0, math.rad(spinSpeed), 0) end
end)

UserInputService.JumpRequest:Connect(function()
	if infJump and player.Character then
		local h = player.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

local Window = Rayfield:CreateWindow({ Name = "Island Hub (105 Modules)", LoadingTitle = "Loading 105 Modules...", LoadingSubtitle = "Rayfield", ConfigurationSaving = { Enabled = false }, KeySystem = false })

-- TAB 1: AUTO FARM (10 Modules)
local FarmTab = Window:CreateTab("Auto Farm", 4483362458)
FarmTab:CreateToggle({ Name = "Auto Collect Target Rarity", CurrentValue = false, Callback = function(v) autoFarmEnabled = v; if v then task.spawn(farmLoop) end end })
FarmTab:CreateDropdown({ Name = "Target Rarity", Options = {"Ascendant", "Transcendent", "Mythic", "Secret", "Legendary", "Epic", "Rare", "Common"}, CurrentOption = {"Ascendant"}, Callback = function(o) targetRarity = o[1] end })
FarmTab:CreateSlider({ Name = "Upward Speed", Range = {5000, 150000}, Increment = 5000, Suffix = " s/s", CurrentValue = 50000, Callback = function(v) upSpeed = v end })
FarmTab:CreateSlider({ Name = "Base Wait Time", Range = {1, 60}, Increment = 1, Suffix = "s", CurrentValue = 10, Callback = function(v) baseWaitTime = v end })
FarmTab:CreateButton({ Name = "Scan Rarity Count", Callback = function() Rayfield:Notify({ Title = "Scan", Content = "Found " .. #findRarities() .. " " .. targetRarity, Duration = 3 }) end })
FarmTab:CreateToggle({ Name = "Zero Hold Prompts", CurrentValue = false, Callback = function(v) for _, p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") then p.HoldDuration = v and 0 or 1 end end end })
FarmTab:CreateToggle({ Name = "Max Prompt Range (50)", CurrentValue = false, Callback = function(v) for _, p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") then p.MaxActivationDistance = v and 50 or 10 end end end })
FarmTab:CreateToggle({ Name = "Anti-AFK", CurrentValue = false, Callback = function(v) antiAfk = v end })
FarmTab:CreateButton({ Name = "Unanchor Character", Callback = function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then r.Anchored = false end end })
FarmTab:CreateButton({ Name = "Destroy UI", Callback = function() autoFarmEnabled = false; Rayfield:Destroy() end })

-- TAB 2: MOVEMENT (25 Modules)
local MoveTab = Window:CreateTab("Movement", 4483362458)
MoveTab:CreateToggle({ Name = "Lock WalkSpeed", CurrentValue = false, Callback = function(v) walkSpeedLocked = v end })
MoveTab:CreateSlider({ Name = "WalkSpeed", Range = {16, 500}, Increment = 2, CurrentValue = 16, Callback = function(v) customWalkSpeed = v end })
MoveTab:CreateToggle({ Name = "Lock JumpPower", CurrentValue = false, Callback = function(v) jumpLocked = v end })
MoveTab:CreateSlider({ Name = "JumpPower", Range = {50, 500}, Increment = 5, CurrentValue = 50, Callback = function(v) customJump = v end })
MoveTab:CreateToggle({ Name = "Infinite Jump", CurrentValue = false, Callback = function(v) infJump = v end })
MoveTab:CreateToggle({ Name = "Noclip", CurrentValue = false, Callback = function(v) noclip = v end })
MoveTab:CreateToggle({ Name = "SpinBot", CurrentValue = false, Callback = function(v) spinBot = v end })
MoveTab:CreateSlider({ Name = "Spin Speed", Range = {1, 100}, Increment = 1, CurrentValue = 15, Callback = function(v) spinSpeed = v end })
for _, s in ipairs({16, 25, 35, 50, 75, 100, 150, 200, 250, 350, 500}) do
	MoveTab:CreateButton({ Name = "Speed -> " .. s, Callback = function() customWalkSpeed = s; walkSpeedLocked = true end })
end
for _, g in ipairs({196.2, 120, 75, 40, 15, 0}) do
	MoveTab:CreateButton({ Name = "Gravity -> " .. g, Callback = function() workspace.Gravity = g end })
end

-- TAB 3: TELEPORTS (30 Modules)
local TpTab = Window:CreateTab("Teleports", 4483362458)
TpTab:CreateButton({ Name = "Save Base Spot", Callback = function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then savedBaseCFrame = r.CFrame end end })
TpTab:CreateButton({ Name = "TP to Saved Base", Callback = function() if player.Character and savedBaseCFrame then player.Character:PivotTo(savedBaseCFrame) end end })
TpTab:CreateButton({ Name = "Tween to Sky Island", Callback = function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then task.spawn(tweenUp, r, islandCFrame, upSpeed) end end })
TpTab:CreateButton({ Name = "Reset Character", Callback = function() if player.Character then player.Character:BreakJoints() end end })
for i = 1, 10 do
	TpTab:CreateButton({ Name = "Save Slot #" .. i, Callback = function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then waypoints[i] = r.CFrame end end })
	TpTab:CreateButton({ Name = "Load Slot #" .. i, Callback = function() if player.Character and waypoints[i] then player.Character:PivotTo(waypoints[i]) end end })
end
for _, d in ipairs({ {"+25 Y", Vector3.new(0,25,0)}, {"-25 Y", Vector3.new(0,-25,0)}, {"+25 X", Vector3.new(25,0,0)}, {"-25 X", Vector3.new(-25,0,0)}, {"+25 Z", Vector3.new(0,0,25)}, {"-25 Z", Vector3.new(0,0,-25)} }) do
TpTab:CreateButton({ Name = "Nudge " .. d[1], Callback = function() if player.Character then player.Character:PivotTo(player.Character:GetPivot() + d[2]) end end })
end
-- TAB 4: VISUALS & CAMERA (25 Modules)
local VisTab = Window:CreateTab("Visuals", 4483362458)
VisTab:CreateToggle({ Name = "Rarity ESP", CurrentValue = false, Callback = function(v)
for _, o in ipairs(workspace:GetDescendants()) do
if o:GetAttribute("Rarity") then
local h = o:FindFirstChild("RarityHL")
if v and not h then local n = Instance.new("Highlight", o); n.Name = "RarityHL"; n.FillColor = Color3.fromRGB(255,170,0) elseif not v and h then h:Destroy() end
end
end
end })
VisTab:CreateToggle({ Name = "Player ESP", CurrentValue = false, Callback = function(v)
for _, p in ipairs(Players:GetPlayers()) do
if p ~= player and p.Character then
local h = p.Character:FindFirstChild("PlrHL")
if v and not h then local n = Instance.new("Highlight", p.Character); n.Name = "PlrHL"; n.FillColor = Color3.fromRGB(0,200,255) elseif not v and h then h:Destroy() end
end
end
end })
VisTab:CreateToggle({ Name = "Fullbright", CurrentValue = false, Callback = function(v) Lighting.Brightness = v and 3 or 1; Lighting.GlobalShadows = not v; Lighting.FogEnd = v and 100000 or 1000 end })
VisTab:CreateSlider({ Name = "Camera FOV", Range = {30, 120}, Increment = 1, CurrentValue = 70, Callback = function(v) cam.FieldOfView = v end })
VisTab:CreateSlider({ Name = "Max Zoom", Range = {10, 2000}, Increment = 10, CurrentValue = 128, Callback = function(v) player.CameraMaxZoomDistance = v end })
for _, fov in ipairs({50, 70, 85, 100, 120}) do VisTab:CreateButton({ Name = "FOV -> " .. fov, Callback = function() cam.FieldOfView = fov end }) end
for _, hr in ipairs({0, 6, 12, 18}) do VisTab:CreateButton({ Name = "ClockTime -> " .. hr, Callback = function() Lighting.ClockTime = hr end }) end
for _, fog in ipairs({500, 2500, 10000, 100000, 999999}) do VisTab:CreateButton({ Name = "FogEnd -> " .. fog, Callback = function() Lighting.FogEnd = fog end }) end
for _, tr in ipairs({0, 0.25, 0.5, 0.75, 1, 0}) do VisTab:CreateButton({ Name = "Transparency -> " .. tr, Callback = function()
if player.Character then for _, p in ipairs(player.Character:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Transparency = tr end end end
end }) end
-- TAB 5: DEV & DIAGNOSTICS (15 Modules)
local DevTab = Window:CreateTab("Diagnostics", 4483362458)
DevTab:CreateButton({ Name = "Print Coords", Callback = function() local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if r then print(r.CFrame) end end })
DevTab:CreateButton({ Name = "Log Rarities", Callback = function() for _, o in ipairs(workspace:GetDescendants()) do if o:GetAttribute("Rarity") then print(o.Name, o:GetAttribute("Rarity")) end end end })
DevTab:CreateButton({ Name = "Log Prompts", Callback = function() for _, p in ipairs(workspace:GetDescendants()) do if p:IsA("ProximityPrompt") then print(p.Name, p.ActionText) end end end })
DevTab:CreateButton({ Name = "FPS Booster", Callback = function() for _, o in ipairs(workspace:GetDescendants()) do if o:IsA("BasePart") then o.Material = Enum.Material.SmoothPlastic elseif o:IsA("ParticleEmitter") then o.Enabled = false end end end })
for _, hh in ipairs({0, 2, 5, 10, 15, 25, 40, 60, 80, 100, 150}) do
DevTab:CreateButton({ Name = "HipHeight -> " .. hh, Callback = function() local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.HipHeight = hh end end })
end
