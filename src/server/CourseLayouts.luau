--!strict
-- The parkours of every level. Each level has several, and players get another one after every
-- delivery. IslandService picks them, and MapBuilder builds them.

export type Step = {
	Gap: number, -- studs to jump from the platform before
	Length: number,
	Width: number,
	X: number, -- sideways position on the island
	Rise: number, -- height gained from the platform before

	-- At most one of these. Simulation/CourseMotion does the moving.
	Slide: number?, -- moves this many studs to each side
	Spinner: boolean?, -- a bar turns on top, to jump over
	Vanish: boolean?, -- comes and goes, flashing first
	Period: number?, -- seconds for one full movement
	Phase: number?, -- where in the movement it starts, from 0 to 1
}

-- A riskier route beside the course, from the first step to the end platform. Its small pads
-- make players faster (Simulation/PlayerMovement), so longer gaps are possible.
export type Shortcut = {
	X: number, -- clear of everything on the course, also of platforms that slide
	Width: number,
	Gap: number, -- about this many studs between pads
}

export type Course = {
	Name: string, -- for us, players don't see it
	Steps: { Step },
	LastGap: number, -- from the last step to the end platform
	Shortcut: Shortcut,
}

type Layout = { Name: string, Steps: { Step }, LastGap: number }
type Level = {
	ShortcutWidth: number,
	ShortcutGap: number,
	ShortcutRoom: number, -- studs between it and the widest part of the course
	Layouts: { Layout },
}

