--!strict
-- Moves the parts of heroes that turn, such as rings and gears, and the streaks of light that
-- circle the rare ones. It is only for show, so each device does it for itself, and only for
-- heroes nearby. FighterModels tags what should move.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local DRAW_DISTANCE = 110

type Moving = { Model: Model, Body: BasePart }

local spinning: { [BasePart]: Moving } = {}
local streaks: { [Trail]: Moving } = {}

local function watch(tag: string, list: { [any]: Moving })
	local function add(item: Instance)
		-- Pictures in menus hold still.
		local model = item:FindFirstAncestorOfClass("Model")
		if not model or not item:IsDescendantOf(Workspace) then
			return
		end
		-- The body can arrive a moment after the part.
		local body = model.PrimaryPart
		if not body then
			model:GetPropertyChangedSignal("PrimaryPart"):Wait()
			body = model.PrimaryPart
		end
		if body and item:IsDescendantOf(Workspace) then
			list[item] = { Model = model, Body = body }
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item)
		list[item] = nil
	end)
	for _, item in CollectionService:GetTagged(tag) do
		task.spawn(add, item)
	end
end

watch("HeroSpin", spinning)
watch("HeroStreak", streaks)

RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera or Settings.get("LowGraphics") then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()

	local parts: { BasePart }, places: { CFrame } = {}, {}
	for part, moving in spinning do
		local body = moving.Body
		-- Carried heroes are joined together, so only standing ones can turn.
		if not part.Anchored or (body.Position - eye).Magnitude > DRAW_DISTANCE then
			continue
		end
		local scale = moving.Model:GetScale()
		local pivot = part:GetAttribute("Pivot") :: Vector3
		local rest = part:GetAttribute("Rest") :: CFrame
		local turn = CFrame.fromAxisAngle(part:GetAttribute("Axis") :: Vector3, now * (part:GetAttribute("Speed") :: number))
		local place = CFrame.new(pivot) * turn * CFrame.new(-pivot) * rest
		table.insert(parts, part)
		table.insert(places, body.CFrame * (place.Rotation + place.Position * scale))
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	for trail, moving in streaks do
		local low, high = trail.Attachment0, trail.Attachment1
		if not low or not high or (moving.Body.Position - eye).Magnitude > DRAW_DISTANCE then
			continue
		end
		local scale = moving.Model:GetScale()
		local phase = trail:GetAttribute("Phase") :: number
		local angle = now * (trail:GetAttribute("Speed") :: number) + phase * 2 * math.pi
		local radius = trail:GetAttribute("Radius") :: number
		local tilt = CFrame.Angles(trail:GetAttribute("Tilt") :: number, 0, 0)
		local height = -0.4 + math.sin(now * 1.3 + phase * 6) * 1.4
		local place = tilt * Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius) + Vector3.new(0, height, 0)
		low.Position = place * scale
		high.Position = (place + Vector3.new(0, 0.3, 0)) * scale
	end
end)
