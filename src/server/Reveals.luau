--!strict
-- Shows a player their new heroes on cards, and knows whether those cards are still on the screen. Until the
-- player puts them away, they can't pick up more heroes or open more boxes (AsianPo's request). CarryService
-- and SquadService check that. Client/HeroReveal draws the cards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local reveal = ReplicatedStorage.Shared:WaitForChild("Reveal") :: RemoteEvent

-- Luck is how much luck the hero was rolled with, and Sold the Yen for one that auto-sell took.
export type Hero = { Id: string, Modifier: string?, New: boolean, Level: number, Stage: number, Luck: number?, Sold: number? }

local Reveals = {}

local count = 0
local shown: { [Player]: number } = {} -- the number of their last cards, until those are gone
local canShow: { [Player]: boolean } = {}

function Reveals.show(player: Player, heroes: { Hero })
	count += 1
	if canShow[player] then
		shown[player] = count
	end
	reveal:FireClient(player, heroes, count)
end

function Reveals.isUp(player: Player): boolean
	return shown[player] ~= nil
end

-- The device says 0 once it can show cards, so a broken script there never locks anyone out. Later it says
-- the number of the cards that the player has put away. A cheater can say that too early, but only gets their
-- own next heroes sooner: the cards are for show, and every hero on them is already saved.
reveal.OnServerEvent:Connect(function(player: Player, number: unknown)
	if number == 0 then
		canShow[player] = true
	elseif shown[player] == number then
		shown[player] = nil
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	shown[player], canShow[player] = nil, nil
end)

return Reveals