-- A default jump clears about 7 studs with one fighter and 4 with five. Every parkour must be
-- possible with one fighter and no boosts, within Config.RunTime. Keep the parkours of a level
-- about as long and as hard as each other, and nothing more than 11 studs from the middle.
local LEVELS: { Level } = {
	{ -- Level 1: wide and gentle, short enough for a stack of five
		ShortcutWidth = 5,
		ShortcutGap = 6.5,
		ShortcutRoom = 0.5,
		Layouts = {
			{ Name = "Two gentle bends", LastGap = 4, Steps = {
				{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
				{ Gap = 3, Length = 8, Width = 12, X = 0, Rise = 0 },
				{ Gap = 4, Length = 8, Width = 12, X = 6, Rise = 1.5 },
				{ Gap = 4, Length = 8, Width = 12, X = 0, Rise = 0 },
				{ Gap = 4, Length = 8, Width = 10, X = -6, Rise = 1.5 },
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 7.5, Width = 9, X = 6, Rise = 1.5 },
				{ Gap = 4.5, Length = 7.5, Width = 9, X = 0, Rise = 0 },
			} },
			{ Name = "Zigzag", LastGap = 4, Steps = {
				{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = -5.5, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = 5.5, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = -5.5, Rise = 1.5 },
				{ Gap = 3, Length = 7, Width = 9, X = 5.5, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = -5.5, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = 5.5, Rise = 1.5 },
				{ Gap = 3, Length = 7, Width = 9, X = -5.5, Rise = 0 },
				{ Gap = 3, Length = 7, Width = 9, X = 5.5, Rise = 0 },
				{ Gap = 4, Length = 7, Width = 14, X = 0, Rise = 1.5 },
			} },
			{ Name = "Staircase", LastGap = 4, Steps = {
				{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
				{ Gap = 3.5, Length = 8, Width = 12, X = 0, Rise = 1.5 },
				{ Gap = 3.5, Length = 8, Width = 12, X = 3, Rise = 1.5 },
				{ Gap = 3.5, Length = 8, Width = 12, X = 0, Rise = 1.5 },
				{ Gap = 3.5, Length = 8, Width = 11, X = -3, Rise = 1.5 },
				{ Gap = 3.5, Length = 8, Width = 11, X = 0, Rise = 1.5 },
				{ Gap = 4, Length = 8, Width = 10, X = 3, Rise = -1.5 },
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = -1.5 },
				{ Gap = 4, Length = 7.5, Width = 10, X = 0, Rise = 0 },
			} },
			{ Name = "Long bridges", LastGap = 4, Steps = {
				{ Gap = 3, Length = 10, Width = 14, X = 0, Rise = 0 },
				{ Gap = 4, Length = 16, Width = 6, X = -4, Rise = 0 },
				{ Gap = 4, Length = 8, Width = 12, X = 0, Rise = 0 },
				{ Gap = 4, Length = 16, Width = 6, X = 4, Rise = 1.5 },
				{ Gap = 4, Length = 8, Width = 12, X = 0, Rise = 0 },
				{ Gap = 4, Length = 16, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 4, Length = 9, Width = 10, X = 0, Rise = 0 },
			} },
			{ Name = "Stepping stones", LastGap = 4, Steps = {
				{ Gap = 3, Length = 10, Width = 16, X = 0, Rise = 0 },
				{ Gap = 3, Length = 5.5, Width = 8, X = -3, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = 2, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = -2, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = 3, Rise = 1.5 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = -3, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = 0, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = 4, Rise = 1.5 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = -1, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = 3, Rise = 0 },
				{ Gap = 3.5, Length = 5.5, Width = 8, X = -3, Rise = 0 },
				{ Gap = 3.5, Length = 6, Width = 9, X = 0, Rise = 0 },
			} },
		},
	},
	{ -- Level 2: narrow beams, longer gaps, steps up and down
		ShortcutWidth = 5,
		ShortcutGap = 7.5,
		ShortcutRoom = 3,
		Layouts = {
			{ Name = "Beams and steps", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 4, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 7, X = 4, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = -1.5 },
				{ Gap = 5, Length = 14, Width = 4, X = -3, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 4, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 4, X = 4, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = -1.5 },
			} },
			{ Name = "Three long beams", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 20, Width = 4, X = -3, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 20, Width = 4, X = 3, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = -1.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = -3, Rise = 0 },
				{ Gap = 5, Length = 20, Width = 4, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
			{ Name = "Switchback", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = -5, Rise = 0 },
				{ Gap = 4.5, Length = 6, Width = 6, X = 3, Rise = 1.5 },
				{ Gap = 4.5, Length = 6, Width = 6, X = -5, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 4, X = -4, Rise = 0 },
				{ Gap = 4.5, Length = 6, Width = 6, X = 3, Rise = -1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 5, Rise = 0 },
				{ Gap = 4.5, Length = 6, Width = 6, X = -3, Rise = 1.5 },
				{ Gap = 5, Length = 14, Width = 4, X = -2, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 2, Rise = 0 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
			{ Name = "Up and over", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 7, X = 3, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 14, Width = 4, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = -3, Rise = 1.5 },
				{ Gap = 5, Length = 14, Width = 4, X = -2, Rise = -1.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = -1.5 },
				{ Gap = 5, Length = 14, Width = 4, X = 2, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
			} },
			{ Name = "Beam weave", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 11, Width = 4, X = -3, Rise = 0 },
				{ Gap = 4.5, Length = 11, Width = 4, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 11, Width = 4, X = -3, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = 0 },
				{ Gap = 5, Length = 11, Width = 4, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 11, Width = 4, X = -3, Rise = -1.5 },
				{ Gap = 4.5, Length = 11, Width = 4, X = 3, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
		},
	},
	{ -- Level 3: moving platforms
		ShortcutWidth = 5,
		ShortcutGap = 8,
		ShortcutRoom = 0.5,
		Layouts = {
			{ Name = "Four rafts", LastGap = 4.5, Steps = {
				{ Gap = 4, Length = 10, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 5, Period = 5 },
				{ Gap = 4.5, Length = 7, Width = 9, X = 0, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 6, Period = 5, Phase = 0.3 },
				{ Gap = 5, Length = 7, Width = 7, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 1.5, Slide = 6, Period = 4.5 },
				{ Gap = 4.5, Length = 7, Width = 7, X = -3, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 0, Slide = 7, Period = 5, Phase = 0.6 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0 },
			} },
			{ Name = "Twin rafts", LastGap = 4.5, Steps = {
				{ Gap = 4, Length = 10, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 10, X = 0, Rise = 0, Slide = 4, Period = 5 },
				{ Gap = 4.5, Length = 9, Width = 10, X = 0, Rise = 0, Slide = 4, Period = 5 },
				{ Gap = 4.5, Length = 7, Width = 9, X = 0, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 6, Period = 5.5, Phase = 0.25 },
				{ Gap = 4.5, Length = 7, Width = 7, X = -3, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 5, Period = 5, Phase = 0.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 1.5, Slide = 5, Period = 5, Phase = 0.5 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0 },
			} },
			{ Name = "Wide swings", LastGap = 4.5, Steps = {
				{ Gap = 4, Length = 10, Width = 10, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 7, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 0, Slide = 7, Period = 5.5 },
				{ Gap = 4.5, Length = 6, Width = 7, X = -3, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 0, Slide = 7, Period = 5.5, Phase = 0.5 },
				{ Gap = 4.5, Length = 6, Width = 7, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 0, Slide = 6, Period = 5, Phase = 0.25 },
				{ Gap = 4.5, Length = 6, Width = 7, X = 0, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 4, Period = 4.5, Phase = 0.6 },
				{ Gap = 5, Length = 6, Width = 7, X = 0, Rise = 0 },
			} },
			{ Name = "Rafts uphill", LastGap = 4.5, Steps = {
				{ Gap = 4, Length = 10, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 5, Period = 5 },
				{ Gap = 4.5, Length = 7, Width = 8, X = 0, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 5, Period = 4.5, Phase = 0.5 },
				{ Gap = 4.5, Length = 7, Width = 8, X = 3, Rise = 1.5 },
				{ Gap = 4.5, Length = 9, Width = 9, X = 0, Rise = 0, Slide = 6, Period = 5, Phase = 0.2 },
				{ Gap = 4.5, Length = 7, Width = 8, X = -3, Rise = 1.5 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = -1.5 },
				{ Gap = 4.5, Length = 9, Width = 8, X = 0, Rise = 0, Slide = 6, Period = 4.5, Phase = 0.7 },
			} },
			{ Name = "Long ferries", LastGap = 4.5, Steps = {
				{ Gap = 4, Length = 10, Width = 10, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 13, Width = 6, X = 0, Rise = 0, Slide = 5, Period = 6 },
				{ Gap = 4.5, Length = 7, Width = 8, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 13, Width = 6, X = 0, Rise = 1.5, Slide = 5, Period = 6, Phase = 0.4 },
				{ Gap = 4.5, Length = 7, Width = 8, X = 3, Rise = 0 },
				{ Gap = 4.5, Length = 13, Width = 6, X = 0, Rise = 0, Slide = 6, Period = 6, Phase = 0.7 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0 },
				{ Gap = 4.5, Length = 6, Width = 7, X = -2, Rise = 1.5 },
			} },
		},
	},
	{ -- Level 4: spinning bars and vanishing platforms
		ShortcutWidth = 5,
		ShortcutGap = 8.5,
		ShortcutRoom = 2,
		Layouts = {
			{ Name = "Bars and blinks", LastGap = 5, Steps = {
				{ Gap = 4, Length = 14, Width = 12, X = 0, Rise = 0, Spinner = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 3, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 1.5, Spinner = true, Period = 4, Phase = 0.4 },
				{ Gap = 5, Length = 7, Width = 7, X = -3, Rise = 0, Vanish = true, Period = 4, Phase = 0.3 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 0, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.6 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
			} },
			{ Name = "Blinking pair", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 9, X = 0, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.8 },
				{ Gap = 4.5, Length = 7, Width = 7, X = -3, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 1.5, Spinner = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 3, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.3 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 1.5, Spinner = true, Period = 4, Phase = 0.6 },
			} },
			{ Name = "Three bars", LastGap = 5, Steps = {
				{ Gap = 4, Length = 14, Width = 12, X = 0, Rise = 0, Spinner = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 3, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 0, Spinner = true, Period = 4, Phase = 0.5 },
				{ Gap = 5, Length = 7, Width = 7, X = -3, Rise = 1.5 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.2 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 0, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 1.5, Spinner = true, Period = 4, Phase = 0.25 },
			} },
			{ Name = "Blink path", LastGap = 5, Steps = {
				{ Gap = 4, Length = 8, Width = 9, X = 0, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = -3, Rise = 0, Vanish = true, Period = 4 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 0, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = 3, Rise = 0, Vanish = true, Period = 4, Phase = 0.4 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 0, Spinner = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.6 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 0, Rise = 1.5 },
			} },
			{ Name = "Climbing blinks", LastGap = 5, Steps = {
				{ Gap = 4, Length = 14, Width = 12, X = 0, Rise = 0, Spinner = true, Period = 4 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 1.5, Vanish = true, Period = 4 },
				{ Gap = 4.5, Length = 7, Width = 7, X = -3, Rise = 0 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 1.5, Vanish = true, Period = 4, Phase = 0.35 },
				{ Gap = 4.5, Length = 7, Width = 7, X = 3, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 12, X = 0, Rise = 1.5, Spinner = true, Period = 4, Phase = 0.3 },
				{ Gap = 5, Length = 7, Width = 7, X = 0, Rise = 0, Vanish = true, Period = 4, Phase = 0.6 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = -1.5 },
			} },
		},
	},
	{ -- Level 5: everything together, on small platforms
		ShortcutWidth = 4.5,
		ShortcutGap = 9,
		ShortcutRoom = 0.75,
		Layouts = {
			{ Name = "A bit of everything", LastGap = 5.5, Steps = {
				{ Gap = 4.5, Length = 8, Width = 8, X = 0, Rise = 0 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 5, Period = 4 },
				{ Gap = 5, Length = 6, Width = 6, X = 2, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 0, Spinner = true, Period = 3.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = -2, Rise = 0 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 1.5, Slide = 6, Period = 4, Phase = 0.5 },
				{ Gap = 5, Length = 14, Width = 3.5, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
			{ Name = "Beam start", LastGap = 5.5, Steps = {
				{ Gap = 4.5, Length = 8, Width = 8, X = 0, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 3.5, X = -2, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 1.5, Slide = 5, Period = 4 },
				{ Gap = 5, Length = 6, Width = 6, X = 2, Rise = 0 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 0, Spinner = true, Period = 3.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.4 },
				{ Gap = 5, Length = 6, Width = 6, X = -2, Rise = 1.5 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 6, Period = 4, Phase = 0.3 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
			{ Name = "Bar first", LastGap = 5.5, Steps = {
				{ Gap = 4.5, Length = 8, Width = 8, X = 0, Rise = 0 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 0, Spinner = true, Period = 3.5 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 6, Period = 4, Phase = 0.2 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = -2, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 3.5, X = 0, Rise = 0 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 5, Period = 4, Phase = 0.6 },
				{ Gap = 5, Length = 6, Width = 6, X = 2, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.3 },
			} },
			{ Name = "Double beams", LastGap = 5.5, Steps = {
				{ Gap = 4.5, Length = 8, Width = 8, X = 0, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 3.5, X = 0, Rise = 0 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 5, Period = 4 },
				{ Gap = 5, Length = 14, Width = 3.5, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.5 },
				{ Gap = 5, Length = 6, Width = 6, X = -2, Rise = 0 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 1.5, Spinner = true, Period = 3.5, Phase = 0.4 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 2, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.2 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 0, Rise = 0 },
			} },
			{ Name = "Quick blinks", LastGap = 5, Steps = {
				{ Gap = 4.5, Length = 8, Width = 8, X = 0, Rise = 0 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 0, Vanish = true, Period = 3.5, Phase = 0.78 },
				{ Gap = 5, Length = 6, Width = 6, X = 0, Rise = 1.5 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 0, Slide = 6, Period = 4 },
				{ Gap = 5, Length = 6, Width = 6, X = -2, Rise = 0 },
				{ Gap = 5, Length = 12, Width = 11, X = 0, Rise = 0, Spinner = true, Period = 3.5 },
				{ Gap = 5, Length = 8, Width = 7, X = 0, Rise = 1.5, Slide = 5, Period = 4, Phase = 0.5 },
				{ Gap = 5.5, Length = 6, Width = 6, X = 2, Rise = 0 },
				{ Gap = 5, Length = 14, Width = 3.5, X = 0, Rise = 0 },
			} },
		},
	},
}

local CourseLayouts = {}

CourseLayouts.LevelCount = #LEVELS

-- How many different parkours a level has. Each can also be mirrored.
function CourseLayouts.getCount(level: number): number
	return #LEVELS[level].Layouts
end

function CourseLayouts.get(level: number, index: number, mirrored: boolean): Course
	local entry = LEVELS[level]
	local layout = entry.Layouts[index]
	local steps: { Step } = {}
	local left = 0
	for _, step in layout.Steps do
		local copy = table.clone(step)
		if mirrored then
			copy.X = -step.X
			if step.Slide then
				copy.Phase = ((step.Phase or 0) + 0.5) % 1 -- starts towards the other side
			end
		end
		table.insert(steps, copy)
		left = math.min(left, copy.X - copy.Width / 2 - (copy.Slide or 0))
	end
	-- The shortcut is always on the left.
	return {
		Name = layout.Name,
		Steps = steps,
		LastGap = layout.LastGap,
		Shortcut = { X = left - entry.ShortcutRoom - entry.ShortcutWidth / 2, Width = entry.ShortcutWidth, Gap = entry.ShortcutGap },
	}
end

return CourseLayouts
