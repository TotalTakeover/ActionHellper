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

---@alias ActionUpdates table<Action, {
--- title:       function?,
--- toggleColor: boolean?,
--- hoverColor:  boolean?,
--- }>

-- The structure of a page table.  
-- A PageTable consists of a series of nested tables, each table having a `name` and optionally an item.  
-- After calling `createPages`, each table will also contain `page`, named after `name`.  
-- After calling `createPageMap`, each table will also contain `forwardActs`. (if it has a parent PageTable)
---@alias PageTable {
--- name: string,
--- page: Page,
--- item: Minecraft.itemID | table<integer, Minecraft.itemID>?,
--- forwardActs: table<integer, Action>?,
--- backAct: Action?,
--- [integer]: PageTable?,
--- }

-- Colors that are shared between actions.  
-- `primary` is used to control the header of an action's title.  
-- `secondary` is used to control the body of an action's title.  
-- `active` is used to control the toggle color of an action.  
-- `hover` is used to control the hover color of an action.
---@alias ActionColors {
--- primary:   string,
--- secondary: string,
--- active:    Vector3,
--- hover:     Vector3,
--- }

-- An API for handling and hellping create actions and pages.
---@class ActionHellper
-- Updates that are applied to actions.
---@field updates ActionUpdates
-- Used to store actions to share between scripts.
---@field acts table<string, Action>
-- Used to store colors shared by actions.
---@field colors ActionColors
local actionHellper = {
	updates = {},
	acts    = {},
	colors  = {}
}

-- Action API's metatable index
local actionIndex = figuraMetatables.Action.__index

-- Functions that are created/overwritten for the action API to do custom things.
--- @class Action
local newMethods = {}

-- Helps create tables for `actionHellper.actUpdates`.
---@param act Action #
-- The action that acts as a key for any functions/flags associated with it.
local function actSetup(act)
	actionHellper.updates[act] = actionHellper.updates[act] or {}
	return actionHellper.updates[act]
end

-- The original method for setting action titles.
local titleMethod = actionIndex(nil, "setTitle")

-- Similar to the title function, this instead takes a function rather then a string, and saves it for later use.  
-- It will still preform the normal `setTitle` function.
---@param func function #
-- The function that will be saved to the action, and preformed.
---@param sync? SyncObject #
-- If provided with a sync object from my `LetThatSyncFig` library, add the title function to the sync's function list.
--
---@see Action.setTitle
---@return self
function newMethods:setCustomTitle(func, sync)
	
	-- Table containing functions/tags keyed to an action.
	local act = actSetup(self)
	
	-- The function used to update an action's title.
	act.title = function() titleMethod(self, func()) end
	
	-- Apply function to sync if it exists.
	if sync then sync:addFuncs(act.title) end
	
	-- Call original method with function provided.
	return titleMethod(self, func())
	
end

-- Copy to alias
newMethods.customTitle = newMethods.setCustomTitle

-- The original method for setting action hover colors.
local hoverMethod = actionIndex(nil, "setHoverColor")

-- Similar to the title function, this instead takes a function rather then a string, and saves it for later use.  
-- It will still preform the normal `setTitle` function.
---@param color? Vector3 #
-- The function that will be saved to the action, and preformed.
--
---@see Action.setHoverColor
---@return self
function newMethods:setCustomHoverColor(color)
	
	-- Create table (if not already existing)
	local act = actSetup(self)
	
	-- Flag act as updatable
	act.hoverColor = true
	
	-- Return action
	return hoverMethod(self, color)
	
end

-- Copy to alias
newMethods.customHoverColor = newMethods.setCustomHoverColor

-- Custom hover color function that can be updated later
local toggleMethod = actionIndex(nil, "setToggleColor")
function newMethods:setCustomToggleColor(color)
	
	-- Create table (if not already existing)
	local act = actSetup(self)
	
	-- Flag act as updatable
	act.toggleColor = true
	
	-- Return action
	return toggleMethod(self, color)
	
end

-- Copy to alias
newMethods.customToggleColor = newMethods.setCustomToggleColor

-- Functions that are wrapped in an item check
-- If the library script doesn't exist, skip this part
local itemStatus, itemCheck = pcall(require, "lib.ItemCheck")
if itemStatus then
	
	-- The item keys that will be modified.
	local itemCheckKeys = {
		"setItem",
		"setToggleItem",
		"setHoverItem"
	}
	
	-- Create item check functions to override methods.
	for i = 1, #itemCheckKeys do
		
		-- Current key
		local key = itemCheckKeys[i]
		
		-- Get old method
		local itemMethod = actionIndex(nil, key)
		
		-- Create wrapper around function
		newMethods[key] = function(self, ...)
			local item = itemCheck(...)
			return itemMethod(self, item)
		end
		
		-- Copy to alias
		newMethods[key:gsub("^set(%u)", string.lower)] = newMethods[key]
		
	end
	
