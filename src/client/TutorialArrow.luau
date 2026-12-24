--!strict
-- A big cartoon arrow that floats above something and bounces, to show new players where to go.
-- It is only for show: it is built on this device, nobody else sees it, and nothing bumps into it.
--
--   local TutorialArrow = require(script.Parent.TutorialArrow)
--   TutorialArrow.pointAt(portal)     -- a part, a model or a position
--   TutorialArrow.hide()

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

export type Target = BasePart | Model | Vector3

-- Change these to change the arrow.
local FILL = Color3.fromRGB(185, 115, 15) -- it glows, so it looks much brighter than this: a warm yellow
local OUTLINE = UiStyle.Colors.Outline
local SHINE = Color3.fromRGB(255, 244, 190)
local SIZE = 1.5
local GAP = 0.8 -- studs, times SIZE, between the tip and the target at the lowest point of a bounce
local BOUNCE = 0.8 -- studs, times SIZE
local BOUNCES_PER_SECOND = 1.1
local TILT = math.rad(7) -- how far it rocks from side to side
local FULL_SIZE_WITHIN = 45 -- studs. Further away it grows, so that it can still be seen
local BIGGEST = 4 -- times its normal size
local POP_TIME = 0.45 -- seconds

-- The arrow is drawn flat, pointing down, with its tip near 0, 0. Every corner is then rounded.
local TIP = Vector2.new(0, 0.55)
local HEAD_LEFT, HEAD_RIGHT = Vector2.new(-1.35, 1.95), Vector2.new(1.35, 1.95)
local SHAFT_WIDTH, SHAFT_TOP = 0.42, 3.7

local TutorialArrow = {}

local arrow: Model? = nil
local target: Target? = nil
local shownAt = 0
local shownSize = 0

local function addPart(model: Model, className: "Part" | "WedgePart", size: Vector3, place: CFrame, color: Color3): BasePart
	local part = Instance.new(className) :: BasePart
	part.Size = size
	part.CFrame = place
	part.Color = color
	-- The fill glows, so the shade never makes it muddy.
	part.Material = if color == OUTLINE then Enum.Material.SmoothPlastic else Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = model
	return part
end

local function addLine(model: Model, from: Vector2, to: Vector2, radius: number, depth: number, color: Color3, forward: number)
	local middle, along = (from + to) / 2, to - from
	local turn = CFrame.Angles(0, 0, math.atan2(along.Y, along.X))
	addPart(model, "Part", Vector3.new(along.Magnitude, radius * 2, depth), CFrame.new(middle.X, middle.Y, forward) * turn, color)
end

-- Makes a corner or the end of a line round.
local function addDisc(model: Model, point: Vector2, radius: number, depth: number, color: Color3, forward: number)
	local place = CFrame.new(point.X, point.Y, forward) * CFrame.Angles(0, math.pi / 2, 0)
	local disc = addPart(model, "Part", Vector3.new(depth, radius * 2, radius * 2), place, color) :: Part
	disc.Shape = Enum.PartType.Cylinder
end

local function addShape(model: Model, radius: number, depth: number, color: Color3)
	addLine(model, TIP, HEAD_LEFT, radius, depth, color, 0)
	addLine(model, TIP, HEAD_RIGHT, radius, depth, color, 0)
	addLine(model, HEAD_LEFT, HEAD_RIGHT, radius, depth, color, 0)

	-- The middle of the head.
	local height, half = HEAD_RIGHT.Y - TIP.Y, HEAD_RIGHT.X
	for _, side in { -1, 1 } do
		addPart(
			model,
			"WedgePart",
			Vector3.new(depth, height, half),
			CFrame.fromMatrix(
				Vector3.new(side * half / 2, TIP.Y + height / 2, 0),
				Vector3.new(0, 0, -side),
				Vector3.new(0, -1, 0),
				Vector3.new(-side, 0, 0)
			),
			color
		)
	end

	-- The shaft: a wide piece, and a narrower one that fills the gap between its round corners.
	local bottom = HEAD_LEFT.Y
	addLine(model, Vector2.new(0, bottom), Vector2.new(0, SHAFT_TOP), SHAFT_WIDTH + radius, depth, color, 0)
	addLine(model, Vector2.new(0, bottom), Vector2.new(0, SHAFT_TOP + radius), SHAFT_WIDTH, depth, color, 0)

	for _, corner in { TIP, HEAD_LEFT, HEAD_RIGHT, Vector2.new(-SHAFT_WIDTH, SHAFT_TOP), Vector2.new(SHAFT_WIDTH, SHAFT_TOP) } do
		addDisc(model, corner, radius, depth, color, 0)
	end
