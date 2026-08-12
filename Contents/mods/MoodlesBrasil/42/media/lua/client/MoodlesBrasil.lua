require "ISUI/ISUIElement"

local MoodlesBrasilUI = ISUIElement:derive("MoodlesBrasilUI")

local ICONS = {
    Endurance = "Status_DifficultyBreathing",
    Bleeding = "Status_Bleeding",
    Angry = "Mood_Angry",
    Stress = "Mood_Stressed",
    Thirst = "Status_Thirst",
    Panic = "Mood_Panicked",
    Hungry = "Status_Hunger",
    Injured = "Status_InjuredMinor",
    Pain = "Mood_Pained",
    Sick = "Mood_Nauseous",
    Bored = "Mood_Bored",
    Unhappy = "Mood_Sad",
    Tired = "Mood_Sleepy",
    HeavyLoad = "Status_HeavyLoad",
    Drunk = "Mood_Drunk",
    Wet = "Status_Wet",
    HasACold = "Mood_Ill",
    Dead = "Mood_Dead",
    Zombie = "Mood_Zombified",
    Windchill = "Status_Windchill",
    CantSprint = "Status_MovementRestricted",
    Uncomfortable = "Mood_Discomfort",
    NoxiousSmell = "Mood_NoxiousSmell",
    FoodEaten = "Status_FoodEaten",
    Hyperthermia = "Status_TemperatureHot",
    Hypothermia = "Status_TemperatureLow",
}

function MoodlesBrasilUI:new(player)
    local size = 56
    local width = 64
    -- Reserva o canto superior direito para o relogio e seus controles.
    local top = 155
    local ui = ISUIElement.new(self, getCore():getScreenWidth() - width - 20, top, width, getCore():getScreenHeight() - top - 20)
    ui.player = player
    ui.moodleSize = size
    ui.spacing = 4
    ui.topMargin = top
    ui.backgrounds = {}
    ui.icons = {}
    return ui
end

function MoodlesBrasilUI:getBackground(alignment, level)
    local kind = alignment == 1 and "good" or alignment == 2 and "bad" or "neutral"
    local key = kind .. "_" .. level
    if not self.backgrounds[key] then
        self.backgrounds[key] = getTexture("media/ui/MoodlesBrasil/" .. key .. ".png")
    end
    return self.backgrounds[key]
end

function MoodlesBrasilUI:getIcon(name)
    local iconName = ICONS[tostring(name)]
    if not iconName then return nil end
    if not self.icons[iconName] then
        self.icons[iconName] = getTexture("media/ui/MoodlesBrasil/Icons/" .. iconName .. ".png")
    end
    return self.icons[iconName]
end

function MoodlesBrasilUI:prerender()
    self:setX(getCore():getScreenWidth() - self.width - 20)
    self:setY(self.topMargin)
    self:setHeight(getCore():getScreenHeight() - self.topMargin - 20)
end

function MoodlesBrasilUI:drawRoundedRect(x, y, width, height, radius, alpha, red, green, blue)
    self:drawRect(x + radius, y, width - radius * 2, height, alpha, red, green, blue)
    self:drawRect(x, y + radius, width, height - radius * 2, alpha, red, green, blue)

    -- Pequenos degraus suavizam os quatro cantos mesmo sem uma API de arco.
    for step = 1, radius - 1 do
        local inset = math.floor(math.sqrt(radius * radius - (radius - step) * (radius - step)))
        local stripWidth = width - inset * 2
        self:drawRect(x + inset, y + step - 1, stripWidth, 1, alpha, red, green, blue)
        self:drawRect(x + inset, y + height - step, stripWidth, 1, alpha, red, green, blue)
    end
end

function MoodlesBrasilUI:drawMoodleName(moodles, moodleType, moodleY)
    local title = moodles:getMoodleDisplayString(moodleType)
    if not title or title == "" then return end

    local padding = 8
    local textWidth = getTextManager():MeasureStringX(UIFont.Small, title)
    local textHeight = getTextManager():MeasureStringY(UIFont.Small, title)
    local boxWidth = textWidth + padding * 2
    local boxHeight = textHeight + padding
    local boxX = -boxWidth - 6

    -- Se nao houver espaco a esquerda, abre o nome do lado direito.
    if self.x + boxX < 0 then boxX = self.moodleSize + 6 end

    local boxY = moodleY + math.floor((self.moodleSize - boxHeight) / 2)
    local radius = 6
    -- A forma escura interna repete a curva externa, criando uma borda
    -- amarela uniforme em todo o arredondamento.
    self:drawRoundedRect(boxX, boxY, boxWidth, boxHeight, radius, 0.9, 0.9, 0.75, 0.2)
    self:drawRoundedRect(boxX + 2, boxY + 2, boxWidth - 4, boxHeight - 4, radius - 2, 0.96, 0.03, 0.04, 0.04)
    self:drawText(title, boxX + padding, boxY + 4, 1, 1, 1, 1, UIFont.Small)
end

function MoodlesBrasilUI:render()
    if not self.player then return end

    local moodles = self.player:getMoodles()
    if not moodles then return end

    local y = 0
    local values = Registries.MOODLE_TYPE:values()
    for index = 0, values:size() - 1 do
        local moodleType = values:get(index)
        local level = moodles:getMoodleLevel(moodleType)
        local visible = level > 0

        if moodleType == MoodleType.FOOD_EATEN then
            visible = level >= 3
        end

        if visible then
            local background = self:getBackground(moodles:getGoodBadNeutral(moodleType), level)
            local icon = self:getIcon(moodleType:getTranslationName())

            if background then
                self:drawTextureScaled(background, 0, y, self.moodleSize, self.moodleSize, 1)
            end
            if icon then
                -- Mantem o icone dentro da area util, sem cobrir a moldura
                -- nem os quatro indicadores posicionados na lateral direita.
                self:drawTextureScaled(icon, 5, y + 10, 36, 36, 1)
            end

            local mouseX, mouseY = self:getMouseX(), self:getMouseY()
            if mouseX >= 0 and mouseX <= self.moodleSize and
                mouseY >= y and mouseY <= y + self.moodleSize then
                self:drawMoodleName(moodles, moodleType, y)
            end
            y = y + self.moodleSize + self.spacing
        end
    end
    self:setHeight(math.max(self.moodleSize, y))
end

local moodlesBrasil

local function hideVanillaMoodles()
    if not moodlesBrasil or not MoodlesUI or not MoodlesUI.getInstance then return end
    local vanilla = MoodlesUI.getInstance()
    if vanilla and vanilla:isVisible() then
        vanilla:setVisible(false)
    end
end

local function createMoodlesBrasil(playerIndex, player)
    if playerIndex ~= 0 or moodlesBrasil then return end
    moodlesBrasil = MoodlesBrasilUI:new(player)
    moodlesBrasil:initialise()
    moodlesBrasil:addToUIManager()
end

Events.OnCreatePlayer.Add(createMoodlesBrasil)
Events.OnPreUIDraw.Add(hideVanillaMoodles)
