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

-- An API for handling and hellping create actions and pages.
---@class ActionHellper
-- Used to store actions to share between scripts.
---@field acts table<string, Action>
local actionHellper = {
	acts = {}
}

-----------------------
--- Metatable Setup ---
-----------------------

-- Functions that are created/overwritten for the action API to do custom things.
---@class Action
local newMethods = {}

-- Action API's metatable index
local actionIndex = figuraMetatables.Action.__index

-- Apply new functions to API
function figuraMetatables.Action.__index(self, key)
	return newMethods[key] or actionIndex(self, key)
end

----------------------
--- Item Functions ---
----------------------

-- Checks item ids and selects the first id that exists, and returns it.
---@param ... Minecraft.itemID
local function itemCheck(...)
	
	-- Gather varargs
	local items = {...}
	
	-- Loop through varargs to
	for i = 1, #items do
		local exists, itemStack = pcall(world.newItem, items[i])
		if exists then return itemStack end
	end
	
end

-- The original method for setting an action's item.
local itemMethod = actionIndex(nil, "setItem")

-- A modified item method; checks and selects the first item that exists.
---@param ... Minecraft.itemID
---@return self
function newMethods:setItem(...)
	return itemMethod(self, itemCheck(...))
end

-- Copy to alias
newMethods.item = newMethods.setItem

-- The original method for setting an action's toggle item.
local toggleItemMethod = actionIndex(nil, "setToggleItem")

-- A modified toggle item method; checks and selects the first item that exists.
---@param ... Minecraft.itemID #
---@return self
function newMethods:setToggleItem(...)
	return toggleItemMethod(self, itemCheck(...))
end

-- Copy to alias
newMethods.toggleItem = newMethods.setToggleItem

-- The original method for setting an action's hover item.
local hoverItemMethod = actionIndex(nil, "setHoverItem")

-- A modified hover item method; checks and selects the first item that exists.
---@param ... Minecraft.itemID #
---@return self
function newMethods:setHoverItem(...)
	return hoverItemMethod(self, itemCheck(...))
end

-- Copy to alias
newMethods.hoverItem = newMethods.setHoverItem

------------------------
--- Scroll Functions ---
------------------------

-- A multiplicative modifier to the direction of an action's scroll function.
local scrollMod = 1

-- Checks if the mouse forward key is being pressed.
events.MOUSE_PRESS:register(function(id, state)
	if action_wheel:isEnabled() then
		scrollMod = id == 4 and state ~= 0 and 10 or 1
	end
end, "actionScrollModifier")

-- The original method for setting an action's scroll action.
local scrollMethod = actionIndex(nil, "setOnScroll")

-- A modified scroll method; allows the function's direction to be modified.
---@param mod? true
---@return self
function newMethods:setOnScroll(func, mod)
	
	-- Adjust function to allow key modifiers to increase scroll speed
	if mod then
		self.scroll = function(dir) func(dir * scrollMod, self) end
		return self
	end
	
	-- Return action normally if not modified
	return scrollMethod(self, func)
	
end

-- Copy to alias
newMethods.onScroll = newMethods.setOnScroll

----------------------
--- Page Functions ---
----------------------

-- Functions to help create pages and navigate between them.
---@class ActionHellper.PageNavigation
-- The main/home page. This allows `actionHellper.pageNav.reset` to function.
---@field mainPage Page
actionHellper.pageNav = {}

-- The structure of a page table.  
-- A PageTable consists of a series of nested tables, each table having a `name` and optionally an item.  
-- After calling `createPages`, each table will also contain `page`, named after `name`.  
-- After calling `createPageMap`, each table will also contain `forwardActs`. (if it has a parent PageTable)
---@alias PageTable {
--- name:  string,
--- page:  Page,
--- item?: Minecraft.itemID | Minecraft.itemID[],
--- forwardActs?: Action[],
--- backAct?:     Action,
--- [integer]:    PageTable,
--- }

