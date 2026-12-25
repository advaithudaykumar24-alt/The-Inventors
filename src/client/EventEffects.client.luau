--!strict
-- Shows the event that is coming or on: a banner with a countdown, a tint, and what drifts
-- through the air. For show only. EventService on the server decides everything.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local TEXTURES = "rbxasset://textures/particles/"
local FADE = 1.2 -- seconds for the tint
local ICE = 0.45 -- how shiny icy platforms are

local player = Players.LocalPlayer

----------------------------------------------------------------------
-- The banner, under the goal
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "EventBanner"
gui.ResetOnSpawn = false
local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 94)
banner.Size = UDim2.new(0.42, 0, 0, 36)
banner.TextScaled = true
banner.Visible = false
UiStyle.box(banner, UiStyle.Colors.Purple, 14)
UiStyle.text(banner)
local padding = Instance.new("UIPadding")
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
padding.Parent = banner
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 21
limit.Parent = banner
banner.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function getEvent(attribute: string)
	local name = Workspace:GetAttribute(attribute)
	for _, event in Config.Events.List do
		if event.Name == name then
			return event
		end
	end
	return nil
end

local lastSecond = -1
local function updateBanner()
	local event = getEvent("Event")
	local startsAt, endsAt = Workspace:GetAttribute("EventStartsAt"), Workspace:GetAttribute("EventEndsAt")
	banner.Visible = event ~= nil
	if not event or type(startsAt) ~= "number" or type(endsAt) ~= "number" then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local isOn = now >= startsAt
	local left = math.max(math.ceil((if isOn then endsAt else startsAt) - now), 0)
	banner.BackgroundColor3 = event.Color
	banner.Text = if isOn then `{event.Name}: {event.About}  {left}s` else `{event.Name} in {left}!`
	-- Bounces for each second of the countdown, and when it starts.
	if left ~= lastSecond and (not isOn or left == Config.Events.Length) then
		UiStyle.pop(banner)
	end
	lastSecond = left
end

----------------------------------------------------------------------
-- The look of each event
----------------------------------------------------------------------
type Drift = { Texture: string, Color: Color3, Color2: Color3, Size: number, Rate: number, Life: number, Speed: number, Pull: Vector3, Height: number, Direction: Enum.NormalId, Fade: number, Stretch: number? }
local LOOKS: { [string]: { Tint: Color3, Drifts: { Drift } } } = {
	["Gravity Surge"] = {
		Tint = Color3.fromRGB(232, 215, 255),
		Drifts = {
			{ Texture = "sparkles_main.dds", Color = Color3.fromRGB(225, 180, 255), Color2 = Color3.fromRGB(140, 110, 255), Size = 0.7, Rate = 60, Life = 4, Speed = 9, Pull = Vector3.new(0, 3, 0), Height = -14, Direction = Enum.NormalId.Top, Fade = 0.1 },
			{ Texture = "SquareParticle.png", Color = Color3.fromRGB(170, 120, 255), Color2 = Color3.fromRGB(120, 200, 255), Size = 0.28, Rate = 40, Life = 5, Speed = 6, Pull = Vector3.new(0, 2, 0), Height = -14, Direction = Enum.NormalId.Top, Fade = 0.2 },
		},
	},
	["Spirit Storm"] = {
		Tint = Color3.fromRGB(205, 245, 240),
		Drifts = {
			-- Wisps with a tail, flying across.
			{ Texture = "explosion01_implosion_main.dds", Color = Color3.fromRGB(190, 255, 240), Color2 = Color3.fromRGB(90, 200, 255), Size = 1.5, Rate = 26, Life = 4, Speed = 12, Pull = Vector3.new(7, 5, 0), Height = 14, Direction = Enum.NormalId.Bottom, Fade = 0.25, Stretch = 1.2 },
			{ Texture = "sparkles_main.dds", Color = Color3.fromRGB(255, 255, 255), Color2 = Color3.fromRGB(110, 255, 225), Size = 0.6, Rate = 45, Life = 4, Speed = 5, Pull = Vector3.new(5, 0, 2), Height = 14, Direction = Enum.NormalId.Bottom, Fade = 0.1 },
		},
	},
	["Slippery Course"] = {
		Tint = Color3.fromRGB(215, 235, 255),
		Drifts = {
			{ Texture = "SquareParticle.png", Color = Color3.fromRGB(255, 255, 255), Color2 = Color3.fromRGB(225, 242, 255), Size = 0.26, Rate = 110, Life = 5, Speed = 8, Pull = Vector3.new(1.5, -1, 1), Height = 18, Direction = Enum.NormalId.Bottom, Fade = 0.05 },
			{ Texture = "sparkles_main.dds", Color = Color3.fromRGB(170, 225, 255), Color2 = Color3.fromRGB(255, 255, 255), Size = 0.5, Rate = 25, Life = 4, Speed = 5, Pull = Vector3.new(1, -1, 0), Height = 18, Direction = Enum.NormalId.Bottom, Fade = 0.1 },
		},
	},
}

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "EventTint"
tint.Parent = Lighting

