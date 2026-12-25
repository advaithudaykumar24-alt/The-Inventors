--!strict
-- The messages of the hero squad, at the top of the screen: "Save them!" with its two buttons, and what a trip
-- brought. The server decides whether there is an offer, and takes it back when the player starts a run or travels.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors
local Numbers = Config.Squad
local player = Players.LocalPlayer

type News = { Kind: string, Boxes: number?, Section: number?, Away: boolean? }
type State = { Fallen: number, OfferEndsAt: number?, StartedAt: number?, News: News? }

local WIDTH, HEIGHT, SHORT = 330, 116, 46 -- pixels
local TOP = 50 -- below the goal
local STAY = 5 -- seconds that a message stays
local ABOVE_MENUS = 30
local CAMERA_BACK, CAMERA_UP = 14, 6

local SquadRescue = {}

local endsAt: number? = nil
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
	local yes = Widgets.createButton(panel, "Yes", UDim2.fromOffset(170, 44), UDim2.fromOffset(14, 48), Colors.Green, 21)
	yes.Text = "Save them!"
	local no = Widgets.createButton(panel, "No", UDim2.fromOffset(118, 44), UDim2.fromOffset(198, 48), Colors.Grey, 17)
	no.Text = "No thanks"
	local track = Instance.new("Frame")
	track.Name = "Time"
	track.Position = UDim2.fromOffset(16, HEIGHT - 14)
	track.Size = UDim2.new(1, -32, 0, 5)
	track.BackgroundColor3 = Colors.Yellow
	track.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = track
	track.Parent = panel
	gui.Parent = player:WaitForChild("PlayerGui")

	-- In the middle, unless it would cover the buttons on the left.
	local function place()
		local middle = math.max(gui.AbsoluteSize.X / 2, Dock.Width + WIDTH / 2)
		panel.Position = UDim2.fromOffset(middle, TOP)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()

	local function answer(wants: boolean)
		if endsAt then
			endsAt = nil
			panel.Visible = false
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

	local function setButtons(on: boolean)
		yes.Visible, no.Visible, track.Visible = on, on, on
		panel.Size = UDim2.fromOffset(WIDTH, if on then HEIGHT else SHORT)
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
		endsAt = state.OfferEndsAt
		if endsAt then
			setButtons(true)
			title.Text = if state.Fallen == 1 then "Your squad fell and dropped a box!" else `Your squad fell and dropped {state.Fallen} boxes!`
			panel.Visible = true
			if not before then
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
			task.spawn(say, `Your squad is back with {news.Boxes} boxes!`)
		elseif news.Kind == "Fell" then
			-- The offer follows at once if the player is free. Otherwise this says what waits for them.
			task.delay(0.6, function()
				if not endsAt then
					say(`Your squad fell! Go home to Stage {Numbers.Stage} to save the boxes.`)
				end
			end)
		elseif news.Kind == "LetGo" then
			task.spawn(say, "The boxes are gone. Your heroes are fine!")
		end
	end

	task.spawn(function()
		while true do
			local ends = endsAt
			if ends then
				local share = math.clamp((ends - Workspace:GetServerTimeNow()) / Numbers.OfferTime, 0, 1)
				track.Size = UDim2.new(share, -32 * share, 0, 5)
				task.wait()
			else
				task.wait(0.2)
			end
		end
	end)

	-- The rescue starts somewhere else on the course, so the camera turns towards the safe zone.
	player:GetAttributeChangedSignal("RescueTime"):Connect(function()
		if not player:GetAttribute("RescueTime") then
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
