--!strict
-- Small moving cards along the bottom for every fighter in the house. Tapping one opens it
-- in the House menu. Hidden during a run, because the stack panel uses the same place.

local Players = game:GetService("Players")

local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer

local CARD = UDim2.fromOffset(62, 70)
local GAP = 7

local QuickBar = {}

function QuickBar.create(onTap: (key: string) -> ()): ({ HeroesPage.OwnedFighter }) -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuickBar"
	gui.ResetOnSpawn = false

	-- Leaves room for the thumbstick and the jump button.
	local area = Instance.new("Frame")
	area.Name = "Area"
	area.AnchorPoint = Vector2.new(0.5, 1)
	area.Position = UDim2.new(0.5, 0, 1, -8)
	area.Size = UDim2.new(1, -330, 0, 84)
	area.BackgroundTransparency = 1
	area.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(720, 84)
	limit.Parent = area

	local list = Widgets.createList(area, "Heroes", UDim2.fromScale(1, 1), UDim2.new(), true)
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.fromScale(0.5, 0)
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	layout.Padding = UDim.new(0, GAP)
	gui.Parent = player:WaitForChild("PlayerGui")

	local cards: { [string]: HeroCards.Card } = {}
	local count = 0

	local function updateVisible()
		area.Visible = count > 0 and Menus.getOpen() == nil and not player:GetAttribute("Carrying")
	end
	Menus.onChanged(updateVisible)
	player:GetAttributeChangedSignal("Carrying"):Connect(updateVisible)

	return function(owned: { HeroesPage.OwnedFighter })
		local wanted: { [string]: HeroesPage.OwnedFighter } = {}
		count = 0
		for _, fighter in owned do
			if fighter.Spot then
				count += 1
				wanted[`{fighter.Key}/{Widgets.getKind(fighter)}`] = fighter
			end
		end
		for id, card in cards do
			if not wanted[id] then
				card.Button:Destroy()
				cards[id] = nil
			end
		end
		for id, fighter in wanted do
			local card = cards[id]
			if not card then
				card = HeroCards.create(list, fighter.Id, fighter, CARD)
				card.Button.Activated:Connect(function()
					onTap(fighter.Key)
				end)
				cards[id] = card
			end
			card.Button.LayoutOrder = fighter.Spot :: number
		end
		-- As wide as its cards, so a short row sits in the middle.
		local width = count * (CARD.X.Offset + GAP) + 8
		local fit = list:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
		fit.MaxSize = Vector2.new(width, math.huge)
		fit.Parent = list
		updateVisible()
	end
end

return QuickBar
