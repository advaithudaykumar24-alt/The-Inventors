--!strict
-- The layout that the Items, Index and Worlds menus share: tabs in a black column on the left, small
-- square cards in the middle with a search field, and the chosen one in a column on the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Column = require(script.Parent:WaitForChild("Column"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

-- Pixels, in a wide menu.
local TABS = 150 -- where the black column ends
local MIDDLE = 543.5 -- and the cards
local CARD, GAP = 65.5, 7
local ABOUT = 92 -- the height of the text at the bottom

export type Card = {
	Cell: Frame,
	Button: TextButton,
	Name: TextLabel,
	Corner: TextLabel, -- a short text in the top left corner, such as "3x"
	Search: string, -- what the search field looks through
	show: () -> (), -- fills the right side
}
type Tab = { Button: TextButton, Grid: Frame, Cards: { [string]: Card }, Chosen: string? }

export type Catalog = {
	Column: Column.Column,
	Stage: Frame, -- for the big picture on the right
	About: TextLabel, -- the text below that. It is RichText.
	Strip: Frame, -- the black strip at the bottom right
	Tabs: Frame, -- the black column
	Search: TextBox,
	addTab: (name: string, text: string) -> (),
	showTab: (name: string) -> (),
	getTab: () -> string?,
	onTab: (listener: () -> ()) -> (), -- when another tab opens
	addCard: (tab: string, name: string, order: number, title: string, show: () -> ()) -> Card,
	choose: (tab: string, card: string) -> (), -- shows it if its tab is open
	refresh: () -> (), -- fills the right side again
}

local Catalog = {}

-- color is of the tab that is open.
function Catalog.create(content: Frame, theme: UiStyle.Theme, color: Color3): Catalog
	local left = Widgets.createStrip(content, "Tabs", UDim2.new(0, TABS - Menus.Edge, 1, -(Menus.Top + Menus.Edge)), UDim2.fromOffset(Menus.Edge, Menus.Top))
	Menus.addCorners(left, false, true, false)
	local search = Widgets.createSearch(content, "Search", UDim2.fromOffset(MIDDLE - TABS - 32, 27.5), UDim2.fromOffset(TABS + 16, 62), "Search...", theme)
	local list = Widgets.createList(content, "List", UDim2.new(0, MIDDLE - TABS - 11, 1, -(100 + Menus.Edge)), UDim2.fromOffset(TABS + 6, 100), false)
	local room = list:FindFirstChildOfClass("UIPadding")
	if room then
		room.PaddingLeft, room.PaddingTop, room.PaddingBottom = UDim.new(0, 12), UDim.new(0, 16), UDim.new(0, 14)
	end
	local nothing = Widgets.createLabel(content, "Nothing", UDim2.fromOffset(300, 50), UDim2.fromOffset(196, 190))
	nothing.Text = "Nothing found"

	local column = Column.create(content, MIDDLE, Menus.Wide.X - Menus.Edge - MIDDLE, Menus.Strip, 0)
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundTransparency = 1
	stage.Parent = column.Frame
	local about = Widgets.createText(column.Frame, "About", UDim2.new(1, -Column.Side * 2, 0, ABOUT), UDim2.new(0, Column.Side, 1, -ABOUT - 8), 12.5)
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.TextYAlignment = Enum.TextYAlignment.Bottom
	about.TextWrapped = true
	about.RichText = true
	about.LineHeight = 1.08
	local strip = Menus.addStrip(content, "Strip", Menus.Strip, MIDDLE, Menus.Wide.X, false, true)

	local tabs: { [string]: Tab } = {}
	local tabCount = 0
	local current: string? = nil
	local listeners: { () -> () } = {}

	local function refresh()
		local tab = if current then tabs[current] else nil
		if not tab then
			return
		end
		for name, card in tab.Cards do
			Widgets.chooseCard(card.Cell, card.Button, name == tab.Chosen)
		end
		local chosen = if tab.Chosen then tab.Cards[tab.Chosen] else nil
		if chosen then
			chosen.show()
		end
	end

	local function filter()
		local wanted, shown = string.lower(search.Text), 0
		for name, tab in tabs do
			for _, card in tab.Cards do
				card.Cell.Visible = string.find(string.lower(card.Search), wanted, 1, true) ~= nil
				shown += if name == current and card.Cell.Visible then 1 else 0
			end
		end
		nothing.Visible = shown == 0
	end
	search:GetPropertyChangedSignal("Text"):Connect(filter)

	local function showTab(name: string)
		current = name
		for tabName, tab in tabs do
			tab.Grid.Visible = tabName == name
			tab.Button.BackgroundColor3 = if tabName == name then color else Colors.Grey
		end
		list.CanvasPosition = Vector2.zero
		filter()
		refresh()
		for _, listener in listeners do
			listener()
		end
	end

	return {
		Column = column,
		Stage = stage,
		About = about,
		Strip = strip,
		Tabs = left,
		Search = search,
		addTab = function(name: string, text: string)
			local position = UDim2.fromOffset(13, 10 + tabCount * (Menus.Pill + 5))
			local button = Widgets.createButton(left, name, UDim2.fromOffset(118, Menus.Pill), position, Colors.Grey, 13)
			button.Text = text
			button.Activated:Connect(function()
				showTab(name)
			end)
			tabCount += 1
			local grid = Widgets.createGrid(list, name, CARD, GAP)
			grid.Visible = false
			tabs[name] = { Button = button, Grid = grid, Cards = {}, Chosen = nil }
		end,
		showTab = showTab,
		getTab = function(): string?
			return current
		end,
		onTab = function(listener: () -> ())
			table.insert(listeners, listener)
		end,
		addCard = function(tabName: string, name: string, order: number, title: string, show: () -> ()): Card
			local tab = tabs[tabName]
			local cell, button = Widgets.createCard(tab.Grid, name)
			cell.LayoutOrder = order
			local corner = Widgets.createText(button, "Corner", UDim2.new(1, -10, 0, 15), UDim2.fromOffset(6, 4), 12)
			corner.TextXAlignment = Enum.TextXAlignment.Left
			UiStyle.fadeLetters(corner)
			corner.ZIndex = 5
			corner.Text = ""
			local card = { Cell = cell, Button = button, Name = Widgets.addName(button, title), Corner = corner, Search = title, show = show }
			tab.Cards[name] = card
			button.Activated:Connect(function()
				tab.Chosen = name
				refresh()
			end)
			return card
		end,
		choose = function(tabName: string, card: string)
			tabs[tabName].Chosen = card
			if tabName == current then
				refresh()
			end
		end,
		refresh = refresh,
	}
end

return Catalog
