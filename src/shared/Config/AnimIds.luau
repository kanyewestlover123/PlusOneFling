--!strict
-- Uploaded animation ids, one per clip in Shared.Anim.Clips ("rbxassetid://123").
-- Empty until section 6 uploads them. An empty id makes AnimBuild register the clip's
-- KeyframeSequence in this session instead, which plays in Studio but only for the local
-- player (registered ids are session-local and do not replicate).
return {
	Hang = "",
	FlingTumble = "",
	Land = "",
	ZoneCheer = "",
	TrainIdle = "",
} :: { [string]: string }
