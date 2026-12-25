--!strict
-- What abilities do to racers in a race, for show only: the red signs before a hit, traps on the track, hits,
-- blocked hits, masks over the screen and platforms that aren't there. The server decides everything in
-- Server/Race and says it through Shared.Race.RaceEvent. What the ability of a hero looks like is in
-- PowerEffects, and PlayerAnimator plays it for the one who uses it.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceFolder = Shared:WaitForChild("Race")
local RaceMath = require(RaceFolder:WaitForChild("RaceMath"))
local HeroPowers = require(Shared:WaitForChild("Simulation"):WaitForChild("HeroPowers"))
local PowerEffects = require(script.Parent:WaitForChild("PowerEffects"))
local event = RaceFolder:WaitForChild("RaceEvent") :: RemoteEvent

local V = Vector3.new
local WARNING_RING = 3.2 -- studs, of the sign under a rival's feet
local player = Players.LocalPlayer

local function getEntry(index: number): Instance?
	local races = Workspace:FindFirstChild("Race")
	local track = races and races:FindFirstChild("Track")
	local list = track and track:FindFirstChild("Racers")
	return list and list:FindFirstChild(tostring(index))
end

-- The body of a racer, by their number in the race.
local function getRoot(index: number): BasePart?
	local entry = getEntry(index)
	local userId = entry and entry:GetAttribute("UserId")
	local character: Instance? = nil
	if type(userId) == "number" and userId ~= 0 then
		local racer = Players:GetPlayerByUserId(userId)
		character = racer and racer.Character
	else
		for _, bot in CollectionService:GetTagged("RaceBot") do
			if bot:GetAttribute("Racer") == index then
				character = bot
			end
		end
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isMe(index: number): boolean
	local entry = getEntry(index)
	return entry ~= nil and entry:GetAttribute("UserId") == player.UserId
end

local function getPower(index: number, id: string): number
	local entry = getEntry(index)
	local userId = entry and entry:GetAttribute("UserId")
	local owner: Instance? = if type(userId) == "number" and userId ~= 0 then Players:GetPlayerByUserId(userId) else nil
	for slot = 1, 3 do
		local hero, power = nil, 0
		if owner then
			hero, power = HeroPowers.getHero(owner, slot)
		end
		if hero == id then
			return power
		end
	end
	return 0
end

----------------------------------------------------------------------
-- Masks: the screen goes dark, but for two holes. Never fully, so nobody has to stand still.
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "RaceMask"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -5 -- below every button
gui.Enabled = false
local mask = Instance.new("CanvasGroup")
mask.Size = UDim2.fromScale(1, 1)
mask.BackgroundTransparency = 1
mask.GroupTransparency = 1
mask.Parent = gui
local MASK, MASK_EDGE = Color3.fromRGB(28, 14, 40), Color3.fromRGB(186, 108, 255)
-- The holes are made by thick rims of big round frames, which cover everything around them.
local HOLE = 0.34 -- of the height of the screen, half as wide as each hole
local rims: { UIStroke } = {}
for _, side in { -1, 1 } do
	local half = Instance.new("Frame")
	half.Size = UDim2.fromScale(0.5, 1)
	half.Position = UDim2.fromScale(if side < 0 then 0 else 0.5, 0)
	half.BackgroundTransparency = 1
	half.ClipsDescendants = true
	half.Parent = mask
	for index = 1, 2 do
		local hole = Instance.new("Frame")
		hole.AnchorPoint = Vector2.new(0.5, 0.5)
		hole.Position = UDim2.fromScale(if side < 0 then 0.56 else 0.44, 0.5)
		hole.Size = UDim2.fromScale(HOLE * 2, HOLE * 2)
		hole.SizeConstraint = Enum.SizeConstraint.RelativeYY
		hole.BackgroundTransparency = 1
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = hole
		local rim = Instance.new("UIStroke")
		rim.BorderStrokePosition = Enum.BorderStrokePosition.Outer
		rim.Color = if index == 1 then MASK else MASK_EDGE
		rim.Transparency = if index == 1 then 0.06 else 0.1
		rim.Parent = hole
		table.insert(rims, rim)
		hole.Parent = half
	end
end
gui.Parent = player:WaitForChild("PlayerGui")
local function fitMask()
	for index, rim in rims do
		rim.Thickness = if index % 2 == 1 then gui.AbsoluteSize.X else 5
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitMask)
fitMask()

