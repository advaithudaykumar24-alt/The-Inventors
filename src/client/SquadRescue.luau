--!strict
-- The messages of the hero squad, at the top of the screen: "Save them!" after a fall, Bank or Push after a cleared
-- stage, and what a trip brought. The server decides whether there is a question, and takes it back when the player
-- starts a run or travels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Display = require(Shared:WaitForChild("Display"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Squad = require(Shared:WaitForChild("Squad"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

type State = Squad.State

local WIDTH, HEIGHT, SHORT = 330, 116, 46 -- pixels
local HINT = 20 -- pixels more for the line with the chance
local TOP = 50 -- below the goal
local MENU_GAP = 8 -- pixels between an open menu and a question below it
local STAY = 5 -- seconds that a message stays
local CALM = 0.5 -- seconds before a new question takes a tap, which could have been for something else
local ABOVE_MENUS = 30
local CAMERA_BACK, CAMERA_UP = 14, 6

local SquadRescue = {}

local endsAt: number? = nil -- of the question on the screen
local askedAt = 0
local isChoice = false -- Bank or Push, not "Save them!"
local latest = 0
local update: (State) -> () = function() end

function SquadRescue.start(request: RemoteEvent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "SquadRescue"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ABOVE_MENUS -- someone who is watching the time in the menu has to see the offer
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Size = UDim2.fromOffset(WIDTH, HEIGHT)
	panel.Visible = false
	UiStyle.box(panel, Colors.Panel, 20, 3)
	panel.Parent = gui
	local title = Widgets.createText(panel, "Title", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 10), 20)
	local hint = Widgets.createText(panel, "Hint", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 36), 14)
	hint.TextColor3 = Widgets.Hint
	local yes = Widgets.createButton(panel, "Yes", UDim2.fromOffset(170, 44), UDim2.fromOffset(14, 48), Colors.Green, 21)
	local no = Widgets.createButton(panel, "No", UDim2.fromOffset(118, 44), UDim2.fromOffset(198, 48), Colors.Grey, 17)
	local track = Instance.new("Frame")
	track.Name = "Time"
	track.Size = UDim2.new(1, -32, 0, 5)
	track.BackgroundColor3 = Colors.Yellow
	track.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = track
	track.Parent = panel
	gui.Parent = player:WaitForChild("PlayerGui")

	-- In the middle, unless it would cover the buttons on the left. An open menu has its tabs at the top, so then a
	-- question goes below the menu if there is room.
	local menus = player:WaitForChild("PlayerGui"):WaitForChild("Menus")
	local function place()
		local middle = math.max(gui.AbsoluteSize.X / 2, Dock.Width + WIDTH / 2)
		local top = TOP
		local name = Menus.getOpen()
		local menu = if name then menus:FindFirstChild(name) else nil
		local body = menu and menu:FindFirstChild("Body")
		if body and body:IsA("GuiObject") then
			-- Below the menu, or at the bottom of a small screen. So its tabs and its X always stay free.
			local below = body.AbsolutePosition.Y + body.AbsoluteSize.Y - gui.AbsolutePosition.Y + MENU_GAP
			top = math.max(math.min(below, gui.AbsoluteSize.Y - panel.Size.Y.Offset - MENU_GAP), TOP)
		end
		panel.Position = UDim2.fromOffset(middle, top)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()

	local function answer(wants: boolean)
		if endsAt and os.clock() - askedAt > CALM then
			endsAt = nil
			panel.Visible = false
			if isChoice then
				request:FireServer("PushSquad", wants)
				return
			end
			if wants then
				Menus.open(nil)
			end
			request:FireServer("SaveBoxes", wants)
		end
	end
	yes.Activated:Connect(function()
		answer(true)
	end)
	no.Activated:Connect(function()
		answer(false)
	end)

	local function count(boxes: number): string
		return if boxes == 1 then "1 box" else `{boxes} boxes`
	end

	local function setButtons(on: boolean)
		local more = if isChoice then HINT else 0
		yes.Visible, no.Visible, track.Visible, hint.Visible = on, on, on, on and isChoice
		yes.Position, no.Position = UDim2.fromOffset(99, 70 + more), UDim2.fromOffset(257, 70 + more) -- their middles
		track.Position = UDim2.fromOffset(16, HEIGHT + more - 14)
		panel.Size = UDim2.fromOffset(WIDTH, if on then HEIGHT + more else SHORT)
	end

	-- A line of text for a few seconds. An offer goes before it.
	local function say(text: string)
		latest += 1
		local mine = latest
		while TravelScreen.isUp() do -- the loading screen would cover it
			task.wait(0.2)
		end
		if endsAt or latest ~= mine then
			return
		end
		setButtons(false)
		place()
		title.Text = text
		panel.Visible = Menus.getOpen() == nil
		UiStyle.pop(panel)
		task.wait(STAY)
		if not endsAt and latest == mine then
			panel.Visible = false
		end
	end

	Menus.onChanged(function(open)
		if open and not endsAt then
			panel.Visible = false
		end
	end)

	update = function(state: State)
		local before = endsAt
		local trip, fallen = state.Trip, state.Fallen
		endsAt = nil
		if fallen and state.OfferEndsAt then
			endsAt, isChoice = state.OfferEndsAt, false
			title.Text = `Your squad fell on Stage {fallen.Stage}, with {count(fallen.Boxes)}!`
			yes.Text, no.Text = "Save them!", "No thanks"
			no.BackgroundColor3 = Colors.Grey
		elseif trip and trip.Cleared and state.ChoiceEndsAt then
			endsAt, isChoice = state.ChoiceEndsAt, true
			local heroes: { Squad.Hero } = {}
			for _, hero in state.Owned do
				if table.find(trip.Heroes, hero.Key) then
					table.insert(heroes, hero :: Squad.Hero)
				end
			end
			title.Text = `Your squad cleared Stage {trip.Stage}!`
			hint.Text = `Stage {trip.Stage + 1}: {math.round(Squad.getChance(heroes, trip.Stage + 1) * 100)}% chance. A fall drops the boxes.`
			yes.Text, no.Text = `Push for {Squad.getBoxes(trip.Row + 1, heroes)}`, `Bank {Squad.getBoxes(trip.Row, heroes)}`
			no.BackgroundColor3 = Colors.Blue
		end
		if endsAt then
			setButtons(true)
			panel.Visible = true
			if not before then
				askedAt = os.clock()
				place()
				UiStyle.pop(panel)
			end
		elseif before then
			panel.Visible = false
		end
		local news = state.News
		if not news or endsAt then
			return
		end
		if news.Kind == "Gift" then
			task.spawn(say, `{#Numbers.Gift} heroes joined you! Tap Squad to send them.`)
		elseif news.Kind == "Back" then
			local free = if (news.Free or 0) > 0 then ` {news.Free} are from a free trip.` else ""
			task.spawn(say, `Your squad is back with {count(news.Boxes or 0)}!{free}` .. (if news.Next then ` Buy Stage {news.Next} to push on.` else ""))
		elseif news.Kind == "Slipped" then
			if not news.Away then
				task.spawn(say, "Your squad slipped, but got up again!")
			end
		elseif news.Kind == "Faster" then
			task.spawn(say, `Your best time! Squads now run Stage {news.Stage} in {news.Time} s.`)
		elseif news.Kind == "Fell" then
			-- The offer follows at once if the player is free. Otherwise this says what waits for them.
			task.delay(0.6, function()
				if not endsAt then
					local caught = if (news.Caught or 0) > 0 then " They caught 1 box." else ""
					say(`Your squad fell on Stage {news.Stage}!{caught} You can save the rest at home.`)
				end
			end)
		elseif news.Kind == "Found" then
			task.spawn(say, `Welcome back! Your heroes found {count(news.Boxes or 0)}.`)
		elseif news.Kind == "Mission" then
			task.spawn(say, `Mission done! +{count(news.Boxes or 0)}.`)
		elseif news.Kind == "LetGo" then
			task.spawn(say, "The boxes are gone. Your heroes are fine!")
		end
	end

	task.spawn(function()
		while true do
			local ends = endsAt
			if ends then
				local share = math.clamp((ends - Workspace:GetServerTimeNow()) / (if isChoice then Numbers.PushTime else Numbers.OfferTime), 0, 1)
				track.Size = UDim2.new(share, -32 * share, 0, 5)
				place() -- a menu may open or close meanwhile
				task.wait()
			else
				task.wait(0.2)
			end
		end
	end)

	-- The rescue starts somewhere else on the course, so the camera turns towards the safe zone.
	local display = Display.of(player) :: Folder
	display:GetAttributeChangedSignal("RescueTime"):Connect(function()
		if not display:GetAttribute("RescueTime") then
			return
		end
		task.wait() -- the character is there in the next frame
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = Workspace.CurrentCamera
		if root and root:IsA("BasePart") and camera then
			camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, CAMERA_UP, CAMERA_BACK), root.Position)
		end
	end)
end

function SquadRescue.update(state: State)
	update(state)
end

return SquadRescue
