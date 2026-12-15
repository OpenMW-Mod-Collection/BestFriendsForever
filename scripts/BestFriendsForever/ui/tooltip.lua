---@diagnostic disable: param-type-mismatch, need-check-nil, undefined-field
---@omw-context player
local util = require("openmw.util")
local v2 = util.vector2
local ui = require("openmw.ui")
local I = require("openmw.interfaces")
local async = require("openmw.async")
local storage = require("openmw.storage")

local settingsCache = require("scripts.BestFriendsForever.utils.settingsCache")
local commonUI = require("scripts.BestFriendsForever.utils.commonUI")

local OUTER_PADDING = commonUI.Sizes.BOX_OUTER_PADDING
local FIELD_GAP = 2
local spacerVisibleSize = v2(0, FIELD_GAP)
local spacerHiddenSize = v2(0, 0)
local CURSOR_GAP = 2
local cursorPlacements = {
    ["Top Left"] = { anchor = v2(1, 1), offset = v2(-CURSOR_GAP, -CURSOR_GAP) },
    ["Top Right"] = { anchor = v2(0, 1), offset = v2(CURSOR_GAP, -CURSOR_GAP) },
    ["Bottom Left"] = { anchor = v2(1, 0), offset = v2(-CURSOR_GAP, CURSOR_GAP) },
    ["Bottom Right"] = { anchor = v2(0, 0), offset = v2(16, 16) },
}
local defaultCursorPlacement = cursorPlacements["Bottom Right"]

local tooltipUI = {}
local registeredFields = {}
local fieldsCache
local fieldSpacers = {}
local settings

local function nameTaken(name)
    for _, definition in ipairs(registeredFields) do
        if definition.name == name then
            return true
        end
    end
    return false
end

---@class TooltipFieldDef
---@field name string Unique field name.
---@field order number? sort weight, defaults to 100.
---@field visibleWhen? fun(followerState: table, followerData: FollowerData): boolean|nil
---@field toggleKey string? Tooltip field setting that can hide the field.
---@field textColor? openmw.util.Color Text color override for text fields.
---@field getText? fun(followerState: table, followerData: FollowerData): string|nil
---@field getLayout? fun(followerState: table, followerData: FollowerData): openmw.ui.Layout|nil

---@param definition TooltipFieldDef
function tooltipUI.registerField(definition)
    if type(definition) ~= "table" then
        error("registerFollowerTooltipField: definition must be a table", 2)
    end
    if type(definition.name) ~= "string" or definition.name == "" then
        error("registerFollowerTooltipField: name must be a non-empty string", 2)
    end
    if nameTaken(definition.name) then
        error(("registerFollowerTooltipField: '%s' is already registered"):format(definition.name), 2)
    end

    local hasText = type(definition.getText) == "function"
    local hasLayout = type(definition.getLayout) == "function"
    if hasText == hasLayout then
        error("registerFollowerTooltipField: provide exactly one of getText or getLayout", 2)
    end

    if definition.visibleWhen ~= nil and type(definition.visibleWhen) ~= "function" then
        error("registerFollowerTooltipField: visibleWhen must be a function", 2)
    end

    local order = tonumber(definition.order) or 100
    if order ~= order or order == math.huge or order == -math.huge then
        error("registerFollowerTooltipField: order must be a finite number", 2)
    end

    registeredFields[#registeredFields + 1] = {
        name = definition.name,
        layoutName = "followerTooltip_" .. definition.name,
        order = order,
        visibleWhen = definition.visibleWhen,
        toggleKey = definition.toggleKey,
        textColor = definition.textColor,
        getText = definition.getText,
        getLayout = definition.getLayout,
    }
    fieldsCache = nil
end

