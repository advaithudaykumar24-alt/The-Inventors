--!strict
-- For Iwagao Village: a deep blue sky and warm sunlight while the player's own course is there,
-- and only their own stone heads. Everyone else's are hidden, because the islands are close
-- together and the heads are as tall as a mountain. It only changes what this device draws.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local LEVEL = 1 -- in Config.Levels
local TOWN_DISTANCE = 2000 -- studs. The town has its own sky, and is this far from the islands.
local TAG = "OwnLandmark"

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")

-- The sky ---------------------------------------------------------------------------------

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "VillageGrade"
grade.Parent = Lighting

-- LowGraphics takes the atmosphere away while it is on, so remember the thing itself.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")

type Goals = { [string]: any }
local LOOK: { { Item: Instance?, Goals: Goals } } = {
	{ Item = Lighting, Goals = { ClockTime = 15.2, Brightness = 3.4, ColorShift_Top = Color3.fromRGB(70, 44, 12), OutdoorAmbient = Color3.fromRGB(98, 96, 112) } },
	{ Item = atmosphere, Goals = { Color = Color3.fromRGB(120, 180, 255), Decay = Color3.fromRGB(90, 130, 220), Density = 0.24 } },
	{ Item = grade, Goals = { Saturation = 0.14, Contrast = 0.05, TintColor = Color3.fromRGB(255, 249, 238) } },
}
local normal: { [Instance]: Goals } = {}
for _, look in LOOK do
	if look.Item then
		local before: Goals = {}
		for property in look.Goals do
			before[property] = (look.Item :: any)[property]
		end
		normal[look.Item] = before
	end
end

local isOn = false
local function updateSky()
	local camera = Workspace.CurrentCamera
	local isHome = camera ~= nil and (camera.CFrame.Position * Vector3.new(1, 0, 1)).Magnitude < TOWN_DISTANCE
	local shouldBeOn = isHome and player:GetAttribute("PlayLevel") == LEVEL
	if shouldBeOn == isOn then
		return
	end
	isOn = shouldBeOn
	for _, look in LOOK do
		if look.Item then
			TweenService:Create(look.Item, TweenInfo.new(1), if isOn then look.Goals else normal[look.Item]):Play()
		end
	end
end

-- Other players' stone heads ---------------------------------------------------------------

local paused: { [Instance]: boolean } = {} -- effects that this script turned off

local function islandOf(item: Instance): string?
	while item.Parent and item.Parent ~= map do
		item = item.Parent
	end
	return if item.Parent == map then item.Name else nil
end

local function show(item: Instance, isMine: boolean)
	if item:IsA("BasePart") then
		-- On the player's own island, low graphics decides.
		if not isMine then
			item.LocalTransparencyModifier = 1
		elseif not Settings.get("LowGraphics") then
			item.LocalTransparencyModifier = 0
		end
	elseif item:IsA("ParticleEmitter") or item:IsA("Light") then
		if not isMine and (item :: any).Enabled then
			paused[item] = true
			;(item :: any).Enabled = false
		elseif isMine and paused[item] then
			paused[item] = nil
			;(item :: any).Enabled = not Settings.get("LowGraphics")
		end
	elseif item:IsA("SurfaceGui") then
		item.Enabled = isMine
	end
end

local function update(landmark: Instance)
	local isMine = islandOf(landmark) == player:GetAttribute("Island")
	for _, item in landmark:GetDescendants() do
		show(item, isMine)
	end
end

local links: { [Instance]: RBXScriptConnection } = {}
local function add(landmark: Instance)
	if not landmark:IsDescendantOf(Workspace) or links[landmark] then
		return
	end
	-- Its parts load and unload as the player travels.
	links[landmark] = landmark.DescendantAdded:Connect(function(item)
		show(item, islandOf(landmark) == player:GetAttribute("Island"))
	end)
	update(landmark)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(landmark)
	local link = links[landmark]
	if link then
		link:Disconnect()
		links[landmark] = nil
	end
	for item in paused do
		if not item:IsDescendantOf(game) then
			paused[item] = nil
		end
	end
end)

local function updateAll()
	for _, landmark in CollectionService:GetTagged(TAG) do
		add(landmark)
		update(landmark)
	end
end
player:GetAttributeChangedSignal("Island"):Connect(updateAll)
Settings.onChanged("LowGraphics", function()
	task.defer(updateAll) -- after LowGraphics has shown everything again
end)
updateAll()

while true do
	updateSky()
	task.wait(0.5)
end
