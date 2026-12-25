--!strict
-- The models of the giant toad in World 1, by Crisp1237. Written by BlenderModels/Toad/toad.py: how big each one
-- is, and where its middle is. They are in ReplicatedStorage.ToadModels, only in the place and not in this repo.
local V = Vector3.new

return {
	Hinge = V(0, 46.02, -11.05), -- where the upper head turns. The head's own middle is seen from here
	Mouth = V(0, 47.4, 15), -- where the tongue comes out
	Belly = V(0, 27, -1),
	Models = {
		ToadBody = { Size = V(69.378, 48.88, 63.242), Middle = V(-0.31475, 23.4, 7.1162) },
		ToadBodyInk = { Size = V(70.035, 49.56, 63.896), Middle = V(-0.30566, 23.4, 7.1032) },
		ToadHead = { Size = V(45.5, 21.84, 38.257), Middle = V(0, 9.36, 14.815) },
		ToadHeadInk = { Size = V(46.18, 22.472, 38.916), Middle = V(0, 9.381, 14.81) },
		ToadTip = { Size = V(6.8, 3.8, 8), Middle = V(0, 0.2, 0) },
		ToadTipInk = { Size = V(7.16, 4.1598, 8.36), Middle = V(0, 0.19998, 0) },
		ToadTongue = { Size = V(4.2, 1.7568, 4), Middle = V(0, -0.096548, 0) },
		ToadTongueInk = { Size = V(3.88, 1.4398, 4), Middle = V(0, -0.096035, 0) },
	} :: { [string]: { Size: Vector3, Middle: Vector3 } },
}
