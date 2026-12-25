--!strict
-- Flat shapes made of plain frames, so there are no pictures that have to load. FoxCard, FoxEye,
-- ForestCard and Twigs draw with these. Places and sizes are shares of what a shape is in, from its top left
-- corner. They need a ScreenGui with the ZIndexBehavior Sibling: an order only counts between shapes in the
-- same thing.

local V2 = Vector2.new
local sin, cos = math.sin, math.cos

export type Spike = { Frame: Frame, Cut: UIGradient }

local Drawing = {}

Drawing.CIRCLE = UDim.new(0.5, 0)

function Drawing.draw(parent: Instance, name: string, middle: Vector2, size: Vector2, color: Color3, order: number): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.AnchorPoint = V2(0.5, 0.5)
	item.Position = UDim2.fromScale(middle.X, middle.Y)
	item.Size = UDim2.fromScale(size.X, size.Y)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.ZIndex = order
	item.Parent = parent
	return item
end

-- An empty square that moves or turns what is inside. It stays square when a card flips over.
function Drawing.createHolder(parent: Instance, name: string, middle: Vector2, size: number, order: number?): Frame
	local holder = Drawing.draw(parent, name, middle, V2(size, size), Color3.new(), order or 1)
	holder.BackgroundTransparency = 1
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	return holder
end

function Drawing.round(item: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = item
end

function Drawing.outline(item: GuiObject, thickness: number, color: Color3): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = item
	return stroke
end

function Drawing.addGradient(parent: Instance, kind: Enum.GradientType, colors: { { any } }?, clear: { { number } }?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Type = kind
	if colors then
		local points = {}
		for _, point in colors do
			table.insert(points, ColorSequenceKeypoint.new(point[1], point[2]))
		end
		gradient.Color = ColorSequence.new(points)
	end
	if clear then
		local points = {}
		for _, point in clear do
			table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
		end
		gradient.Transparency = NumberSequence.new(points)
	end
	gradient.Parent = parent
	return gradient
end

local function turnTip(cut: UIGradient, way: number, half: number)
	cut.Scale = half * 2 / 0.66 / 360
	cut.Rotation = way - 180 * cut.Scale
	cut.Offset = V2(math.round(-cos(math.rad(way))), math.round(-sin(math.rad(way)))) / 2
end

-- Cuts a triangle out of a frame. It starts in the middle of the side that faces away from way (in
-- degrees, 90 is down), and half is half of its angle there.
function Drawing.cutTip(item: Frame, way: number, half: number): UIGradient
	local cut = Drawing.addGradient(item, Enum.GradientType.Conical, nil, { { 0, 1 }, { 0.16, 1 }, { 0.17, 0 }, { 0.83, 0 }, { 0.84, 1 }, { 1, 1 } })
	turnTip(cut, way, half)
	return cut
end

-- A drop in the middle of a square holder, with its tip up. A radius of 1 fits the holder. reach is how
-- far away the tip is.
function Drawing.addDrop(holder: Frame, radius: number, reach: number, color: Color3, order: number)
	local half = math.asin(1 / reach)
	local tall = radius * (reach - 1 / reach)
	Drawing.round(Drawing.draw(holder, "Drop", V2(0.5, 0.5), V2(radius, radius) * 2, color, order), Drawing.CIRCLE)
	local tip = Drawing.draw(holder, "Tip", V2(0.5, 0.5 - radius / reach - tall / 2), V2(radius * 2 * cos(half), tall), color, order)
	Drawing.cutTip(tip, 90, math.deg(half))
end

-- A long triangle that points any way. root is the middle of its flat side, and half is half as wide as
-- that side. The shape it is in has to be square.
function Drawing.setSpike(spike: Spike, root: Vector2, way: Vector2, long: number, half: number)
	local middle = root + way * long / 2
	spike.Frame.Position = UDim2.fromScale(middle.X, middle.Y)
	spike.Frame.Size = UDim2.fromScale(half * 2, long)
	spike.Frame.Rotation = math.deg(math.atan2(way.X, -way.Y))
	turnTip(spike.Cut, 90, math.deg(math.atan(half / long)))
end

function Drawing.addSpike(parent: Instance, name: string, color: Color3, order: number): Spike
	local frame = Drawing.draw(parent, name, V2(0.5, 0.5), Vector2.zero, color, order)
	return { Frame = frame, Cut = Drawing.cutTip(frame, 90, 10) }
end

return Drawing
