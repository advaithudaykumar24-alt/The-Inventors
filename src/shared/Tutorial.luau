--!strict
-- The steps of the tutorial, in order. Every step is something that the player does, and Server/TutorialService sees
-- it happen. Client/Tutorial shows the text and points at what to use.
--
-- A save remembers the Id of a step. So never give an Id to another step. One that is gone counts as finished.

export type Step = {
	Id: string,
	Text: string, -- eight words at most
	Hint: string,
	Yen: number, -- for doing it. Nothing in a replay
}

local Tutorial = {}

Tutorial.Done = "Done" -- in a save: finished, or skipped
Tutorial.Finished = "Finished" -- on the player's screen, for a moment after the last step
Tutorial.Tries = 3 -- runs. After this many falls the tutorial goes on without a delivery, so nobody gets stuck

Tutorial.Steps = {
	{ Id = "Portal", Text = "Go home through the big portal", Hint = "", Yen = 50 },
	{ Id = "PickUp", Text = "Pick up the mystery hero", Hint = "Nobody knows who it is until you deliver it", Yen = 50 },
	{ Id = "Deliver", Text = "Carry it to the end", Hint = "", Yen = 100 }, -- the hints of this one and the first are about the controls
	{ Id = "Place", Text = "Place your heroes in your house", Hint = "They earn Yen every second", Yen = 50 },
	{ Id = "Ability", Text = "Put an ability in your hotbar", Hint = "Every hero has one", Yen = 50 },
	{ Id = "Reroll", Text = "Reroll a hero's stats", Hint = "Better grades mean more Yen and Power", Yen = 100 },
	{ Id = "Level", Text = "Level up a hero", Hint = "Levels give more Yen and Power too", Yen = 100 },
	{ Id = "Squad", Text = "Send out your squad", Hint = "They run for you and bring back boxes", Yen = 100 },
} :: { Step }

-- The place of a step in the list, or nothing for one that isn't in it.
function Tutorial.find(id: string?): number?
	for place, step in Tutorial.Steps do
		if step.Id == id then
			return place
		end
	end
	return nil
end

return Tutorial