local areas: { [BasePart]: number } = {} -- follow the camera, at this height from it
local shiny: { [BasePart]: number } = {} -- icy platforms, with how shiny they were

local function clear()
	for area in areas do
		-- What is already in the air fades by itself.
		for _, emitter in area:GetChildren() do
			(emitter :: ParticleEmitter).Enabled = false
		end
		task.delay(6, area.Destroy, area)
	end
	table.clear(areas)
	for part, before in shiny do
		part.Reflectance = before
	end
	table.clear(shiny)
end

local function addDrift(drift: Drift)
	local area = Instance.new("Part")
	area.Name = "EventAir"
	area.Anchored = true
	area.CanCollide, area.CanTouch, area.CanQuery = false, false, false
	area.CastShadow = false
	area.Transparency = 1
	area.Size = Vector3.new(90, 1, 90)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURES .. drift.Texture
	emitter.Color = ColorSequence.new(drift.Color, drift.Color2)
	emitter.Size = NumberSequence.new(drift.Size, drift.Size * 0.6)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, drift.Fade),
		NumberSequenceKeypoint.new(0.75, drift.Fade),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = if GuiService.ReducedMotionEnabled then drift.Rate / 3 else drift.Rate
	emitter.Lifetime = NumberRange.new(drift.Life * 0.7, drift.Life)
	emitter.Speed = NumberRange.new(drift.Speed * 0.6, drift.Speed)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Acceleration = drift.Pull
	emitter.EmissionDirection = drift.Direction
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	if drift.Stretch then
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Squash = NumberSequence.new(drift.Stretch)
	end
	emitter.Parent = area
	areas[area] = drift.Height
	area.Parent = Workspace
end

local function polish()
	if Workspace:GetAttribute("ActiveEvent") ~= "Slippery Course" then
		return
	end
	local map = Workspace:FindFirstChild("Map")
	local island = map and map:FindFirstChild(player:GetAttribute("Island") or "")
	local course = island and island:FindFirstChild("Course")
	if course then
		local function polishPart(part: Instance)
			if part:IsA("BasePart") and not shiny[part] then
				shiny[part] = part.Reflectance
				part.Reflectance = ICE
			end
		end
		for _, part in course:GetChildren() do
			if string.match(part.Name, "^Step%d") then
				polishPart(part)
			end
		end
		for _, part in CollectionService:GetTagged("Rooftop") do
			if part:IsDescendantOf(course) then
				polishPart(part)
			end
		end
	end
end

local function update()
	clear()
	local look = LOOKS[Workspace:GetAttribute("ActiveEvent") or ""]
	local low = Settings.get("LowGraphics")
	local color = if look and not low then look.Tint else Color3.new(1, 1, 1)
	TweenService:Create(tint, TweenInfo.new(FADE), { TintColor = color }):Play()
	if look and not low then
		for _, drift in look.Drifts do
			addDrift(drift)
		end
	end
	polish() -- also in low graphics, because it shows what is slippery
end
Workspace:GetAttributeChangedSignal("ActiveEvent"):Connect(update)
Settings.onChanged("LowGraphics", update)
update()

RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then -- not into a cutscene
		-- Ahead of the camera, where most of it can be seen.
		local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local middle = camera.CFrame.Position + ahead * 25
		for area, height in areas do
			area.CFrame = CFrame.new(middle + Vector3.new(0, height, 0))
		end
	end
end)

while true do
	updateBanner()
	polish() -- the course can load or change during the event
	task.wait(0.1)
end