local function allFields()
    if fieldsCache then
        return fieldsCache
    end

    local fields = {}
    for _, definition in ipairs(registeredFields) do
        fields[#fields + 1] = definition
    end

    table.sort(fields, function(a, b)
        if a.order ~= b.order then
            return a.order < b.order
        end
        return a.name < b.name
    end)
    fieldsCache = fields
    return fields
end

local function newFieldLayout(definition)
    local name = definition.layoutName
    if definition.getLayout then
        return {
            name = name,
            type = ui.TYPE.Container,
            props = { visible = false },
            content = ui.content {},
        }
    end
    local props = {
        textSize = 16,
        textShadow = true,
        textAlignH = ui.ALIGNMENT.Center,
        textAlignV = ui.ALIGNMENT.Center,
        autoSize = true,
        size = v2(0, 0),
        visible = false,
    }
    if definition.textColor then
        props.textColor = definition.textColor
    end
    return {
        name = name,
        template = I.MWUI.templates.textNormal,
        props = props,
    }
end

function tooltipUI.create(layer)
    local definitions = allFields()
    local content = ui.content {}
    fieldSpacers = {}
    for index, definition in ipairs(definitions) do
        definition.lastText = nil
        definition.lastLayout = nil
        definition.lastVisible = nil
        content:add(newFieldLayout(definition))
        if index < #definitions then
            local spacer = { props = { size = spacerVisibleSize } }
            content:add(spacer)
            fieldSpacers[definition.name] = spacer
        end
    end

    local fields = {
        name = "followerTooltipFields",
        type = ui.TYPE.Flex,
        props = {
            horizontal = false,
            arrange = ui.ALIGNMENT.Center,
        },
        content = content,
    }
    local horizontallyPadded = {
        name = "followerTooltipHorizontalPadding",
        type = ui.TYPE.Flex,
        props = { horizontal = true },
        content = ui.content {
            commonUI.intervalH(OUTER_PADDING),
            fields,
            commonUI.intervalH(OUTER_PADDING),
        },
    }
    local outer = {
        name = "followerTooltipOuterPadding",
        type = ui.TYPE.Flex,
        props = { horizontal = false },
        content = ui.content {
            commonUI.intervalV(OUTER_PADDING),
            horizontallyPadded,
            commonUI.intervalV(OUTER_PADDING),
        },
    }
    local layout = {
        name = "followerTooltip",
        layer = layer,
        template = I.MWUI.templates.boxSolid,
        props = {
            position = v2(0, 0),
            visible = false,
        },
        content = ui.content { outer },
    }
    return ui.create(layout)
end

local function getFieldsLayout(tooltipElement)
    local rootContent = tooltipElement and tooltipElement.layout and tooltipElement.layout.content
    local outer = rootContent and rootContent.followerTooltipOuterPadding
    local horizontal = outer and outer.content and outer.content.followerTooltipHorizontalPadding
    return horizontal and horizontal.content and horizontal.content.followerTooltipFields
end

---@param tooltipElement openmw.ui.Element|nil
---@return openmw.ui.Content|table
function tooltipUI.getFields(tooltipElement)
    local fields = getFieldsLayout(tooltipElement)
    return fields and fields.content or {}
end

local function isAllowed(definition, enabledFields, followerState, followerData)
    if definition.visibleWhen
        and not definition.visibleWhen(followerState, followerData) then
        return false
    end
    if definition.toggleKey and enabledFields and enabledFields[definition.toggleKey] == false then
        return false
    end
    return true
end

function tooltipUI.placeAtCursor(tooltipElement, mousePosition)
    local placement = cursorPlacements[settings.tooltipPosition] or defaultCursorPlacement
    tooltipElement.layout.props.anchor = placement.anchor
    tooltipElement.layout.props.position = mousePosition + placement.offset
end

function tooltipUI.update(tooltipElement, fData)
    local fields = getFieldsLayout(tooltipElement)
    if not fields then
        return
    end
    local layouts = fields.content
    local toggles = settings.enabledFields
    local followerState = fData.followerState
    for _, definition in ipairs(allFields()) do
        local field = layouts[definition.layoutName]
        if field then
            local isVisible = false
            if isAllowed(definition, toggles, followerState, fData) then
                local visible
                if definition.getLayout then
                    local layout = definition.getLayout(followerState, fData)
                    if definition.lastLayout ~= layout then
                        field.content = ui.content { layout }
                        definition.lastLayout = layout
                    end
                    visible = layout ~= nil
                else
                    local text = definition.getText(followerState, fData)
                    if definition.lastText ~= text then
                        field.props.text = text
                        definition.lastText = text
                    end
                    visible = text ~= nil
                end
                isVisible = visible
            end
            if definition.lastVisible ~= isVisible then
                field.props.visible = isVisible
                if not definition.getLayout then
                    field.props.autoSize = isVisible
                end
                local spacer = fieldSpacers[definition.name]
                if spacer then
                    spacer.props.size = isVisible and spacerVisibleSize or spacerHiddenSize
                end
                definition.lastVisible = isVisible
            end
        end
    end
    tooltipElement:update()
end

settings = settingsCache.new(storage.playerSection("SettingsBestFriendsForever_tooltip"), async)

return tooltipUI