local maskedUntil = 0
local function wearMask(time_: number)
	maskedUntil = math.max(maskedUntil, os.clock() + time_)
	if gui.Enabled then
		return
	end
	gui.Enabled = true
	TweenService:Create(mask, TweenInfo.new(0.25), { GroupTransparency = 0 }):Play()
	while os.clock() < maskedUntil and player:GetAttribute("Racing") do
		task.wait(0.05)
	end
	local away = TweenService:Create(mask, TweenInfo.new(0.35), { GroupTransparency = 1 })
	away:Play()
	away.Completed:Wait()
	gui.Enabled = os.clock() < maskedUntil
end

----------------------------------------------------------------------
-- False platforms, only on the screens of the ones who were hit. Nobody can stand on them, and they shimmer
-- a little, so looking twice helps.
----------------------------------------------------------------------
local function showFakes(root: BasePart, count: number, time_: number)
	local ground = root:GetAttribute("GroundY")
	local level = (if type(ground) == "number" then ground else root.Position.Y) - 3
	local fakes: { BasePart } = {}
	for index = 1, count do
		local side = (if index % 2 == 0 then 1 else -1) * (8 + index * 3)
		local roof = Instance.new("Part")
		roof.Name = "FakeRoof"
		roof.Anchored = true
		roof.CanCollide, roof.CanQuery, roof.CanTouch = false, false, false
		roof.CastShadow = false
		roof.Size = V(13, 1.4, 11)
		roof.Material = Enum.Material.Slate
		roof.Color = Color3.fromRGB(74, 82, 128)
		roof.CFrame = CFrame.new(math.clamp(root.Position.X + side, -40, 40), level - 0.7 + index * 0.6, root.Position.Z - 14 - index * 21)
		roof.Parent = Workspace
		local edge = Instance.new("SelectionBox")
		edge.Adornee = roof
		edge.LineThickness = 0.05
		edge.Color3 = Color3.fromRGB(140, 116, 255)
		edge.Transparency = 0.5
		edge.Parent = roof
		table.insert(fakes, roof)
	end
	local passed = 0
	while passed < time_ and player:GetAttribute("Racing") do
		passed += RunService.PreRender:Wait()
		for index, roof in fakes do
			roof.Transparency = 0.12 + math.abs(math.sin(passed * 3 + index)) * 0.3
		end
	end
	for _, roof in fakes do
		roof:Destroy()
	end
end

----------------------------------------------------------------------
-- What the server says
----------------------------------------------------------------------
-- A short shake of the player's own camera.
local function shake(strong: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local before = humanoid.CameraOffset
	local passed = 0
	while passed < 0.3 do
		passed += RunService.PreRender:Wait()
		local left = (1 - passed / 0.3) * strong
		humanoid.CameraOffset = before + V(math.sin(passed * 90) * left, math.cos(passed * 70) * left, 0)
	end
	humanoid.CameraOffset = before
end

local MESSAGES: { [string]: (...any) -> () } = {
	Cast = function(_: number, _: string, targets: { number }, warning: number)
		for _, index in targets do
			local root = getRoot(index)
			if root and warning > 0 then
				PowerEffects.warn(root, WARNING_RING, warning)
			end
		end
	end,
	Trap = function(_: number, id: string, at: Vector3, radius: number, lasts: number)
		local ends = os.clock() + lasts
		PowerEffects.trap(id, at, radius, function()
			return os.clock() < ends and player:GetAttribute("Racing") == true
		end)
	end,
	Hit = function(target: number, attacker: number, id: string, share: number)
		local root, from = getRoot(target), getRoot(attacker)
		if not root then
			return
		end
		local ability = RaceMath.getAbility(id, getPower(attacker, id))
		local long = math.max(if ability.Slow or ability.Blind or ability.Fakes then ability.Duration or 0 else 0, ability.Stun or 0, ability.Silence or 0, 0.4) * share
		PowerEffects.strike(id, root, long, if from then from.Position else root.Position + V(0, 0, 8))
		if isMe(target) then
			task.spawn(shake, if ability.Push or ability.Stun then 0.35 else 0.16)
			if ability.Blind then
				task.spawn(wearMask, long)
			end
			if ability.Fakes then
				task.spawn(showFakes, root, ability.Fakes, long)
			end
		end
	end,
	Miss = function(target: number, reason: string)
		local root = getRoot(target)
		if root and reason ~= "Shield" then
			PowerEffects.block(root)
		end
	end,
}

event.OnClientEvent:Connect(function(kind: string, ...: any)
	local show = MESSAGES[kind]
	if show then
		show(...)
	end
end)
