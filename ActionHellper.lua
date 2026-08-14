-- ActionHellper
-- By:
--   _________  ________  _________  ________  ___
--  |\___   ___\\   __  \|\___   ___\\   __  \|\  \
--  \|___ \  \_\ \  \|\  \|___ \  \_\ \  \|\  \ \  \
--       \ \  \ \ \  \\\  \   \ \  \ \ \   __  \ \  \
--        \ \  \ \ \  \\\  \   \ \  \ \ \  \ \  \ \  \____
--         \ \__\ \ \_______\   \ \__\ \ \__\ \__\ \_______\
--          \|__|  \|_______|    \|__|  \|__|\|__|\|_______|
--
-- Version: 1.0.0

-- Disables code if not avatar host
if not host:isHost() then return end

-- Create API
local actionHellper = {}

--[[
	This portion of the script handles adding and rewriting functions in the action api.
	Custom functions:
		These functions work like normal, but preform additional tasks.
		The custom title function stores the act and its function it recieves for later use, and preforms it like normal.
		The color functions store the act and flags it to be updated later with external scripts.
	Item Functions:
		Item functions are being adjusted to allow them to take multiple args.
		This is because Minecraft's items vary across versions, and may not exist at all.
		So, the multiple args act as a backup, incase the desired item doesnt exist.
		`itemCheck` checks each entry in varargs, and picks the first one that exists.
		All this part does is wrap that function in the `action_wheel` api's item functions.
--]]

-- Action API's metatable index
local actionIndex = figuraMetatables.Action.__index

-- Functions that are created/overwritten for the action API to do custom things
--- @class Action
actionHellper.newMethods = {}

-- Holds update functions with their actions as indexes
actionHellper.actUpdates = {}

-- Helps create tables for `actionHellper.actUpdates`
local function actSetup(self)
	actionHellper.actUpdates[self] = actionHellper.actUpdates[self] or {}
	return actionHellper.actUpdates[self]
end

-- Custom title function that can be updated later
local titleMethod = actionIndex(nil, "setTitle")
function actionHellper.newMethods:setCustomTitle(func, sync)
	
	-- Create table (if not already existing)
	local act = actSetup(self)
	
	-- Add function to table
	act.title = function() self:title(func()) end
	
	-- If provided with a sync object from my `LetThatSyncFig` library, add the title to the functions that are updated
	if sync then
		sync:addFunc(act.title)
	end
	
	-- Return action
	return titleMethod(self, func())
	
end

-- Copy to alias
actionHellper.newMethods.customTitle = actionHellper.newMethods.setCustomTitle

-- Custom hover color function that can be updated later
local hoverMethod = actionIndex(nil, "setHoverColor")
function actionHellper.newMethods:setCustomHoverColor(color)
	
	-- Create table (if not already existing)
	local act = actSetup(self)
	
	-- Flag act as updateable
	act.hoverColor = true
	
	-- Return action
	return hoverMethod(self, color)
	
end

-- Copy to alias
actionHellper.newMethods.customHoverColor = actionHellper.newMethods.setCustomHoverColor

-- Custom hover color function that can be updated later
local toggleMethod = actionIndex(nil, "setToggleColor")
function actionHellper.newMethods:setCustomToggleColor(color)
	
	-- Create table (if not already existing)
	local act = actSetup(self)
	
	-- Flag act as updateable
	act.toggleColor = true
	
	-- Return action
	return toggleMethod(self, color)
	
end

-- Copy to alias
actionHellper.newMethods.customToggleColor = actionHellper.newMethods.setCustomToggleColor

