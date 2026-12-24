--!strict
-- What fills a hero card, so it never looks empty. Behind the hero: a bright picture in the colours of its
-- rarity, with rays of light that turn slowly. In front of it: a shade for its name to stand on, sparkles for
-- the rarer ones, and a shine that sweeps over the rarest. HeroCards puts this under the neon edge and the
-- comic dots of NeonBox. A big hero without a card gets light behind it. For show only.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local HEAD = Vector2.new(0, -0.12) -- where the light comes from, from the middle of the card
local RAYS = 11
local RAY_SPEED = 7 -- degrees a second
local RIM = 2.5 -- pixels, the neon edge of a button, which is inside it. Around other boxes it is outside.
local SHINE_TIME, SHINE_SHARE = 4.5, 0.3 -- seconds between two shines, and the part of it that one takes
local OFF = 0.45 -- how bright a card is with the light off. The black shape in front has to stay visible.
local MANY = 6 -- with more cards than this on screen, only half of them move in each frame

-- From the light behind the hero's head to the corners, and the shade under its name.
export type Look = { Light: Color3, Main: Color3, Deep: Color3, Shade: Color3, Sparkles: number, Shine: boolean }
local LOOKS: { [string]: Look } = {
	Rare = { Light = rgb(206, 250, 255), Main = rgb(60, 192, 255), Deep = rgb(26, 84, 236), Shade = rgb(6, 20, 84), Sparkles = 0, Shine = false },
	Epic = { Light = rgb(255, 214, 255), Main = rgb(228, 92, 255), Deep = rgb(106, 36, 230), Shade = rgb(40, 6, 92), Sparkles = 1, Shine = false },
	Legendary = { Light = rgb(255, 252, 210), Main = rgb(255, 206, 44), Deep = rgb(246, 112, 12), Shade = rgb(102, 34, 2), Sparkles = 2, Shine = true },
	Ascendant = { Light = rgb(255, 226, 178), Main = rgb(255, 104, 52), Deep = rgb(216, 12, 62), Shade = rgb(84, 2, 26), Sparkles = 3, Shine = true },
	Arcane = { Light = rgb(240, 255, 210), Main = rgb(88, 242, 148), Deep = rgb(0, 152, 172), Shade = rgb(0, 50, 66), Sparkles = 3, Shine = true },
	Secret = { Light = rgb(255, 255, 255), Main = rgb(255, 190, 215), Deep = rgb(120, 60, 110), Shade = rgb(24, 8, 26), Sparkles = 3, Shine = true },
}
-- For a hero that nobody knows yet. None of the colours above, so it gives nothing away.
LOOKS.Mystery = { Light = rgb(198, 196, 255), Main = rgb(92, 88, 206), Deep = rgb(34, 28, 104), Shade = rgb(12, 9, 42), Sparkles = 2, Shine = true }
local PICKED: Look = { Light = rgb(255, 190, 180), Main = rgb(246, 70, 60), Deep = rgb(170, 12, 26), Shade = rgb(70, 0, 8), Sparkles = 0, Shine = false }

-- Where the sparkles are, and how big, as a share of the card.
local SPARKLES = { { 0.13, 0.4, 0.3 }, { 0.88, 0.52, 0.26 }, { 0.8, 0.2, 0.2 } }

-- The same behind a big hero, as a share of its light.
local BIG_SPARKLES = { { 0.12, 0.34, 0.15 }, { 0.87, 0.2, 0.12 }, { 0.92, 0.62, 0.16 }, { 0.16, 0.74, 0.1 } }
local BACKDROP_AT = 0.37 -- how far down the middle of that light is, behind the hero's chest

export type State = "On" | "Off" | "Picked"
export type Art = {
	-- Off is for a hero that isn't found yet, and Picked for one to sell. Call it after the neon changes,
	-- because it gives the dots a colour that fits.
	setState: (state: State) -> (),
	place: (item: GuiObject, standOut: number) -> (), -- inside the edge, and that share of the card above it
	addStrip: () -> (), -- dark, behind words in the top left corner
	whiten: (share: number) -> (), -- fills it with white light, from 0 to 1
	destroy: () -> (),
}

export type Backdrop = {
	setFound: (found: boolean) -> (), -- only a weak glow behind a hero that isn't found yet
	destroy: () -> (),
}

type Moving = { Box: GuiObject, Parents: { GuiBase2d }, Fan: UIGradient, Shine: UIGradient?, Sparkles: { Frame }, Sizes: { UDim2 }, Shift: number, IsOn: boolean, Sparkling: boolean }
local moving: { [Art | Backdrop]: Moving } = {}

local CardArt = {}

