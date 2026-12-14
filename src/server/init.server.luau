--!strict
-- +1 Fling Power - server entry point.
-- Boots Knit (Services). Keep this file to the boot only; logic lives in Services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

Knit.AddServices(script.Services)

Knit.Start()
	:andThen(function()
		-- BUILD STAMP. If this exact line is not in Output on Play, Studio is NOT
		-- running the code on disk. Check the Rojo plugin is actually CONNECTED
		-- and syncing before debugging anything else - an established connection
		-- is not the same as an accepted one.
		print(`[+1 Fling Power] Server started - BUILD {GameConfig.Build}`)
	end)
	:catch(warn)