-- Functions that are wrapped in an item check
-- If the library script doesnt exist, skip this part
local itemStatus, itemCheck = pcall(require, "lib.ItemCheck")
if itemStatus then
	
	local itemCheckKeys = {
		"setItem",
		"setToggleItem",
		"setHoverItem"
	}
	
	-- Create itemcheck functions to override methods
	for _, key in ipairs(itemCheckKeys) do
		
		-- Get old method
		local itemMethod = actionIndex(nil, key)
		
		-- Create wrapper around function
		actionHellper.newMethods[key] = function(self, ...)
			local item = itemCheck(...)
			return itemMethod(self, item)
		end
		
		-- Copy to alias
		actionHellper.newMethods[key:gsub("^set(%u)", string.lower)] = actionHellper.newMethods[key]
		
	end
	
end

-- Apply new functions to API
function figuraMetatables.Action.__index(self, key)
	return actionHellper.newMethods[key] or actionIndex(self, key)
end

--[[
	This portion of the script handles page creation and navigation.
	Pages are created using a page structure table, so they are created in a specific order.
	These pages are stored in the structure for ease of access.
	Pages can be removed from the structure, optionally, if they contain no actions.
	"Forward" and "Back" actions can be added to pages to help navigate the structure.
	`navMap` handles the steps the actions take to reach a page.
--]]

-- Functions to help create pages and navigate between them
actionHellper.pageNav = {}

-- Takes a page layout table and creates pages for each index, providing it to the table for later use
function actionHellper.pageNav.createPages(pageTable)
	
	-- Create page/index
	pageTable.page = action_wheel:newPage(pageTable.name)
	pageTable.name = nil -- You can just use `:getTitle()` to get the name
	
	-- Loop through page structure
	for _, nextPage in ipairs(pageTable) do
		actionHellper.pageNav.createPages(nextPage)
	end
	
end

-- Takes a page layout table and removes pages that do not contain actions
function actionHellper.pageNav.removeEmptyPages(pageTable, parentTable, index)
	
	-- Loop through page structure
	-- Reach bottom layers of pages before proceeding, working up, in reverse order
	for i = #pageTable, 1, -1 do
		actionHellper.pageNav.removeEmptyPages(pageTable[i], pageTable, i)
	end
	
	-- Check for actions
	if parentTable then
		local actions = #pageTable.page:getActions()
		if actions == 0 then
			
			-- Remove page from parent
			table.remove(parentTable, index)
			
			-- Add child pages to parent if applicable
			for _, child in ipairs(pageTable) do
				table.insert(parentTable, child)
			end
			
		end
	end
	
end

-- Takes a page layout table and creates forward and back actions for each page, if applicable
function actionHellper.pageNav.createPageMap(pageTable, parentTable)
	
	-- Nil check
	parentTable = parentTable or {}
	
	-- Loop through page structure
	-- Reach bottom layers of pages before proceeding, working up
	for _, nextPage in ipairs(pageTable) do
		pageTable.forwardActs = pageTable.forwardActs or {}
		actionHellper.pageNav.createPageMap(nextPage, pageTable)
	end
	
	-- Creates actions if parent page exists
	if parentTable.page then
		
		-- Creates forward action for parent page/table
		if actionHellper.pageNav.forwardAct then
			local forwardAct = actionHellper.pageNav.forwardAct(pageTable, parentTable)
			table.insert(parentTable.forwardActs, forwardAct)
		end
		
		-- Adds back action to current page/table
		if actionHellper.pageNav.backAct then
			pageTable.page:action(-1, actionHellper.pageNav.backAct)
		end
		
	end
	
end

-- Logs pages path for navigation
local navMap = {}

-- Go forward a page
function actionHellper.pageNav.descend(page)
	table.insert(navMap, action_wheel:getCurrentPage())
	action_wheel:setPage(page)
end

-- Go back a page
function actionHellper.pageNav.ascend()
	action_wheel:setPage(table.remove(navMap, #navMap))
end

-- Reset to main page
function actionHellper.pageNav.reset()
	navMap = {}
	action_wheel:setPage(actionHellper.pageNav.mainPage)
end

-- Table to host actions to share between scripts
actionHellper.acts = {}

-- Return API
return actionHellper