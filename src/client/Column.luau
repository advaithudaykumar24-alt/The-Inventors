--!strict
-- The right side of the big menus: a column that fades from black to a colour, with a name, a smaller
-- line below it, and small dark boxes and pills for facts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Black = Color3.new()

local SIDE = 13.5 -- pixels of room on both sides

export type Column = {
	Frame: Frame,
	Name: TextLabel,
	Kind: TextLabel, -- the line below the name
	-- strength is how bright it gets, from 0 to 1. Without a colour the column is empty.
	setColor: (color: Color3?, strength: number?) -> (),
	showFloor: (shown: boolean) -> (),
}

local Column = {}

Column.Side = SIDE

local function addFade(parent: Instance, name: string, size: UDim2, position: UDim2): (Frame, UIGradient)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = Colors.White
	frame.BorderSizePixel = 0
	frame.ZIndex = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Parent = frame
	frame.Parent = parent
	return frame, fade
end

-- From x to the right side of a wide menu, above a black strip. A column with a floor has a brighter
-- part of that height at the bottom.
function Column.create(content: Frame, x: number, width: number, strip: number, floor: number): Column
	local frame = Instance.new("Frame")
	frame.Name = "Details"
	frame.Position = UDim2.fromOffset(x, Menus.Top)
	frame.Size = UDim2.new(0, width, 1, -(Menus.Top + strip + Menus.Edge))
	frame.BackgroundTransparency = 1
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundTransparency = 1
	back.ZIndex = 0
	back.Parent = frame
	local upper, upperFade = addFade(back, "Fade", UDim2.new(1, 0, 1, -floor), UDim2.new())
	local lower, lowerFade = addFade(back, "Floor", UDim2.new(1, 0, 0, floor), UDim2.new(0, 0, 1, -floor))
	frame.Parent = content

	local name = Widgets.createText(frame, "Name", UDim2.new(1, -SIDE * 2 - 34, 0, 18), UDim2.fromOffset(SIDE, 9), 15)
	name.TextXAlignment = Enum.TextXAlignment.Left
	UiStyle.fadeLetters(name)
	local kind = Widgets.createText(frame, "Kind", UDim2.new(1, -SIDE * 2 - 34, 0, 15), UDim2.fromOffset(SIDE, 26), 12.5)
	kind.TextXAlignment = Enum.TextXAlignment.Left
	return {
		Frame = frame,
		Name = name,
		Kind = kind,
		setColor = function(color: Color3?, strength: number?)
			back.Visible = color ~= nil
			if color then
				local light = strength or 0.34
				upperFade.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Black),
					ColorSequenceKeypoint.new(0.72, Black:Lerp(color, light)),
					ColorSequenceKeypoint.new(1, Black:Lerp(color, light * 0.44)),
				})
				lowerFade.Color = ColorSequence.new(Black:Lerp(color, 0.4), Black:Lerp(color, 0.5))
			end
		end,
		showFloor = function(shown: boolean)
			lower.Visible = shown
			upper.Size = UDim2.new(1, 0, 1, if shown then -floor else 0)
		end,
	}
end

-- A small black box with a thin rim in a colour.
function Column.addBox(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): Frame
	local box = Instance.new("Frame")
	box.Name = name
	box.Size = size
	box.Position = position
	box.BackgroundColor3 = Black
	box.BackgroundTransparency = 0.15
	box.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = box
	local rim = Instance.new("UIStroke")
	rim.Name = "Border"
	rim.Color = Black:Lerp(color, 0.5)
	rim.Thickness = 1.7
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = box
	box.Parent = parent
	return box
end

-- A box with an icon and a word, as wide as it needs. Call the function to fill it. Nothing hides it.
function Column.addChip(parent: Instance, name: string, position: UDim2): (text: string?, icon: string, sign: string, color: Color3) -> ()
	local box = Column.addBox(parent, name, UDim2.fromOffset(0, 26.5), position, Colors.White)
	box.AutomaticSize = Enum.AutomaticSize.X
	local symbol = UiStyle.icon(box, "star", "", 15)
	symbol.Position = UDim2.fromOffset(7, 6)
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(26, 0)
	label.Size = UDim2.fromScale(0, 1)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.TextSize = 12
	label.ZIndex = 2
	UiStyle.text(label, 1.5)
	local room = Instance.new("UIPadding")
	room.PaddingRight = UDim.new(0, 9)
	room.Parent = label
	label.Parent = box
	local rim = box:FindFirstChildOfClass("UIStroke")
	return function(text: string?, icon: string, sign: string, color: Color3)
		box.Visible = text ~= nil
		label.Text = text or ""
		UiStyle.setIcon(symbol, icon, sign)
		symbol.TextColor3 = color
		if rim then
			rim.Color = Black:Lerp(color, 0.5)
		end
	end
end

-- A pill with an icon and a number. The bright ones are blue, and the others black.
function Column.addPill(parent: Instance, name: string, size: UDim2, position: UDim2, isBright: boolean): (Frame, TextLabel)
	local pill = Column.addBox(parent, name, size, position, Colors.White)
	pill.BackgroundTransparency = 0.1
	local corner, rim = pill:FindFirstChildOfClass("UICorner"), pill:FindFirstChildOfClass("UIStroke")
	if corner then
		corner.CornerRadius = UDim.new(0.5, 0)
	end
	if rim and isBright then
		pill.BackgroundColor3 = Color3.fromRGB(20, 40, 58)
		rim.Color = Colors.White
		rim.Thickness = 2.2
		local shine = Instance.new("UIGradient")
		shine.Color = ColorSequence.new(Color3.fromRGB(48, 100, 196), Color3.fromRGB(78, 164, 216))
		shine.Parent = rim
	elseif rim then
		rim:Destroy()
	end
	local text = Widgets.createText(pill, "Label", UDim2.new(1, -36, 1, -10), UDim2.fromOffset(29, 5), 14)
	UiStyle.fadeLetters(text)
	return pill, text
end

-- A thin bar that fills up. Call the function with a share from 0 to 1.
function Column.addBar(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): (share: number) -> ()
	local track = Column.addBox(parent, name, size, position, color)
	local round = track:FindFirstChildOfClass("UICorner")
	if round then
		round.CornerRadius = UDim.new(0.5, 0)
	end
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Position = UDim2.fromOffset(3, 3)
	fill.BackgroundColor3 = Colors.White
	fill.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = fill
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(Black:Lerp(color, 0.65), color)
	shade.Parent = fill
	fill.Parent = track
	return function(share: number)
		fill.Visible = share > 0.01
		fill.Size = UDim2.new(math.clamp(share, 0, 1), -6, 1, -6)
	end
end

return Column
