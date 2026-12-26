--!strict
-- The two shops on the plaza. Each is a wooden stall with a cloth roof, a shopkeeper, and things
-- on the counter that show what it sells. Town/init adds the prompts that open their menus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local RelicModels = require(ReplicatedStorage.Shared.RelicModels)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local FighterModels = require(script.Parent.Parent.FighterModels)
local addSign = require(script.Parent.addSign)

type Tool = Brush.Tool

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local vary, bar = Brush.vary, Brush.bar
local WOOD, DARK_WOOD, STONE = Build.Wood, Build.DarkWood, Build.Stone

local Stalls = {}

-- place is in the middle of the stall, on the ground, with the front facing -Z. Returns the
-- stall and its counter.
local function build(parent: Instance, name: string, place: CFrame, color: Color3, text: string, keeper: Fighters.Fighter): (Model, BasePart, Tool)
	local stall = Instance.new("Model")
	stall.Name = name
	local t = Brush.tool(stall, place, 1, Random.new(#text), true)
	t.Put(V(24, 0.6, 14), V(0, 0.3, 0), DARK_WOOD, "Solid", M.WoodPlanks)
	for index = -4, 4 do -- stones that it stands on
		Brush.rock(t, C(index * 2.7, -0.2, -7 + index % 2 * 0.2), V(2.6, 1, 1.6), vary(t, STONE))
	end
	-- The back wall: planks in a frame, with shelves.
	t.Put(V(24, 12, 0.8), V(0, 6, 6.5), vary(t, WOOD), "Solid", M.WoodPlanks)
	for _, side in { -1, 1 } do
		t.Put(V(0.6, 9.4, 6), V(side * 11.6, 5, 3.4), vary(t, WOOD), "Solid", M.WoodPlanks)
	end
	for _, y in { 5, 8 } do
		t.Put(V(21, 0.3, 1.7), V(0, y, 5.3), DARK_WOOD, nil, M.Wood)
	end
	-- The counter, with a cloth over its front.
	local counter = t.Put(V(18, 3.4, 2.5), V(0, 2, -2.5), WOOD, "Solid", M.WoodPlanks)
	counter.Name = "Counter"
	t.Put(V(19, 0.5, 3.2), V(0, 3.9, -2.5), RGB(172, 128, 88), "Solid", M.Wood)
	for fold = -5, 5 do
		t.Round(V(1.7, 2.6 + fold % 2 * 0.25, 0.6), V(fold * 1.5, 2.5, -3.98), vary(t, if fold % 2 == 0 then color else color:Lerp(Color3.new(), 0.12)), nil, M.Fabric)
	end
	bar(t, V(-8.8, 3.72, -4.12), V(8.8, 3.72, -4.12), 0.24, Build.Brass, "Flat", M.Metal)
	-- Round posts carry a striped cloth roof.
	for _, x in { -11.3, 11.3 } do
		t.Round(V(1.6, 0.7, 1.6), V(x, 0.8, -6), STONE, nil, M.Slate)
		t.Round(V(0.9, 12.4, 0.9), V(x, 6.4, -6), vary(t, DARK_WOOD), "Solid", M.Wood)
		t.Round(V(0.9, 13.4, 0.9), V(x, 6.7, 6.4), vary(t, DARK_WOOD), nil, M.Wood)
		bar(t, V(x, 9.2, -6), V(x * 0.8, 12, -6), 0.45, DARK_WOOD, nil, M.Wood)
		Build.paperLantern(t, C(x * 0.86, 10.9, -7.3), 1.05, Build.Paper)
		Brush.weeds(Brush.inside(t, C(x, 0, -6), 1), 1.2, 4, STONE)
	end
	bar(t, V(-12, 12.2, -6), V(12, 12.2, -6), 0.6, DARK_WOOD, nil, M.Wood)
	Build.awning(t, 11.9, 25, 14.6, color, -7.8)
	-- A carved board with a brass edge.
	bar(t, V(-7, 12, -6.6), V(-7, 16.4, -7), 0.4, DARK_WOOD, nil, M.Wood)
	bar(t, V(7, 12, -6.6), V(7, 16.4, -7), 0.4, DARK_WOOD, nil, M.Wood)
	t.Put(V(18.8, 4.2, 0.5), V(0, 15.2, -7.2), DARK_WOOD, nil, M.Wood)
	for _, x in { -9.4, 9.4 } do
		t.Round(V(0.9, 4.8, 0.9), V(x, 15.2, -7.2), Build.Brass, nil, M.Metal)
	end
	addSign(t.Put(V(18, 3.5, 0.7), V(0, 15.2, -7.3), color:Lerp(Color3.new(), 0.1)), text)

	local model = FighterModels.create(keeper, true)
	model.Name = "Shopkeeper"
	-- On a round stool between the things on the counter, so everyone can see them.
	t.Round(V(3.2, 2, 3.2), V(3, 1.6, 1), WOOD, "Solid", M.WoodPlanks)
	model:PivotTo(place * C(3, 5.6, 1))
	model.Parent = stall
	-- Goods beside it.
	Build.barrel(t, C(-14, 0, -3), 1.4)
	Build.barrel(t, C(-14.4, 0, 1), 1.2)
	Build.crate(t, C(14, 0, -2) * A(0, 0.3, 0), 1.3)
	Build.crate(t, C(14.2, 2.6, -2) * A(0, -0.2, 0), 0.9)
	stall.Parent = parent
	return stall, counter, t
end

function Stalls.buildUpgrades(parent: Instance, place: CFrame): BasePart
	local _, counter, t = build(parent, "UpgradeShop", place, UiStyle.Colors.Blue, "UPGRADES", Fighters.GearGuardian)
	-- A little house, and an arrow for the boosts.
	local small = Brush.inside(t, C(-6, 4.15, -2.5), 1)
	small.Round(V(3.4, 0.2, 3.2), V(0, 0.1, 0), RGB(104, 140, 68), nil, M.Grass)
	Build.storey(Brush.inside(small, C(0, 0.2, 0), 0.24), C(), 9.4, 6.4, 7, Build.Plaster)
	small.Put(V(0.6, 1, 0.1), V(-0.4, 0.7, -0.88), DARK_WOOD, "Flat", M.Wood)
	small.Oval(V(0.5, 0.5, 0.1), V(0.6, 1, -0.88), Build.Paper, "Glow")
	Build.gable(Brush.inside(small, C(0, 1.7, 0), 0.24), 0, 12.4, 10.6, 5.4, RGB(150, 62, 52))
	t.Round(V(1.6, 0.4, 1.6), V(6, 4.35, -2.5), DARK_WOOD, nil, M.Wood)
	local arrow = { t.Round(V(0.75, 2.2, 0.75), V(6, 5.7, -2.5), UiStyle.Colors.Green, "Glow") }
	for _, side in { -1, 1 } do
		table.insert(arrow, t.Round(V(0.7, 1.9, 0.7), C(6 + side * 0.6, 6.5, -2.5) * A(0, 0, side * 0.8), UiStyle.Colors.Green, "Glow"))
	end
	for index = -3, 3 do -- tools and scrolls on the shelves
		t.Round(V(0.7, 2, 0.7), C(index * 2.8 + 0.6, 5.5, 5.2) * A(0, 0, math.pi / 2), vary(t, RGB(226, 212, 178)), nil, M.Fabric)
		t.Round(V(0.9, 1.4, 0.9), V(index * 2.9, 8.85, 5.2), vary(t, if index % 2 == 0 then RGB(108, 136, 150) else RGB(160, 104, 76)), nil, M.SmoothPlastic)
	end
	return counter
end

function Stalls.buildRelics(parent: Instance, place: CFrame): BasePart
	local stall, counter, t = build(parent, "RelicShop", place, UiStyle.Colors.Purple, "RELIC CHESTS", Fighters.InkWitch)
	for index, name in { "Ninja Wooden Chest", "Ninja Golden Chest", "Ninja Silver Chest" } do
		local crate = RelicModels.create(name)
		crate:PivotTo(place * C((index - 2) * 6, 5.5, -2.5))
		crate.Parent = stall
	end
	local sign = RelicModels.create("Twin Dawn Rings")
	sign:ScaleTo(1.8)
	sign:PivotTo(place * C(0, 20.7, -7.4)) -- on top of the beam of the sign
	sign.Parent = stall
	for index = -3, 3 do -- potions and old boxes
		local color = ({ RGB(120, 80, 170), RGB(70, 150, 150), RGB(190, 90, 120) })[index % 3 + 1]
		t.Oval(V(1.1, 1.1, 1.1), V(index * 2.9, 5.7, 5.2), color, nil, M.Glass)
		t.Round(V(0.4, 0.8, 0.4), V(index * 2.9, 6.5, 5.2), color, nil, M.Glass)
		if index % 2 == 0 then
			Build.crate(t, C(index * 2.9, 8.1, 5.2) * A(0, index, 0), 0.6)
		else
			t.Round(V(1.1, 1.2, 1.1), V(index * 2.9, 8.8, 5.2), Build.Brass, nil, M.Metal)
		end
	end
	return counter
end

return Stalls