local function points(...: { number }): NumberSequence
	local list = {}
	for _, point in { ... } do
		table.insert(list, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(list)
end

-- Puts something that far inside the edge of a box. Buttons have padding, which doesn't count.
local function cover(item: GuiObject, box: GuiObject, inset: number)
	local left, top, right, bottom = inset, inset, inset, inset
	local padding = box:FindFirstChildOfClass("UIPadding")
	if padding then
		left -= padding.PaddingLeft.Offset
		top -= padding.PaddingTop.Offset
		right -= padding.PaddingRight.Offset
		bottom -= padding.PaddingBottom.Offset
	end
	item.Position = UDim2.fromOffset(left, top)
	item.Size = UDim2.new(1, -left - right, 1, -top - bottom)
end

-- Round corners that fit into those of the box.
local function addCorner(item: GuiObject, box: GuiObject, inset: number)
	local corner = box:FindFirstChildOfClass("UICorner")
	if corner then
		local copy = corner:Clone()
		copy.CornerRadius -= UDim.new(0, inset)
		copy.Parent = item
	end
end

-- A sheet with the shape of the box, that far inside its edge.
local function addSheet(box: GuiObject, name: string, inset: number, order: number): (Frame, UIGradient)
	local sheet = Instance.new("Frame")
	sheet.Name = name
	sheet.BorderSizePixel = 0
	sheet.BackgroundColor3 = WHITE
	sheet.ZIndex = order
	cover(sheet, box, inset)
	addCorner(sheet, box, inset)
	local fade = Instance.new("UIGradient")
	fade.Parent = sheet
	sheet.Parent = box
	return sheet, fade
end

-- Rays of light, from the middle of a sheet to its edges. Turn the gradient to move them.
local function makeRays(fan: UIGradient)
	fan.Type = Enum.GradientType.Conical
	fan.TileMode = Enum.GradientTileMode.Repeat
	fan.Scale = 1 / RAYS
	fan.Transparency = points({ 0, 1 }, { 0.12, 0.4 }, { 0.5, 0.4 }, { 0.62, 1 }, { 1, 1 })
end

-- A glint of light: two thin lines that cross, brightest in the middle.
local function addSparkle(box: GuiObject, x: number, y: number, size: UDim2): Frame
	local sparkle = Instance.new("Frame")
	sparkle.Name = "Sparkle"
	sparkle.AnchorPoint = Vector2.new(0.5, 0.5)
	sparkle.Position = UDim2.fromScale(x, y)
	sparkle.Size = size
	sparkle.BackgroundTransparency = 1
	sparkle.ZIndex = 2
	for index = 1, 2 do
		local line = Instance.new("Frame")
		line.Name = "Line"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Size = if index == 1 then UDim2.fromScale(1, 0.13) else UDim2.fromScale(0.13, 1)
		line.BackgroundColor3 = WHITE
		line.BorderSizePixel = 0
		line.ZIndex = 2 -- also needed here, because the hotbar has one order for everything on it
		local fade = Instance.new("UIGradient")
		fade.Rotation = if index == 1 then 0 else 90
		fade.Transparency = points({ 0, 1 }, { 0.36, 0.45 }, { 0.5, 0 }, { 0.64, 0.45 }, { 1, 1 })
		fade.Parent = line
		line.Parent = sparkle
	end
	sparkle.Parent = box
	return sparkle
end

-- Call this before anything else is put in the box.
function CardArt.fill(box: GuiObject, rarity: string): Art
	local look = LOOKS[rarity] or LOOKS.Rare
	local added: { Instance } = {}
	local edge = if box:IsA("GuiButton") then RIM else 0 -- as in UiStyle.box

	local sky, blend = addSheet(box, "Sky", 0, 1)
	blend.Type = Enum.GradientType.Radial
	blend.Offset = HEAD
	blend.Scale = 1.25

	local rays, fan = addSheet(box, "Rays", 0, 1)
	makeRays(fan)
	fan.Offset = HEAD

	local halo, glow = addSheet(box, "Halo", 0, 1)
	glow.Type = Enum.GradientType.Radial
	glow.Offset = HEAD
	glow.Scale = 0.9
	glow.Transparency = points({ 0, 0 }, { 0.4, 0.35 }, { 1, 1 })

	-- A thin line of light inside the neon edge, like the edge of glass.
	local glass, clear = addSheet(box, "Glass", edge, 1)
	glass.BackgroundTransparency = 1
	clear:Destroy()
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	line.Color = WHITE
	line.Thickness = 1
	local lineFade = Instance.new("UIGradient")
	lineFade.Rotation = 65
	lineFade.Transparency = points({ 0, 0.05 }, { 0.4, 0.55 }, { 1, 0.85 })
	lineFade.Parent = line
	line.Parent = glass

	local shade, dark = addSheet(box, "Shade", edge, 2)
	dark.Rotation = 90
	dark.Transparency = points({ 0, 1 }, { 0.6, 1 }, { 0.82, 0.4 }, { 1, 0.05 })

	local sparkles: { Frame }, sizes: { UDim2 } = {}, {}
	for index = 1, look.Sparkles do
		local size = UDim2.fromScale(SPARKLES[index][3], SPARKLES[index][3])
		local sparkle = addSparkle(box, SPARKLES[index][1], SPARKLES[index][2], size)
		table.insert(sparkles, sparkle)
		table.insert(sizes, size)
		table.insert(added, sparkle)
	end

	local shine: UIGradient? = nil
	if look.Shine then
		local sheen, band = addSheet(box, "Sheen", 0, 2)
		band.Rotation = 25
		band.Offset = Vector2.new(-1.5, 0)
		band.Transparency = points({ 0, 1 }, { 0.38, 1 }, { 0.5, 0.5 }, { 0.62, 1 }, { 1, 1 })
		shine = band
		table.insert(added, sheen)
	end
	for _, item in { sky, rays, halo, glass, shade } do
		table.insert(added, item)
	end

	local art = {} :: Art
	local state: Moving = {
		Box = box,
		Parents = NeonBox.getParents(box),
		Fan = fan,
		Shine = shine,
		Sparkles = sparkles,
		Sizes = sizes,
		Shift = math.random() * 60, -- so they don't all move together
		IsOn = true,
		Sparkling = true,
	}
	function art.setState(name)
		local now = if name == "Picked" then PICKED else look
		local light = if name == "Off" then OFF else 1
		local function dim(color: Color3): Color3
			return BLACK:Lerp(color, light)
		end
		blend.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, dim(now.Light:Lerp(now.Main, if light < 1 then 1 else 0.25))),
			ColorSequenceKeypoint.new(0.45, dim(now.Main)),
			ColorSequenceKeypoint.new(1, dim(now.Deep)),
		})
		shade.BackgroundColor3 = dim(now.Shade)
		halo.BackgroundColor3 = now.Light
		rays.BackgroundColor3 = now.Light
		-- The dots of NeonBox are almost black, which looks dirty on a bright card.
		local dots = box:FindFirstChild("Dots")
		for _, item in if dots then dots:GetDescendants() else {} do
			if item:IsA("UIGradient") then
				item.Color = ColorSequence.new(dim(now.Main:Lerp(now.Deep, 0.3)), dim(now.Deep:Lerp(BLACK, 0.15)))
			end
		end
		state.IsOn, state.Sparkling = light == 1, name == "On"
		rays.Visible, halo.Visible, glass.Visible = state.IsOn, state.IsOn, state.IsOn
		for _, sparkle in sparkles do
			sparkle.Visible = state.Sparkling
		end
	end
	function art.place(item, standOut)
		cover(item, box, edge)
		item.Position -= UDim2.new(0, 0, standOut, edge)
		item.Size += UDim2.new(0, 0, standOut, edge)
		addCorner(item, box, edge) -- or it would cover the round corners of the edge
	end
	function art.addStrip()
		local strip = Instance.new("Frame")
		strip.Name = "Strip"
		strip.BorderSizePixel = 0
		strip.BackgroundColor3 = look.Shade:Lerp(BLACK, 0.4)
		strip.Position = UDim2.fromOffset(edge, edge)
		strip.Size = UDim2.new(0.56, 0, 0, 18)
		strip.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = strip
		local fade = Instance.new("UIGradient")
		fade.Transparency = points({ 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 })
		fade.Parent = strip
		strip.Parent = box
		table.insert(added, strip)
	end
	local flash: Frame? = nil
	function art.whiten(share)
		local sheet = flash
		if not sheet then
			sheet = addSheet(box, "Flash", 0, 3)
			table.insert(added, sheet)
			flash = sheet
		end
		sheet.BackgroundTransparency = 1 - share
	end
	function art.destroy()
		moving[art] = nil
		for _, item in added do
			item:Destroy()
		end
	end
	art.setState("On")
	moving[art] = state
	box.Destroying:Connect(function()
		moving[art] = nil
	end)
	return art
