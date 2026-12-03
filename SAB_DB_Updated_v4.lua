-- ============================================================================
-- PHANTIX 0.4.2 - SAB_DB_Updated_v4 (SAMSTAG CHRISTMAS / SANTA FUSE UPDATE)
-- ============================================================================
-- ANLEITUNG FUER SAMSTAG (NUR DIESE 4 VARIABLEN ANPASSEN!):
-- 1. NEW_BEST_TODAY: Den staerksten/besten neuen Brainrot vom Samstag eintragen
--    (Kandidaten aus den Leaks: "XMASMOBY", "SANTASANTASANTA", "FESTCAKE", "GIFTBOX")
-- 2. NEW_RITUAL: Falls ein neues Ritual kommt, Namen hier eintragen (sonst lassen)
-- 3. NEW_RITUAL_REWARD: Belohnung des neuen Rituals
-- 4. NEW_RITUAL_INGREDIENT: Zutat fuer das neue Ritual
-- ============================================================================

local NEW_BEST_TODAY        = "XMASMOBY"
local NEW_RITUAL            = "KEYMANRITUAL"
local NEW_RITUAL_REWARD     = "LOSKEYMEN"
local NEW_RITUAL_INGREDIENT = "KEYMAN"

local SAB_DB = {
    -- ========================================================================
    -- 1. AKTUELLE UPDATE- & ADMIN-ABUSE-FRAGEN (SAMSTAG WEIHNACHTS-UPDATE)
    -- ========================================================================
    ["best brainrot that was added in today update"] = NEW_BEST_TODAY,
    ["best brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["best brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["best brainrot that we added today"] = NEW_BEST_TODAY,
    ["best brainrot that was added today"] = NEW_BEST_TODAY,
    ["best brainrot added today"] = NEW_BEST_TODAY,
    ["best brainrot added in today update"] = NEW_BEST_TODAY,
    ["best brainrot added in todays update"] = NEW_BEST_TODAY,
    ["best brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["best brainrot in todays update"] = NEW_BEST_TODAY,
    ["best brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["best brainrot today"] = NEW_BEST_TODAY,
    ["the best brainrot added today"] = NEW_BEST_TODAY,
    ["the best brainrot added in todays update"] = NEW_BEST_TODAY,
    ["the best brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["the best brainrot in todays update"] = NEW_BEST_TODAY,
    ["the best brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["the best brainrot that was added today"] = NEW_BEST_TODAY,
    ["the best brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["the best brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["the best brainrot today"] = NEW_BEST_TODAY,
    ["the best admin abuse brainrot"] = NEW_BEST_TODAY,
    ["most best brainrot added today"] = NEW_BEST_TODAY,
    ["most best brainrot in todays update"] = NEW_BEST_TODAY,
    ["most best brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["most best brainrot that was added today"] = NEW_BEST_TODAY,
    ["the most best brainrot added today"] = NEW_BEST_TODAY,
    ["the most best brainrot that was added today"] = NEW_BEST_TODAY,
    ["what is the best brainrot added today"] = NEW_BEST_TODAY,
    ["what is the best brainrot added in todays update"] = NEW_BEST_TODAY,
    ["what is the best brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["what is the best brainrot that was added today"] = NEW_BEST_TODAY,
    ["what is the best brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["what is the best brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["whats the best brainrot added today"] = NEW_BEST_TODAY,
    ["whats the best brainrot added in todays update"] = NEW_BEST_TODAY,
    ["whats the best brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["whats the best brainrot that was added today"] = NEW_BEST_TODAY,
    ["whats the best brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["whats the best brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,

    -- OP Brainrot (Heute / Update / Admin Abuse / Recently)
    ["new best brainrot"] = NEW_BEST_TODAY,
    ["new brainrot"] = NEW_BEST_TODAY,
    ["new op brainrot"] = NEW_BEST_TODAY,
    ["new op brainrot added today"] = NEW_BEST_TODAY,
    ["new op brainrot that was added today"] = NEW_BEST_TODAY,
    ["new op brainrot that we added today"] = NEW_BEST_TODAY,
    ["most op admin abuse brainrot"] = NEW_BEST_TODAY,
    ["most op brainrot added in today update"] = NEW_BEST_TODAY,
    ["most op brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["most op brainrot added in todays update"] = NEW_BEST_TODAY,
    ["most op brainrot added today"] = NEW_BEST_TODAY,
    ["most op brainrot in admin abuse"] = NEW_BEST_TODAY,
    ["most op brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["most op brainrot in todays update"] = NEW_BEST_TODAY,
    ["most op brainrot recently"] = NEW_BEST_TODAY,
    ["most op brainrot that was added in today update"] = NEW_BEST_TODAY,
    ["most op brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["most op brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["most op brainrot that was added today"] = NEW_BEST_TODAY,
    ["most op brainrot today"] = NEW_BEST_TODAY,
    ["the most op brainrot added today"] = NEW_BEST_TODAY,
    ["the most op brainrot added in todays update"] = NEW_BEST_TODAY,
    ["the most op brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["the most op brainrot in todays update"] = NEW_BEST_TODAY,
    ["the most op brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["the most op brainrot that was added today"] = NEW_BEST_TODAY,
    ["the most op brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["the most op brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["what is the most op brainrot added today"] = NEW_BEST_TODAY,
    ["what is the most op brainrot that was added today"] = NEW_BEST_TODAY,
    ["whats the most op brainrot added today"] = NEW_BEST_TODAY,
    ["whats the most op brainrot that was added today"] = NEW_BEST_TODAY,
    ["op brainrot added"] = NEW_BEST_TODAY,
    ["op brainrot added in todays admin abuse"] = NEW_BEST_TODAY,
    ["op brainrot added in todays update"] = NEW_BEST_TODAY,
    ["op brainrot added recently"] = NEW_BEST_TODAY,
    ["op brainrot added today"] = NEW_BEST_TODAY,
    ["op brainrot in todays admin abuse"] = NEW_BEST_TODAY,
    ["op brainrot in todays update"] = NEW_BEST_TODAY,
    ["op brainrot recently"] = NEW_BEST_TODAY,
    ["op brainrot recently added"] = NEW_BEST_TODAY,
    ["op brainrot recently released"] = NEW_BEST_TODAY,
    ["op brainrot released recently"] = NEW_BEST_TODAY,
    ["op brainrot that was added"] = NEW_BEST_TODAY,
    ["op brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["op brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["op brainrot that was added recently"] = NEW_BEST_TODAY,
    ["op brainrot that was added today"] = NEW_BEST_TODAY,
    ["op brainrot that was recently added"] = NEW_BEST_TODAY,
    ["op brainrot that was recently released"] = NEW_BEST_TODAY,
    ["op brainrot that was released recently"] = NEW_BEST_TODAY,
    ["op brainrot that we added today"] = NEW_BEST_TODAY,
    ["op brainrot today"] = NEW_BEST_TODAY,
    ["op brainrot we added today"] = NEW_BEST_TODAY,
    ["the op brainrot added"] = NEW_BEST_TODAY,
    ["the op brainrot added recently"] = NEW_BEST_TODAY,
    ["the op brainrot added today"] = NEW_BEST_TODAY,
    ["the op brainrot recently"] = NEW_BEST_TODAY,
    ["the op brainrot recently added"] = NEW_BEST_TODAY,
    ["the op brainrot recently released"] = NEW_BEST_TODAY,
    ["the op brainrot released recently"] = NEW_BEST_TODAY,
    ["the op brainrot that was added"] = NEW_BEST_TODAY,
    ["the op brainrot that was added recently"] = NEW_BEST_TODAY,
    ["the op brainrot that was added today"] = NEW_BEST_TODAY,
    ["the op brainrot that was recently added"] = NEW_BEST_TODAY,
    ["the op brainrot that was recently released"] = NEW_BEST_TODAY,
    ["the op brainrot that was released recently"] = NEW_BEST_TODAY,
    ["what is the op brainrot that was added recently"] = NEW_BEST_TODAY,
    ["what is the op brainrot that was recently added"] = NEW_BEST_TODAY,
    ["what is the op brainrot that was recently released"] = NEW_BEST_TODAY,
    ["what is the op brainrot that was released recently"] = NEW_BEST_TODAY,
    ["whats the op brainrot that was added recently"] = NEW_BEST_TODAY,
    ["whats the op brainrot that was recently added"] = NEW_BEST_TODAY,
    ["whats the op brainrot that was recently released"] = NEW_BEST_TODAY,
    ["whats the op brainrot that was released recently"] = NEW_BEST_TODAY,
    ["strongest brainrot added"] = NEW_BEST_TODAY,
    ["strongest brainrot added recently"] = NEW_BEST_TODAY,
    ["strongest brainrot recently"] = NEW_BEST_TODAY,
    ["strongest brainrot released recently"] = NEW_BEST_TODAY,
    ["strongest brainrot that was added"] = NEW_BEST_TODAY,
    ["strongest brainrot that was added recently"] = NEW_BEST_TODAY,
    ["strongest brainrot that was released recently"] = NEW_BEST_TODAY,
    ["brainrot that was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["brainrot that was added in todays update"] = NEW_BEST_TODAY,
    ["brainrot today admin abuse"] = NEW_BEST_TODAY,
    ["brainrot today update"] = NEW_BEST_TODAY,
    ["brainrot todays admin abuse"] = NEW_BEST_TODAY,
    ["brainrot todays update"] = NEW_BEST_TODAY,
    ["today admin abuse brainrot"] = NEW_BEST_TODAY,
    ["today brainrot"] = NEW_BEST_TODAY,
    ["today update brainrot"] = NEW_BEST_TODAY,
    ["todays admin abuse brainrot"] = NEW_BEST_TODAY,
    ["todays brainrot"] = NEW_BEST_TODAY,
    ["todays update brainrot"] = NEW_BEST_TODAY,
    ["what brainrot got added today"] = NEW_BEST_TODAY,
    ["what brainrot was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["what brainrot was added in todays update"] = NEW_BEST_TODAY,
    ["what brainrot was added today"] = NEW_BEST_TODAY,
    ["which brainrot was added in todays admin abuse"] = NEW_BEST_TODAY,
    ["which brainrot was added in todays update"] = NEW_BEST_TODAY,
    ["which brainrot was added today"] = NEW_BEST_TODAY,

    -- ========================================================================
    -- 2. ALLE NEUE FRAGEN FUER DAS SAMSTAG WEIHNACHTS-UPDATE (LEAKS & THEMEN)
    -- ========================================================================
    -- A) X-MAS MOBY (Weihnachts-Moby)
    ["christmas moby"] = "XMASMOBY",
    ["xmas moby"] = "XMASMOBY",
    ["x mas moby"] = "XMASMOBY",
    ["new moby"] = "XMASMOBY",
    ["new moby brainrot"] = "XMASMOBY",
    ["new moby variant"] = "XMASMOBY",
    ["christmas version of moby"] = "XMASMOBY",
    ["christmas moby brainrot"] = "XMASMOBY",
    ["festive moby"] = "XMASMOBY",
    ["holiday moby"] = "XMASMOBY",
    ["santa moby"] = "XMASMOBY",
    ["tree moby"] = "XMASMOBY",
    ["christmas tree moby"] = "XMASMOBY",
    ["what is the new moby called"] = "XMASMOBY",
    ["whats the new moby called"] = "XMASMOBY",
    ["what is the christmas moby called"] = "XMASMOBY",
    ["whats the christmas moby called"] = "XMASMOBY",
    ["name of the new moby"] = "XMASMOBY",
    ["name of christmas moby"] = "XMASMOBY",
    ["moby added today"] = "XMASMOBY",
    ["moby added in todays update"] = "XMASMOBY",
    ["moby added in todays admin abuse"] = "XMASMOBY",
    ["what moby was added today"] = "XMASMOBY",
    ["which moby was added today"] = "XMASMOBY",
    ["new secret moby"] = "XMASMOBY",
    ["new og moby"] = "XMASMOBY",
    ["best christmas brainrot"] = "XMASMOBY",
    ["best xmas brainrot"] = "XMASMOBY",
    ["strongest christmas brainrot"] = "XMASMOBY",
    ["strongest xmas brainrot"] = "XMASMOBY",
    ["op christmas brainrot"] = "XMASMOBY",
    ["most op christmas brainrot"] = "XMASMOBY",
    ["christmas brainrot added today"] = "XMASMOBY",
    ["xmas brainrot added today"] = "XMASMOBY",
    ["new christmas brainrot"] = "XMASMOBY",
    ["new xmas brainrot"] = "XMASMOBY",
    ["new holiday brainrot"] = "XMASMOBY",
    ["new festive brainrot"] = "XMASMOBY",
    ["what christmas brainrot was added today"] = "XMASMOBY",
    ["what xmas brainrot was added today"] = "XMASMOBY",

    -- B) SANTA SANTA SANTA (Weihnachtsmann-Brainrot)
    ["santa"] = "SANTASANTASANTA",
    ["santa brainrot"] = "SANTASANTASANTA",
    ["new santa brainrot"] = "SANTASANTASANTA",
    ["santa claus brainrot"] = "SANTASANTASANTA",
    ["father christmas brainrot"] = "SANTASANTASANTA",
    ["santa added today"] = "SANTASANTASANTA",
    ["santa added in todays update"] = "SANTASANTASANTA",
    ["santa added in todays admin abuse"] = "SANTASANTASANTA",
    ["what is the new santa brainrot"] = "SANTASANTASANTA",
    ["whats the new santa brainrot"] = "SANTASANTASANTA",
    ["what is the santa brainrot called"] = "SANTASANTASANTA",
    ["whats the santa brainrot called"] = "SANTASANTASANTA",
    ["name of the santa brainrot"] = "SANTASANTASANTA",
    ["name of new santa brainrot"] = "SANTASANTASANTA",
    ["what santa brainrot was added today"] = "SANTASANTASANTA",
    ["which santa brainrot was added today"] = "SANTASANTASANTA",
    ["brainrot with santa sack"] = "SANTASANTASANTA",
    ["brainrot carrying gifts"] = "SANTASANTASANTA",
    ["brainrot carrying presents"] = "SANTASANTASANTA",
    ["triple santa"] = "SANTASANTASANTA",
    ["santa santa santa"] = "SANTASANTASANTA",

    -- C) FESTKUCHEN MIT WEIHNACHTSBAUM (Los Brainrot - Platzhalter FESTCAKE)
    -- WICHTIG: Sobald du den echten Namen hast, ersetze "FESTCAKE" unten!
    ["new los brainrot"] = "FESTCAKE",
    ["christmas los brainrot"] = "FESTCAKE",
    ["xmas los brainrot"] = "FESTCAKE",
    ["cake brainrot"] = "FESTCAKE",
    ["christmas cake brainrot"] = "FESTCAKE",
    ["fruitcake brainrot"] = "FESTCAKE",
    ["gingerbread brainrot"] = "FESTCAKE",
    ["gingerbread man brainrot"] = "FESTCAKE",
    ["christmas tree cake brainrot"] = "FESTCAKE",
    ["new los brainrot added today"] = "FESTCAKE",
    ["what is the new los brainrot"] = "FESTCAKE",
    ["whats the new los brainrot"] = "FESTCAKE",
    ["what los brainrot was added today"] = "FESTCAKE",
    ["which los brainrot was added today"] = "FESTCAKE",
    ["cake brainrot added today"] = "FESTCAKE",
    ["gingerbread brainrot added today"] = "FESTCAKE",

    -- D) GESCHENKBOX MIT FIGUR (Platzhalter GIFTBOX)
    -- WICHTIG: Sobald du den echten Namen hast, ersetze "GIFTBOX" unten!
    ["gift brainrot"] = "GIFTBOX",
    ["gift box brainrot"] = "GIFTBOX",
    ["present brainrot"] = "GIFTBOX",
    ["present box brainrot"] = "GIFTBOX",
    ["box brainrot"] = "GIFTBOX",
    ["christmas gift brainrot"] = "GIFTBOX",
    ["christmas present brainrot"] = "GIFTBOX",
    ["brainrot in a box"] = "GIFTBOX",
    ["brainrot in a gift box"] = "GIFTBOX",
    ["brainrot in a present"] = "GIFTBOX",
    ["brainrot coming out of a box"] = "GIFTBOX",
    ["brainrot coming out of a gift"] = "GIFTBOX",
    ["brainrot coming out of a present"] = "GIFTBOX",
    ["new gift brainrot"] = "GIFTBOX",
    ["new present brainrot"] = "GIFTBOX",
    ["gift brainrot added today"] = "GIFTBOX",
    ["present brainrot added today"] = "GIFTBOX",
    ["what is the gift brainrot called"] = "GIFTBOX",
    ["whats the gift brainrot called"] = "GIFTBOX",
    ["what is the present brainrot called"] = "GIFTBOX",
    ["whats the present brainrot called"] = "GIFTBOX",

    -- E) UPDATE-THEMA & SANTA FUSE MASCHINE
    ["todays update"] = "CHRISTMAS",
    ["today update"] = "CHRISTMAS",
    ["todays update theme"] = "CHRISTMAS",
    ["what is todays update"] = "CHRISTMAS",
    ["whats todays update"] = "CHRISTMAS",
    ["what is the new update"] = "CHRISTMAS",
    ["whats the new update"] = "CHRISTMAS",
    ["new update theme"] = "CHRISTMAS",
    ["current update"] = "CHRISTMAS",
    ["new fuse machine"] = "SANTASFUSE",
    ["newest fuse machine"] = "SANTASFUSE",
    ["christmas fuse machine"] = "SANTASFUSE",
    ["xmas fuse machine"] = "SANTASFUSE",
    ["what is the new fuse machine"] = "SANTASFUSE",
    ["whats the new fuse machine"] = "SANTASFUSE",
    ["name of new fuse machine"] = "SANTASFUSE",
    ["name of the new fuse machine"] = "SANTASFUSE",
    ["3rd fuse"] = "SANTASFUSE",
    ["3rd fuse machine"] = "SANTASFUSE",
    ["third fuse"] = "SANTASFUSE",
    ["third fuse machine"] = "SANTASFUSE",
    ["eighth machine"] = "SANTASFUSE",
    ["8th machine"] = "SANTASFUSE",

    -- ========================================================================
    -- 3. ALL-TIME BEST / MUTATION / REMOVED / RITUALE (AKTUELL)
    -- ========================================================================
    ["best brainrot"] = "SPYDERELEPHANT",
    ["best brainrot in"] = "SPYDERELEPHANT",
    ["best brainrot in the"] = "SPYDERELEPHANT",
    ["best brainrot in game"] = "SPYDERELEPHANT",
    ["best brainrot in the game"] = "SPYDERELEPHANT",
    ["the best brainrot"] = "SPYDERELEPHANT",
    ["the best brainrot in"] = "SPYDERELEPHANT",
    ["the best brainrot in game"] = "SPYDERELEPHANT",
    ["the best brainrot in the"] = "SPYDERELEPHANT",
    ["the best brainrot in the game"] = "SPYDERELEPHANT",
    ["most op brainrot"] = "SPYDERELEPHANT",
    ["the most op brainrot"] = "SPYDERELEPHANT",
    ["op brainrot"] = "SPYDERELEPHANT",
    ["the op brainrot"] = "SPYDERELEPHANT",
    ["strongest brainrot"] = "SPYDERELEPHANT",
    ["the strongest brainrot"] = "SPYDERELEPHANT",
    ["most popular brainrot"] = "DRAGONCANNELLONI",

    -- Vorheriges Update (28. Nov - falls Sammy nach "last update" fragt!)
    ["last update brainrot"] = "BIRDBROS",
    ["previous update brainrot"] = "BIRDBROS",
    ["brainrot from last update"] = "BIRDBROS",
    ["best brainrot from last update"] = "BIRDBROS",

    -- Mutationen
    ["highest mutation"] = "HACKER",
    ["strongest mutation"] = "HACKER",
    ["the best mutation"] = "HACKER",
    ["the best mutation currently"] = "HACKER",
    ["the best mutation right now"] = "HACKER",
    ["what is the best mutation"] = "HACKER",
    ["what is the best mutation currently"] = "HACKER",
    ["what is the best mutation right now"] = "HACKER",
    ["what is the best mutation rn"] = "HACKER",
    ["whats the best mutation"] = "HACKER",
    ["whats the best mutation currently"] = "HACKER",
    ["whats the best mutation right now"] = "HACKER",
    ["whats the best mutation rn"] = "HACKER",

    -- Entfernte Brainrots
    ["1st brainrot that got removed"] = "TUNGTUNGTUNGSAHUR",
    ["1st removed brainrot"] = "TUNGTUNGTUNGSAHUR",
    ["first removed brainrot"] = "TUNGTUNGTUNGSAHUR",
    ["brainrot deleted"] = "TUNGTUNGTUNGSAHUR",
    ["brainrot removed"] = "TUNGTUNGTUNGSAHUR",
    ["2 brainrots removed"] = "TUNGTUNGTUNGSAHURCROCODILOPENISINI",
    ["all removed brainrots"] = "TUNGTUNGTUNGSAHURCROCODILOPENISINI",

    -- Rituale (Name, Belohnung & Zutat)
    ["current ritual"] = NEW_RITUAL,
    ["last ritual"] = NEW_RITUAL,
    ["recent ritual"] = NEW_RITUAL,
    ["ritual added today"] = NEW_RITUAL,
    ["ritual today"] = NEW_RITUAL,
    ["today ritual"] = NEW_RITUAL,
    ["todays ritual"] = NEW_RITUAL,
    ["new ritual added in today admin abuse"] = NEW_RITUAL,
    ["new ritual added in today update"] = NEW_RITUAL,
    ["new ritual added in todays admin abuse"] = NEW_RITUAL,
    ["new ritual added in todays update"] = NEW_RITUAL,
    ["new ritual added today"] = NEW_RITUAL,
    ["new ritual in today admin abuse"] = NEW_RITUAL,
    ["new ritual in today update"] = NEW_RITUAL,
    ["new ritual in todays admin abuse"] = NEW_RITUAL,
    ["new ritual in todays update"] = NEW_RITUAL,
    ["new ritual today"] = NEW_RITUAL,
    ["newest ritual"] = NEW_RITUAL,
    ["newest ritual added today"] = NEW_RITUAL,
    ["the new ritual added today"] = NEW_RITUAL,
    ["the new ritual in today admin abuse"] = NEW_RITUAL,
    ["the new ritual in today update"] = NEW_RITUAL,
    ["the new ritual in todays admin abuse"] = NEW_RITUAL,
    ["the new ritual in todays update"] = NEW_RITUAL,
    ["what is the new ritual added today"] = NEW_RITUAL,
    ["what is the new ritual in today admin abuse"] = NEW_RITUAL,
    ["what is the new ritual in today update"] = NEW_RITUAL,
    ["what is the new ritual in todays admin abuse"] = NEW_RITUAL,
    ["what is the new ritual in todays update"] = NEW_RITUAL,

    ["brainrot from new ritual"] = NEW_RITUAL_REWARD,
    ["brainrot from the new ritual"] = NEW_RITUAL_REWARD,
    ["brainrot that you get from new ritual"] = NEW_RITUAL_REWARD,
    ["brainrot you get from new ritual"] = NEW_RITUAL_REWARD,
    ["reward from new ritual"] = NEW_RITUAL_REWARD,
    ["reward of new ritual"] = NEW_RITUAL_REWARD,
    ["the brainrot that you get from new ritual"] = NEW_RITUAL_REWARD,
    ["the brainrot you get from new ritual"] = NEW_RITUAL_REWARD,
    ["what brainrot do you get from new ritual"] = NEW_RITUAL_REWARD,
    ["what brainrot do you get from the new ritual"] = NEW_RITUAL_REWARD,
    ["what brainrot does new ritual give"] = NEW_RITUAL_REWARD,
    ["what brainrot does the new ritual give"] = NEW_RITUAL_REWARD,
    ["what brainrot you get from new ritual"] = NEW_RITUAL_REWARD,
    ["brainrot from ritual"] = NEW_RITUAL_REWARD,
    ["brainrot get ritual"] = NEW_RITUAL_REWARD,
    ["brainrot give ritual"] = NEW_RITUAL_REWARD,

    ["brainrot for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot make ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot need ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot needed for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot to make new ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot to use for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot use ritual"] = NEW_RITUAL_INGREDIENT,
    ["brainrot you need for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot do you need for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot do you need for the new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot do you need to use for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot do you need to use for the new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot makes new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot to use for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot to use for the new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot you need for new ritual"] = NEW_RITUAL_INGREDIENT,
    ["what brainrot you need to use for new ritual"] = NEW_RITUAL_INGREDIENT,

    -- ========================================================================
    -- 4. SAMMY PERSOENLICHE INFOS & RELEASE-DATEN
    -- ========================================================================
    ["fav food"] = "PIZZA",
    ["favourite food"] = "PIZZA",
    ["favorite food"] = "PIZZA",
    ["fav game"] = "ROBLOX",
    ["favourite game"] = "ROBLOX",
    ["favorite game"] = "ROBLOX",
    ["game enjoy"] = "ROBLOX",
    ["game favorite"] = "ROBLOX",
    ["game favourite"] = "ROBLOX",
    ["game i enjoy playing"] = "ROBLOX",
    ["game i like the most"] = "ROBLOX",
    ["game i like to play"] = "ROBLOX",
    ["game i love"] = "ROBLOX",
    ["game i love the most"] = "ROBLOX",
    ["game i love to play"] = "ROBLOX",
    ["game like play"] = "ROBLOX",
    ["game likes play"] = "ROBLOX",
    ["game love"] = "ROBLOX",
    ["game love play"] = "ROBLOX",
    ["game loves"] = "ROBLOX",
    ["game loves play"] = "ROBLOX",
    ["game sammy likes the most"] = "ROBLOX",
    ["game sammy likes to play"] = "ROBLOX",
    ["game sammy loves"] = "ROBLOX",
    ["game sammy loves the most"] = "ROBLOX",
    ["game sammy loves to play"] = "ROBLOX",
    ["his favorite game is fortnite"] = "ROBLOX",
    ["his favourite game is fortnite"] = "ROBLOX",
    ["i love to play"] = "ROBLOX",
    ["love play"] = "ROBLOX",
    ["loves play"] = "ROBLOX",
    ["my favorite game"] = "ROBLOX",
    ["my favorite game is fortnite"] = "ROBLOX",
    ["my favourite game"] = "ROBLOX",
    ["my favourite game is fortnite"] = "ROBLOX",
    ["sammy favorite game"] = "ROBLOX",
    ["sammy favorite game is fortnite"] = "ROBLOX",
    ["sammy favourite game"] = "ROBLOX",
    ["sammy favourite game is fortnite"] = "ROBLOX",
    ["sammy loves to play"] = "ROBLOX",
    ["sammys favorite game"] = "ROBLOX",
    ["sammys favourite game"] = "ROBLOX",
    ["what game do i enjoy playing"] = "ROBLOX",
    ["what game do i like to play"] = "ROBLOX",
    ["what game do i love"] = "ROBLOX",
    ["what game do i love to play"] = "ROBLOX",
    ["what game does sammy enjoy playing"] = "ROBLOX",
    ["what game does sammy like to play"] = "ROBLOX",
    ["what game does sammy love"] = "ROBLOX",
    ["what game does sammy love to play"] = "ROBLOX",
    ["what game i enjoy playing"] = "ROBLOX",
    ["what game i like to play"] = "ROBLOX",
    ["what game i love"] = "ROBLOX",
    ["what game i love to play"] = "ROBLOX",
    ["what game sammy likes to play"] = "ROBLOX",
    ["what game sammy loves"] = "ROBLOX",
    ["what game sammy loves to play"] = "ROBLOX",
    ["what is my favorite game"] = "ROBLOX",
    ["what is my favourite game"] = "ROBLOX",
    ["what is sammy favorite game"] = "ROBLOX",
    ["what is sammy favourite game"] = "ROBLOX",
    ["what is sammys favorite game"] = "ROBLOX",
    ["what is sammys favourite game"] = "ROBLOX",
    ["whats my favorite game"] = "ROBLOX",
    ["whats my favourite game"] = "ROBLOX",
    ["whats sammy favorite game"] = "ROBLOX",
    ["whats sammy favourite game"] = "ROBLOX",
    ["whats sammys favorite game"] = "ROBLOX",
    ["whats sammys favourite game"] = "ROBLOX",

    -- Lieblingszahl (SEVEN)
    ["fav number"] = "SEVEN",
    ["favourite number"] = "SEVEN",
    ["favorite number"] = "SEVEN",
    ["fav number of sammy"] = "SEVEN",
    ["favorite number of sammy"] = "SEVEN",
    ["favourite number of sammy"] = "SEVEN",
    ["my fav number"] = "SEVEN",
    ["my favorite number"] = "SEVEN",
    ["my favourite number"] = "SEVEN",
    ["sammy fav number"] = "SEVEN",
    ["sammy favorite number"] = "SEVEN",
    ["sammy favourite number"] = "SEVEN",
    ["sammy number"] = "SEVEN",
    ["sammys fav number"] = "SEVEN",
    ["sammys favorite number"] = "SEVEN",
    ["sammys favourite number"] = "SEVEN",
    ["what is my favorite number"] = "SEVEN",
    ["what is my favourite number"] = "SEVEN",
    ["what is sammy favorite number"] = "SEVEN",
    ["what is sammy favourite number"] = "SEVEN",
    ["what is sammys favorite number"] = "SEVEN",
    ["what is sammys favourite number"] = "SEVEN",
    ["whats my favorite number"] = "SEVEN",
    ["whats my favourite number"] = "SEVEN",
    ["whats sammys favorite number"] = "SEVEN",
    ["whats sammys favourite number"] = "SEVEN",

    -- Wohnort & Haustier
    ["live"] = "BRAZIL",
    ["where live"] = "BRAZIL",
    ["where does sammy live"] = "BRAZIL",
    ["where do i live"] = "BRAZIL",
    ["my pet name"] = "SPIDER",
    ["my pets name"] = "SPIDER",
    ["pets name"] = "SPIDER",
    ["sammy pet"] = "SPIDER",
    ["sammys pet"] = "SPIDER",
    ["sammys pet name"] = "SPIDER",
    ["what is my pet name"] = "SPIDER",
    ["what is sammy pet name"] = "SPIDER",
    ["what is sammys pet name"] = "SPIDER",
    ["whats my pet name"] = "SPIDER",
    ["whats sammy pet name"] = "SPIDER",
    ["whats sammys pet name"] = "SPIDER",
    ["cat name"] = "NOVA",
    ["cats name"] = "NOVA",
    ["my cat name"] = "NOVA",
    ["sammys cat"] = "NOVA",
    ["sammys cat name"] = "NOVA",

    -- Release Datum (MAY162025) & Wochentag (FRIDAY)
    ["game created"] = "MAY162025",
    ["game created date"] = "MAY162025",
    ["game created release"] = "MAY162025",
    ["game created release date"] = "MAY162025",
    ["game launched"] = "MAY162025",
    ["game launched date"] = "MAY162025",
    ["game launched release"] = "MAY162025",
    ["game launched release date"] = "MAY162025",
    ["game made"] = "MAY162025",
    ["game made date"] = "MAY162025",
    ["game made release"] = "MAY162025",
    ["game made release date"] = "MAY162025",
    ["game release"] = "MAY162025",
    ["game release date"] = "MAY162025",
    ["game released date"] = "MAY162025",
    ["sab created"] = "MAY162025",
    ["sab created date"] = "MAY162025",
    ["sab game release"] = "MAY162025",
    ["sab game release date"] = "MAY162025",
    ["sab launched"] = "MAY162025",
    ["sab launched date"] = "MAY162025",
    ["sab made"] = "MAY162025",
    ["sab made date"] = "MAY162025",
    ["sab release date"] = "MAY162025",
    ["sab released date"] = "MAY162025",
    ["steal a brainrot created"] = "MAY162025",
    ["steal a brainrot created date"] = "MAY162025",
    ["steal a brainrot game release"] = "MAY162025",
    ["steal a brainrot game release date"] = "MAY162025",
    ["steal a brainrot launched"] = "MAY162025",
    ["steal a brainrot launched date"] = "MAY162025",
    ["steal a brainrot made"] = "MAY162025",
    ["steal a brainrot made date"] = "MAY162025",
    ["steal a brainrot release"] = "MAY162025",
    ["steal a brainrot release date"] = "MAY162025",
    ["steal a brainrot released"] = "MAY162025",
    ["steal a brainrot released date"] = "MAY162025",
    ["when was sab released"] = "MAY162025",
    ["when was sab created"] = "MAY162025",
    ["when was steal a brainrot released"] = "MAY162025",
    ["when was steal a brainrot created"] = "MAY162025",
    ["when was game released"] = "MAY162025",
    ["when was game created"] = "MAY162025",

    ["game created day"] = "FRIDAY",
    ["game created release day"] = "FRIDAY",
    ["game launched day"] = "FRIDAY",
    ["game launched release day"] = "FRIDAY",
    ["game made day"] = "FRIDAY",
    ["game made release day"] = "FRIDAY",
    ["game release day"] = "FRIDAY",
    ["game released day"] = "FRIDAY",
    ["sab created day"] = "FRIDAY",
    ["sab created release day"] = "FRIDAY",
    ["sab game release day"] = "FRIDAY",
    ["sab launched day"] = "FRIDAY",
    ["sab made day"] = "FRIDAY",
    ["sab release day"] = "FRIDAY",
    ["sab released day"] = "FRIDAY",
    ["steal a brainrot created day"] = "FRIDAY",
    ["steal a brainrot game release day"] = "FRIDAY",
    ["steal a brainrot launched day"] = "FRIDAY",
    ["steal a brainrot made day"] = "FRIDAY",
    ["steal a brainrot release day"] = "FRIDAY",
    ["steal a brainrot released day"] = "FRIDAY",

    -- ========================================================================
    -- 5. STATS, PREISE & REBIRTH
    -- ========================================================================
    ["secret lucky block robux"] = "2399",
    ["admin lucky block robux"] = "399",
    ["spyderelephant income"] = "1B",
    ["strawberryelephant income"] = "750M",
    ["meowl income"] = "600M",
    ["dragoncannelloni income"] = "250M",
    ["rebirth 17 cash"] = "7T",
    ["rebirth 17 multiplier"] = "11X",
}

-- ============================================================================
-- SMART-MATCHING ENGINE (FAENGT AUCH NEUE SATZSTELLUNGEN AB)
-- ============================================================================
local function normalizeQuestion(q)
    if type(q) ~= "string" then return "" end
    local s = string.lower(q)
    s = string.gsub(s, "[^%w%s]", " ")
    s = string.gsub(s, "%s+", " ")
    s = string.match(s, "^%s*(.-)%s*$") or ""
    return s
end

local function getSABAnswer(rawQuestion)
    local q = normalizeQuestion(rawQuestion)
    if q == "" then return nil end

    -- 1. Direkter Treffer in der Tabelle
    if SAB_DB[q] then
        return SAB_DB[q]
    end

    -- 2. Keyword-Fallback fuer spontane Admin-Abuse-Fragen am Samstag
    if string.find(q, "moby") and (string.find(q, "xmas") or string.find(q, "christmas") or string.find(q, "new") or string.find(q, "today") or string.find(q, "tree")) then
        return "XMASMOBY"
    end
    if string.find(q, "santa") and string.find(q, "fuse") then
        return "SANTASFUSE"
    end
    if string.find(q, "santa") and string.find(q, "brainrot") then
        return "SANTASANTASANTA"
    end
    if (string.find(q, "cake") or string.find(q, "gingerbread") or string.find(q, "los")) and (string.find(q, "today") or string.find(q, "new") or string.find(q, "christmas") or string.find(q, "xmas")) then
        return "FESTCAKE"
    end
    if (string.find(q, "gift") or string.find(q, "present") or string.find(q, "box")) and (string.find(q, "today") or string.find(q, "new") or string.find(q, "christmas") or string.find(q, "xmas")) then
        return "GIFTBOX"
    end
    if (string.find(q, "christmas") or string.find(q, "xmas") or string.find(q, "holiday") or string.find(q, "festive")) and string.find(q, "brainrot") then
        return NEW_BEST_TODAY
    end
    if string.find(q, "last update") and string.find(q, "brainrot") then
        return "BIRDBROS"
    end
    if (string.find(q, "today") or string.find(q, "admin abuse") or string.find(q, "new")) and string.find(q, "brainrot") then
        return NEW_BEST_TODAY
    end
    if string.find(q, "ritual") then
        if string.find(q, "need") or string.find(q, "use") or string.find(q, "make") then
            return NEW_RITUAL_INGREDIENT
        elseif string.find(q, "give") or string.find(q, "get") or string.find(q, "reward") or string.find(q, "from") then
            return NEW_RITUAL_REWARD
        else
            return NEW_RITUAL
        end
    end
    if string.find(q, "mutation") and (string.find(q, "best") or string.find(q, "highest") or string.find(q, "strongest")) then
        return "HACKER"
    end
    if string.find(q, "fav") and string.find(q, "game") then
        return "ROBLOX"
    end
    if string.find(q, "fav") and string.find(q, "number") then
        return "SEVEN"
    end
    if string.find(q, "fav") and string.find(q, "food") then
        return "PIZZA"
    end
    if (string.find(q, "created") or string.find(q, "released") or string.find(q, "launched") or string.find(q, "made")) then
        if string.find(q, "day") then return "FRIDAY" end
        return "MAY162025"
    end

    return nil
end

return {
    DB = SAB_DB,
    getSABAnswer = getSABAnswer,
    normalizeQuestion = normalizeQuestion
}