end

local function build(): Model
	local model = Instance.new("Model")
	model.Name = "TutorialArrow"
	addShape(model, 0.55, 0.7, OUTLINE) -- wider but thinner, so it shows as a line round the edge
	addShape(model, 0.33, 1, FILL)
	for _, side in { -1, 1 } do -- a shine on the front and the back
		local low, high = Vector2.new(side * 0.45, 2.75), Vector2.new(side * 0.45, 3.65)
		addLine(model, low, high, 0.11, 0.06, SHINE, side * -0.5)
		addDisc(model, low, 0.11, 0.06, SHINE, side * -0.5)
		addDisc(model, high, 0.11, 0.06, SHINE, side * -0.5)
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- The middle of the top of the target, or nil while it isn't in the world.
local function getTop(item: Target): Vector3?
	if typeof(item) == "Vector3" then
		return item
	elseif not item:IsDescendantOf(Workspace) then
		return nil
	end
	local place: CFrame, size: Vector3
	if item:IsA("Model") then
		place, size = item:GetBoundingBox()
	else
		place, size = (item :: BasePart).CFrame, (item :: BasePart).Size
	end
	local up = math.abs(place.RightVector.Y) * size.X + math.abs(place.UpVector.Y) * size.Y + math.abs(place.LookVector.Y) * size.Z
	return place.Position + Vector3.new(0, up / 2, 0)
end

local function update()
	local model, item, camera = arrow, target, Workspace.CurrentCamera
	if not model or not item or not camera then
		return
	end
	local top = getTop(item)
	if not top then -- streamed out, so wait for it to come back
		model.Parent = nil
		return
	end

	local now = os.clock() - shownAt
	local toCamera = camera.CFrame.Position - top
	local size = SIZE * math.clamp(toCamera.Magnitude / FULL_SIZE_WITHIN, 1, BIGGEST)
	local lift, tilt = 0, 0
	if not GuiService.ReducedMotionEnabled then
		-- Quick at the bottom and slow at the top, like a ball.
		lift = math.abs(math.sin(now * math.pi * BOUNCES_PER_SECOND)) * BOUNCE
		tilt = math.sin(now * math.pi * BOUNCES_PER_SECOND) * TILT
		if now < POP_TIME then
			size *= math.max(TweenService:GetValue(now / POP_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out), 0.05)
		end
	end
	if math.abs(size - shownSize) > shownSize * 0.02 then
		shownSize = size
		model:ScaleTo(size)
	end

	-- Always turned towards the camera, but upright.
	local turn = math.atan2(-toCamera.X, -toCamera.Z) + math.pi
	model:PivotTo(CFrame.new(top + Vector3.new(0, (GAP + lift) * size, 0)) * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, tilt))
	model.Parent = Workspace
end

-- Shows the arrow above a part, a model or a position. Call it again to move it to the next one.
function TutorialArrow.pointAt(item: Target)
	if target == item then
		return
	end
	if not arrow then
		arrow = build()
		RunService.PreRender:Connect(update)
	end
	target = item
	shownAt = os.clock()
end

function TutorialArrow.hide()
	target = nil
	if arrow then
		arrow.Parent = nil
	end
end

return TutorialArrow
