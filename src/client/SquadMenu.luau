--!strict
-- The Squad button and its menu, with a tab for each page. Every page is a module of its own. What they show
-- comes from SquadService, and everything that they send is only a wish.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Squad = require(Shared:WaitForChild("Squad"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local SquadDailyPage = require(script.Parent:WaitForChild("SquadDailyPage"))
local SquadTrainPage = require(script.Parent:WaitForChild("SquadTrainPage"))
local SquadTripPage = require(script.Parent:WaitForChild("SquadTripPage"))
local SquadWeekPage = require(script.Parent:WaitForChild("SquadWeekPage"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

export type Page = {
	update: (state: Squad.State) -> (), -- also when the page opens
	-- What the button says while this page has news for the player, and nothing when it has none.
	getAlert: () -> string?,
}
type Tab = { Name: string, Button: TextButton, Dot: Frame, Frame: Frame, Page: Page }

local SIZE = Vector2.new(620, 366) -- phones have no room for a higher one
local TABS_AT = Vector2.new(310, 9.5) -- behind the point of the banner
local TABS_END = SIZE.X - 54 -- before the X
local TAB_GAP = 5

local SquadMenu = {}

local tabs: { Tab } = {}
local current = 1
local state: Squad.State? = nil

local function show(index: number)
	current = index
	for place, tab in tabs do
		tab.Frame.Visible = place == index
		tab.Button.BackgroundColor3 = if place == index then Colors.Purple else Colors.Dark
	end
	if state then
		tabs[index].Page.update(state)
	end
end

function SquadMenu.start(request: RemoteEvent)
	local button, setLine = Dock.addBig("Squad", "person-running", "隊", UiStyle.Themes.Violet)
	local content = Menus.create("Squad", "Squad", SIZE)
	button.Activated:Connect(function()
		Menus.toggle("Squad")
	end)

	local pages: { { Name: string, Create: (Frame, RemoteEvent) -> Page } } = {
		{ Name = "Squad", Create = SquadTripPage.create },
		{ Name = "Train", Create = SquadTrainPage.create },
		{ Name = "Daily", Create = SquadDailyPage.create },
		{ Name = "Week", Create = SquadWeekPage.create },
	}
	local wide = math.min((TABS_END - TABS_AT.X + TAB_GAP) / #pages - TAB_GAP, 92)
	for index, page in pages do
		local frame = Instance.new("Frame")
		frame.Name = page.Name
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundTransparency = 1
		frame.Parent = content
		local x = TABS_END - (#pages - index + 1) * (wide + TAB_GAP) + TAB_GAP
		local tab = Widgets.createButton(content.Parent :: Frame, `Tab{page.Name}`, UDim2.fromOffset(wide, 31), UDim2.fromOffset(x, TABS_AT.Y), Colors.Dark, 14)
		tab.Text = page.Name
		tab.ZIndex = 3
		local dot = Instance.new("Frame")
		dot.Name = "Alert"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(1, 0, 0, 1)
		dot.Size = UDim2.fromOffset(11, 11)
		dot.ZIndex = 4
		UiStyle.box(dot, Colors.Red, 6, 2)
		UiStyle.round(dot)
		dot.Visible = false
		dot.Parent = tab
		tabs[index] = { Name = page.Name, Button = tab, Dot = dot, Frame = frame, Page = page.Create(frame, request) }
		tab.Activated:Connect(function()
			show(index)
		end)
	end
	show(1)

	-- Away while a menu is open, like the hotbar, and during a run, because it would cover where players land.
	local player = Players.LocalPlayer
	local function showButton()
		Dock.showBig(Menus.getOpen() == nil and not player:GetAttribute("Carrying"))
	end
	player:GetAttributeChangedSignal("Carrying"):Connect(showButton)
	Menus.onChanged(function(name)
		showButton()
		if name == "Squad" then
			show(current)
		end
	end)
	showButton()
	task.spawn(function()
		while true do
			local first: string? = nil
			for _, tab in tabs do
				local alert = if state then tab.Page.getAlert() else nil
				tab.Dot.Visible = alert ~= nil
				first = first or alert
			end
			Dock.setAlert(button, first ~= nil)
			setLine(first or SquadTripPage.getLine())
			task.wait(0.25)
		end
	end)
end

-- Opens the menu on the page with this name.
function SquadMenu.open(name: string)
	for index, tab in tabs do
		if tab.Name == name then
			show(index)
			Menus.open("Squad")
		end
	end
end

function SquadMenu.update(new: Squad.State)
	state = new
	-- Also the hidden ones, because they may have news for the button.
	for _, tab in tabs do
		tab.Page.update(new)
	end
end

return SquadMenu