end

-- A dark colour of a rarity, for a hero whose own colours haven't loaded yet.
function CardArt.getShade(rarity: string): Color3
	return (LOOKS[rarity] or LOOKS.Rare).Shade
end

-- Light behind a big hero that has no card, with the sign of its role. Icon and sign are as in UiStyle.icon.
-- Call it before the hero is put in the same place.
function CardArt.addBackdrop(parent: GuiObject, rarity: string, icon: string, sign: string): Backdrop
	local look = LOOKS[rarity] or LOOKS.Rare
	local holder = Instance.new("Frame")
	holder.Name = "Backdrop"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, BACKDROP_AT)
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = holder

	-- A gradient that fades out from the middle, on a sheet as big as the holder.
	local function addLight(sheet: GuiObject, name: string, transparency: NumberSequence)
		sheet.Name = name
		sheet.Size = UDim2.fromScale(1, 1)
		sheet.BorderSizePixel = 0
		local fade = Instance.new("UIGradient")
		fade.Type = Enum.GradientType.Radial
		fade.Transparency = transparency
		fade.Parent = sheet
		sheet.Parent = holder
	end
	local glow = Instance.new("Frame")
	glow.BackgroundColor3 = look.Light
	addLight(glow, "Glow", points({ 0, 0.15 }, { 0.35, 0.45 }, { 1, 1 }))
	-- As a group, so that the rays can fade out too.
	local group = Instance.new("CanvasGroup")
	group.BackgroundTransparency = 1
	addLight(group, "RayGroup", points({ 0, 0.1 }, { 0.5, 0.45 }, { 1, 1 }))
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.Size = UDim2.fromScale(1, 1)
	rays.BorderSizePixel = 0
	rays.BackgroundColor3 = look.Light
	local fan = Instance.new("UIGradient")
	makeRays(fan)
	fan.Parent = rays
	rays.Parent = group

	-- As a group too, or the piece that fills the shield (see UiStyle) would show through.
	local faint = Instance.new("CanvasGroup")
	faint.Name = "EmblemGroup"
	faint.AnchorPoint = Vector2.new(0.5, 0.5)
	faint.Position = UDim2.fromScale(0.5, 0.5)
	faint.Size = UDim2.fromOffset(260, 260) -- with room for its corners, because a group cuts them off
	faint.BackgroundTransparency = 1
	faint.GroupTransparency = 0.72
	faint.ZIndex = 2
	faint.Parent = holder
	local emblem = UiStyle.icon(faint, icon, sign, 90, look.Light)
	emblem.Name = "Emblem"
	emblem.AnchorPoint = Vector2.new(0.5, 0.5)
	emblem.Position = UDim2.fromScale(0.5, 0.5)
	emblem.Rotation = -12
	local outline = emblem:FindFirstChildOfClass("UIStroke")
	if outline then
		outline:Destroy()
	end
	local grow = Instance.new("UIScale")
	grow.Scale = 2.3
	grow.Parent = emblem

	local sparkles: { Frame }, sizes: { UDim2 } = {}, {}
	for _, place in BIG_SPARKLES do
		local size = UDim2.fromScale(place[3], place[3])
		table.insert(sparkles, addSparkle(holder, place[1], place[2], size))
		table.insert(sizes, size)
	end
	holder.Parent = parent

	local backdrop = {} :: Backdrop
	local state: Moving = { Box = holder, Parents = NeonBox.getParents(holder), Fan = fan, Sparkles = sparkles, Sizes = sizes, Shift = math.random() * 60, IsOn = true, Sparkling = true }
	function backdrop.setFound(found)
		state.IsOn = found
		group.Visible, faint.Visible = found, found
		glow.BackgroundTransparency = if found then 0 else 0.6
		for _, sparkle in sparkles do
			sparkle.Visible = found
		end
	end
	function backdrop.destroy()
		moving[backdrop] = nil
		holder:Destroy()
	end
	moving[backdrop] = state
	return backdrop
end

local now, frames, shown = 0, 0, 0
RunService.RenderStepped:Connect(function(deltaTime)
	if Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled then
		return
	end
	now += math.min(deltaTime, 0.05)
	frames += 1
	local isMany = shown > MANY
	shown = 0
	for _, item in moving do
		if not item.IsOn or not NeonBox.isShown(item.Box, item.Parents) then
			continue
		end
		shown += 1
		if isMany and shown % 2 == frames % 2 then
			continue
		end
		local time = now + item.Shift
		item.Fan.Rotation = time * RAY_SPEED % 360
		for index, sparkle in if item.Sparkling then item.Sparkles else {} do
			local share = math.sin(time * (1.7 + index * 0.23) + index * 2.1)
			sparkle.Visible = share > 0
			if share > 0 then
				local size = item.Sizes[index]
				sparkle.Size = UDim2.fromScale(size.X.Scale * share, size.Y.Scale * share)
				sparkle.Rotation = share * 20
			end
		end
		local shine = item.Shine
		if shine then
			local share = time % SHINE_TIME / SHINE_TIME / SHINE_SHARE
			shine.Offset = Vector2.new(if share < 1 then share * 2.4 - 1.2 else -1.5, 0)
		end
	end
end)

return CardArt