-- The forward action the pages will use to navigate to new pages.  
-- Is a function, so that it can be created multiple times.
---@param pageTbl PageTable #
-- The page the forward action will be targeting.
---@param parentTbl PageTable #
-- The page the forward action will be made on.
function actionHellper.pageNav:forwardAct(pageTbl, parentTbl)
	
	-- Create and return action
	return parentTbl.page:newAction()
		:title(function()
			return toJson(
				{text = pageTbl.name.." Settings", bold = true, color = actionHellper.colors.header}
			)
		end)
		:onLeftClick(function() action_wheel:setPage(pageTbl.page) end)
		:item(type(pageTbl.item) == "table" and table.unpack(pageTbl.item --[[@as table]]) or pageTbl.item)
		:hoverColor(actionHellper.colors.hover)
	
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
		:title(function()
			return toJson(
				{text = "Return to "..parentTbl.name.." Settings?", bold = true, color = actionHellper.colors.header}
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

-----------------------
--- Color Functions ---
-----------------------

-- Actions saved in this table contain flags to allow the updater functions to handle them.
---@type table<Action, {
--- title?:       function,
--- hoverColor?:  boolean,
--- toggleColor?: boolean,
--- }>
actionHellper.updates = {}

-- Creates a table in the updates table for the given action.
---@param act Action
local function createActUpdate(act)
	
	-- Create table
	actionHellper.updates[act] = {}
	
	-- Return table
	return actionHellper.updates[act]
	
end

-- The original method for setting an action's title.
local titleMethod = actionIndex(nil, "setTitle")

-- A modified title method; allows a function to be saved for use elsewhere.
---@param title? string | fun(): string
---@return self
function newMethods:setTitle(title)
	
	-- If function found, save function to allow it to be updated elsewhere
	if type(title) == "function" then
		
		-- Get action updates table
		local act = actionHellper.updates[self] or createActUpdate(self)
		
		-- The function used to update an action's title
		act.title = function()
			titleMethod(self, title())
		end
		
		-- Apply and return
		return titleMethod(self, title())
		
	end
	
	-- Apply and return
	return titleMethod(self, title)
	
end

-- Copy to alias
newMethods.title = newMethods.setTitle

-- The original method for setting an action's hover color.
local hoverMethod = actionIndex(nil, "setHoverColor")

-- A modified hover color method; allows the action to be flagged for updating elsewhere.
---@param custom_g? number | true #
-- The colors green value, or the flag for updating the color elsewhere.
---@param custom? true #
-- The flag for updating the color elsewhere.
---@return self
function newMethods:setHoverColor(vec_r, custom_g, b, custom)
	
	-- If custom set, allow action to be flagged to be updated elsewhere
	if (custom or custom_g) == true then
		
		-- Get action updates table
		local act = actionHellper.updates[self] or createActUpdate(self)
		
		-- Flag act as updatable
		act.hoverColor = true
		
	end
	
	-- Apply and return
	if type(vec_r) == "Vector3" then
		return hoverMethod(self, vec_r)
	else
		return hoverMethod(self, vec_r, custom_g, b)
	end
	
end

-- Copy to alias
newMethods.hoverColor = newMethods.setHoverColor

-- The original method for setting an action's toggle color.
local toggleMethod = actionIndex(nil, "setToggleColor")

-- A modified toggle color method; allows the action to be flagged for updating elsewhere.
---@param custom_g? number | true #
-- The colors green value, or the flag for updating the color elsewhere.
---@param custom? true #
-- The flag for updating the color elsewhere.
---@return self
function newMethods:setToggleColor(vec_r, custom_g, b, custom)
	
	-- If custom set, allow action to be flagged to be updated elsewhere
	if (custom or custom_g) == true then
		
		-- Get action updates table
		local act = actionHellper.updates[self] or createActUpdate(self)
		
		-- Flag act as updatable
		act.toggleColor = true
		
	end
	
	-- Apply and return
	if type(vec_r) == "Vector3" then
		return toggleMethod(self, vec_r)
	else
		return toggleMethod(self, vec_r, custom_g, b)
	end
	
end

-- Copy to alias
newMethods.toggleColor = newMethods.setToggleColor

---------------------
--- Color Updater ---
---------------------

-- Functions that help control colors in action wheels, as well as house them.
---@class ActionHellper.Colors
-- Used to control the header of an action's title.
---@field header string
-- Used to control the body of an action's title.
---@field body string
-- Used to control the hover color of an action.
---@field hover Vector3
-- Used to control the toggle color of an action.
---@field toggle Vector3
actionHellper.colors = {}

-- Update colors for action wheels.
---@param colors {[string]: (string | Vector3)}
-- The colors that will be updated.  
-- Any keys should match already existing keys.
function actionHellper.colors:update(colors)
	
	-- Checks for if a change was applied.
	local wasChanged = false
	
	-- Iterates through each key provided and sets it in `actionHellper.colors`.
	for key, color in pairs(colors) do
		self[key] = color
		wasChanged = true
	end
	
	-- Preform update functions
	if wasChanged then
		for act, updateType in pairs(actionHellper.updates) do
			
			-- Apply updates if they exist, or flagged to be updated
			if updateType.title then updateType.title() end
			if updateType.hoverColor then act:hoverColor(self.hover) end
			if updateType.toggleColor then act:toggleColor(self.toggle) end
			
		end
	end
	
end

-- Return API
return actionHellper