end

-- Apply new functions to API
function figuraMetatables.Action.__index(self, key)
	return newMethods[key] or actionIndex(self, key)
end

-- Functions to help create pages and navigate between them.
---@class PageNavigation
-- The main/home page. This allows `actionHellper.pageNav.reset` to function.
---@field mainPage Page
actionHellper.pageNav = {}

-- The forward action the pages will use to navigate to new pages.  
-- Is a function, so that it can be created multiple times.
---@param pageTbl PageTable #
-- The page the forward action will be targeting.
---@param parentTbl PageTable #
-- The page the forward action will be made on.
function actionHellper.pageNav:forwardAct(pageTbl, parentTbl)
	
	-- Create and return action
	return parentTbl.page:newAction()
		:customTitle(function()
			return toJson(
				{text = pageTbl.name.." Settings", bold = true, color = actionHellper.colors.primary}
			)
		end)
		:onLeftClick(function() action_wheel:setPage(pageTbl.page) end)
		:item(type(pageTbl.item) == "table" and table.unpack(pageTbl.item --[[@as table]]) or pageTbl.item)
		:customHoverColor(actionHellper.colors.hover)
	
end

-- The back action the pages will use to navigate to previous pages.  
-- Is a function, so that it can be created multiple times.
---@param pageTbl PageTable #
-- The page the back action will be made on.
---@param parentTbl PageTable #
-- The page the back action will be targeting.
function actionHellper.pageNav:backAct(pageTbl, parentTbl)
	
	-- Create and return action
	return pageTbl.page:newAction()
		:customTitle(function()
			return toJson(
				{text = "Return to "..parentTbl.name.." Settings?", bold = true, color = actionHellper.colors.primary}
			)
		end)
		:onLeftClick(function() action_wheel:setPage(parentTbl.page) end)
		:onRightClick(function() action_wheel:setPage(self.mainPage) end)
		:item(type(parentTbl.item) == "table" and table.unpack(parentTbl.item --[[@as table]]) or parentTbl.item)
		:hoverColor(vectors.hexToRGB("FF5555"))
	
end

-- Takes a page layout table and creates pages for each index, providing it to the table for later use.
---@param pageTbl PageTable #
-- The table that will act as a guide for creating pages.
function actionHellper.pageNav:createPages(pageTbl)
	
	-- Create page/index
	pageTbl.page = action_wheel:newPage(pageTbl.name)
	
	-- Loop through page structure
	for i = 1, #pageTbl do
		self:createPages(pageTbl[i])
	end
	
	-- Return API
	return self
	
end

-- Takes a page layout table and removes pages that do not contain actions.
---@param pageTbl PageTable #
-- The table that will be checked for actions. (So long as it has a parent table)
---@param parentTbl? PageTable #
-- The parent of the table that is being checked.
---@param index? integer #
-- The index key of the current table being checked.
function actionHellper.pageNav:removeEmptyPages(pageTbl, parentTbl, index)
	
	-- Loop through page structure
	-- Reach bottom layers of pages before proceeding, working up, in reverse order
	for i = #pageTbl, 1, -1 do
		self:removeEmptyPages(pageTbl[i], pageTbl, i)
	end
	
	-- Check for actions
	if parentTbl then
		local actions = #pageTbl.page:getActions()
		if actions == 0 then
			
			-- Remove page from parent
			table.remove(parentTbl, index)
			
			-- Add child pages to parent if applicable
			for i = 1, #pageTbl do
				table.insert(parentTbl, pageTbl[i])
			end
			
		end
	end
	
	-- Return API
	return self
	
end

-- Takes a page layout table and creates forward and back actions for each page, if applicable.
---@param pageTbl PageTable #
-- The table that will hold the forward actions.
---@param parentTbl? PageTable #
-- The target of the `pageTbl`, where the forward actions will lead to.
function actionHellper.pageNav:createPageMap(pageTbl, parentTbl)
	
	-- Loop through page structure
	-- Reach bottom layers of pages before proceeding, working up
	for i = 1, #pageTbl do
		pageTbl.forwardActs = pageTbl.forwardActs or {}
		self:createPageMap(pageTbl[i], pageTbl)
	end
	
	-- Creates actions if parent page exists
	if parentTbl then
		
		-- Creates forward action for parent page/table
		table.insert(
			parentTbl.forwardActs,
			self:forwardAct(pageTbl, parentTbl)
		)
		
		-- Creates back action for current page/table
		pageTbl.backAct = self:backAct(pageTbl, parentTbl)
		
	end
	
	-- Return API
	return self
	
end

-- Return API
return actionHellper