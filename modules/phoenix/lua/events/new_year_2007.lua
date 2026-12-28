-----------------------------------
-- 2007 New Year Event
-- Set NEW_YEAR_YEAR to 2007 to run it from January 1 00:00 JST through January 15 17:00 JST.
-- NEW_YEAR_YEAR_ROUND runs it outside those dates.
-- Five sheep walk 25 field zones, and the Mirthful Ovis at the front reads the fortune of anyone who trades it an item.
-- The herd is the client's 2027 sheep in place of the 2007 Bugards, on the 2007 rules.
-- Jeanparmand, Bunta and Pyru-Copyru take a New Year's Gift for a reading, a Battledore or fireworks, or a hint.
-- Dilauriome on the Windurst-Jeuno airship paints a Hoary Spire from 2 Black Ink and a Bast Parchment for anyone wearing a Battledore.
-- Source: https://www.playonline.com/pcd/topics/ff11/detail/1205/detail.html
-- Source: https://www.playonline.com/pcd/topics/ff11us/detail/1206/detail.html
-- Source: https://wikiwiki.jp/ffxi/%E3%82%A4%E3%83%99%E3%83%B3%E3%83%88/%E8%AC%B9%E8%B3%80%E6%96%B0%E5%B9%B42007
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('new_year_2007')

-- Set every time server tick. The kids and Dilauriome answer only while it is true.
local isActive = false

local varNames =
{
    ACTIVE  = '[NewYear2007]Active',
    FORTUNE = '[NewYear2007]Fortune',
    PAUSED  = '[NewYear2007]Paused',
    POINT   = '[NewYear2007]Point',
    READY   = '[NewYear2007]Ready',
}

-- New Year's Gift has no xi.item entry.
-- The Wood Ovis gives the five 2007 versions, and the kids take every version.
local gifts2007 = { 4176, 4177, 4178, 4179, 4180 }
local allGifts  = { 4176, 4177, 4178, 4179, 4180, 4230, 4231, 4232, 4233 }

local fireworks = { xi.item.MUTEPPO, xi.item.PAPILLION, xi.item.LITTLE_COMET }

local cityNpcs =
{
    [xi.zone.NORTHERN_SAN_DORIA    ] = 'Jeanparmand',
    [xi.zone.BASTOK_MARKETS        ] = 'Bunta',
    [xi.zone.PORT_WINDURST         ] = 'Pyru-Copyru',
    [xi.zone.WINDURST_JEUNO_AIRSHIP] = 'Dilauriome',
}

-- The herd in walking order. The zones' npcs.yaml files place them.
local herd = { 'Mirthful_Ovis', 'Elated_Ovis', 'Smiling_Ovis', 'Estatic_Ovis', 'Playful_Ovis' }

-- The sheep's nine lines in each zone's text start here: the greeting, the greeting with a gift, the greeting with an event item,
-- then the six fortunes. The three greetings read the same in English but not in Japanese.
local herdText =
{
    [xi.zone.BATALLIA_DOWNS        ] = 7494,
    [xi.zone.BEAUCEDINE_GLACIER    ] = 7841,
    [xi.zone.BUBURIMU_PENINSULA    ] = 7779,
    [xi.zone.EASTERN_ALTEPA_DESERT ] = 7702,
    [xi.zone.EAST_RONFAURE         ] = 7654,
    [xi.zone.EAST_SARUTABARUTA     ] = 7484,
    [xi.zone.JUGNER_FOREST         ] = 8406,
    [xi.zone.KONSCHTAT_HIGHLANDS   ] = 7443,
    [xi.zone.LA_THEINE_PLATEAU     ] = 7572,
    [xi.zone.MERIPHATAUD_MOUNTAINS ] = 8258,
    [xi.zone.NORTH_GUSTABERG       ] = 7839,
    [xi.zone.PASHHOW_MARSHLANDS    ] = 8277,
    [xi.zone.QUFIM_ISLAND          ] = 7735,
    [xi.zone.ROLANBERRY_FIELDS     ] = 7453,
    [xi.zone.SAUROMUGUE_CHAMPAIGN  ] = 7492,
    [xi.zone.SOUTH_GUSTABERG       ] = 7451,
    [xi.zone.TAHRONGI_CANYON       ] = 7487,
    [xi.zone.THE_SANCTUARY_OF_ZITAH] = 7859,
    [xi.zone.VALKURM_DUNES         ] = 7747,
    [xi.zone.WESTERN_ALTEPA_DESERT ] = 7406,
    [xi.zone.WEST_RONFAURE         ] = 7888,
    [xi.zone.WEST_SARUTABARUTA     ] = 7812,
    [xi.zone.XARCABARD             ] = 7803,
    [xi.zone.YHOATOR_JUNGLE        ] = 7722,
    [xi.zone.YUHTUNGA_JUNGLE       ] = 7747,
}

-- Capture needed. Items that sell for more win a New Year's Gift more often, and a sheep's favorite food wins most of the time.
-- Source: https://wiki.ffo.jp/html/32580.html
local giftChances =
{
    { item = xi.item.LA_THEINE_CABBAGE, chance = 75 },
    { price = 10000, chance = 20 },
    { price =  2000, chance = 15 },
    { price =   500, chance = 10 },
    { price =     0, chance =  5 },
}

-- Capture needed. A blessing lasts 30 to 60 seconds and never replaces a buff listed in keeps.
local blessings =
{
    {
        effect = xi.effect.PROTECT,
        power  = 20,
        keeps  = { xi.effect.PROTECT },
    },
    {
        effect = xi.effect.SHELL,
        power  = 1055,
        keeps  = { xi.effect.SHELL },
    },
    {
        effect = xi.effect.SHOCK_SPIKES,
        power  = 5,
        keeps  =
        {
            xi.effect.BLAZE_SPIKES,
            xi.effect.CLOD_SPIKES,
            xi.effect.DAMAGE_SPIKES,
            xi.effect.DELUGE_SPIKES,
            xi.effect.DREAD_SPIKES,
            xi.effect.GALE_SPIKES,
            xi.effect.GLINT_SPIKES,
            xi.effect.ICE_SPIKES,
            xi.effect.REPRISAL,
            xi.effect.SHOCK_SPIKES,
        },
    },
    {
        effect = xi.effect.ENTHUNDER,
        power  = 5,
        keeps  =
        {
            xi.effect.AUSPICE,
            xi.effect.BLOOD_WEAPON,
            xi.effect.ENAERO,
            xi.effect.ENAERO_II,
            xi.effect.ENASPIR,
            xi.effect.ENBLIZZARD,
            xi.effect.ENBLIZZARD_II,
            xi.effect.ENDARK,
            xi.effect.ENDRAIN,
            xi.effect.ENFIRE,
            xi.effect.ENFIRE_II,
            xi.effect.ENLIGHT,
            xi.effect.ENSTONE,
            xi.effect.ENSTONE_II,
            xi.effect.ENTHUNDER,
            xi.effect.ENTHUNDER_II,
            xi.effect.ENWATER,
            xi.effect.ENWATER_II,
        },
    },
}

-- Capture needed. Each herd walks a loop past the signposts, outposts and zone entrances of its zone.
local routes =
{
    [xi.zone.BATALLIA_DOWNS] =
    {
        { x = -439.393, y = -11.765, z = -239.958 },
        { x = -320.000, y = -16.000, z =  -42.000 },
        { x =  -67.000, y =  -2.000, z =  449.000 },
        { x =  438.355, y =   8.932, z = -141.327 },
        { x =  486.298, y =   4.169, z = -159.953 },
        { x =  479.744, y =   3.338, z = -359.840 },
        { x =  276.000, y =   8.300, z = -390.000 },
        { x =   80.000, y =   8.000, z = -280.000 },
        { x = -413.391, y =  -9.197, z = -227.871 },
    },

    [xi.zone.BEAUCEDINE_GLACIER] =
    {
        { x =  115.000, y =  -60.500, z =  -25.000 },
        { x =  360.000, y =    0.000, z = -280.000 },
        { x =   17.331, y =   -2.813, z = -654.230 },
        { x = -335.000, y = -100.250, z =  146.000 },
        { x = -247.911, y =  -82.165, z =  260.207 },
        { x = -227.956, y =  -80.475, z =  260.442 },
        { x =  -25.207, y =  -59.324, z = -123.423 },
    },

    [xi.zone.BUBURIMU_PENINSULA] =
    {
        { x = -360.000, y =  -8.000, z = -200.000 },
        { x =   80.000, y =   0.049, z = -195.000 },
        { x =  147.125, y =  -1.017, z = -185.507 },
        { x =  186.723, y =  -3.483, z = -223.510 },
        { x =  360.000, y =   0.000, z = -240.000 },
        { x =  438.036, y =  -0.331, z = -224.026 },
        { x =  375.193, y =  -1.185, z = -109.214 },
        { x =  257.954, y =  -4.526, z =   18.903 },
        { x =   80.421, y =  -8.494, z =   55.476 },
        { x =  -66.369, y = -17.082, z =   50.994 },
        { x = -222.154, y = -24.058, z =   92.885 },
        { x = -343.308, y = -24.596, z =   11.032 },
        { x = -599.903, y = -40.441, z =  165.776 },
        { x = -620.614, y = -46.470, z =  159.343 },
        { x = -474.500, y = -32.206, z =   47.284 },
    },

    [xi.zone.EASTERN_ALTEPA_DESERT] =
    {
        { x =  260.090, y =   6.013, z =  320.454 },
        { x =  226.493, y = -11.231, z =  260.194 },
        { x = -320.016, y =  25.995, z = -100.021 },
        { x = -259.317, y =   8.527, z = -260.421 },
        { x =  472.690, y =  -1.165, z =  -63.307 },
    },

    [xi.zone.EAST_RONFAURE] =
    {
        { x =   86.131, y = -65.817, z =  273.861 },
        { x =  288.000, y = -61.000, z =  368.000 },
        { x =  434.000, y = -51.000, z =  315.000 },
        { x =  658.200, y = -45.813, z =  305.612 },
        { x =  440.895, y = -46.317, z =  142.489 },
        { x =  465.228, y = -17.010, z = -173.377 },
        { x =  538.042, y =  -6.007, z = -384.272 },
        { x =  296.458, y =   4.016, z = -457.124 },
        { x =  283.348, y = -16.548, z = -255.910 },
        { x =  183.000, y = -20.000, z = -315.000 },
        { x =   81.582, y = -29.242, z = -199.921 },
        { x =  231.059, y = -35.735, z =   62.684 },
        { x =  257.640, y = -45.518, z =  213.706 },
        { x =  -16.472, y = -54.180, z =  140.003 },
        { x =   84.802, y = -59.906, z =  240.052 },
    },

    [xi.zone.EAST_SARUTABARUTA] =
    {
        { x = -125.638, y =  -6.602, z = -520.000 },
        { x = -120.000, y =  -4.879, z = -415.000 },
        { x =  -89.011, y =  -2.000, z = -286.440 },
        { x =  -49.871, y =  -2.000, z = -127.630 },
        { x =    6.500, y =  -1.800, z =  -48.875 },
        { x = -128.278, y =  -6.000, z =  -61.078 },
        { x = -341.494, y = -12.089, z =  106.469 },
        { x = -422.940, y = -28.935, z =  601.463 },
        { x = -400.403, y = -25.063, z =  608.558 },
        { x =  -74.500, y = -21.800, z =  448.875 },
        { x =   40.000, y = -12.000, z =  280.000 },
        { x =  218.972, y =  -6.500, z =  -31.774 },
        { x =  198.500, y =  -6.000, z = -271.000 },
        { x =   89.900, y =  -6.000, z = -346.500 },
        { x = -108.115, y =  -4.649, z = -526.442 },
    },

    [xi.zone.JUGNER_FOREST] =
    {
        { x =   78.000, y =   0.000, z =  118.000 },
        { x =  -73.420, y =   2.196, z =  100.557 },
        { x = -260.203, y =   0.022, z =  -23.192 },
        { x = -325.000, y =   0.000, z = -124.000 },
        { x = -457.750, y =   2.425, z = -416.052 },
        { x = -560.862, y =  -0.444, z = -445.029 },
        { x = -583.857, y =  -9.344, z = -441.110 },
        { x =  263.000, y =   0.000, z =  543.000 },
        { x =  301.398, y =   0.197, z =  418.863 },
        { x =  584.034, y =  -8.476, z =  558.296 },
        { x =   65.273, y =   0.398, z =  -14.112 },
    },

    [xi.zone.KONSCHTAT_HIGHLANDS] =
    {
        { x =  101.543, y = -75.453, z = -607.531 },
        { x =  200.000, y = -24.038, z = -400.000 },
        { x =  395.000, y =   0.007, z =    0.000 },
        { x =  203.023, y =  23.999, z =  283.554 },
        { x =  387.860, y =  32.328, z =  387.072 },
        { x =  521.922, y =  28.361, z =  747.850 },
        { x = -160.124, y =  68.250, z =  883.812 },
        { x = -222.000, y =  71.200, z =  827.000 },
        { x = -125.000, y =  72.046, z =  720.000 },
        { x = -183.607, y =  64.734, z =  599.174 },
        { x = -223.500, y =  16.835, z =  139.406 },
        { x = -285.839, y = -48.539, z = -421.089 },
    },

    [xi.zone.LA_THEINE_PLATEAU] =
    {
        { x = -559.978, y =  -3.098, z =  680.592 },
        { x =  437.557, y =  23.999, z =    3.054 },
        { x =  640.000, y =  32.000, z =    1.000 },
        { x =  775.000, y =  28.500, z =  -18.000 },
        { x =  795.118, y =  28.221, z =  -39.978 },
        { x =  200.000, y =  32.000, z = -600.000 },
        { x =  159.989, y =  28.406, z = -760.190 },
        { x = -440.000, y =  -8.000, z =  440.000 },
        { x = -576.994, y =  -4.033, z =  661.371 },
    },

    [xi.zone.MERIPHATAUD_MOUNTAINS] =
    {
        { x = -520.000, y =  16.000, z =  520.000 },
        { x = -454.135, y =  28.409, z =  657.790 },
        { x = -282.000, y =  16.000, z =  602.000 },
        { x =  772.487, y = -19.504, z =  612.472 },
        { x =  609.155, y = -33.182, z =  256.742 },
        { x =  200.000, y =   0.000, z = -520.000 },
        { x = -121.850, y = -30.722, z = -616.268 },
        { x = -124.532, y = -25.108, z = -590.308 },
        { x = -298.685, y =  17.047, z =  425.156 },
    },

    [xi.zone.NORTH_GUSTABERG] =
    {
        { x =  660.004, y =  -2.478, z =  306.236 },
        { x =  798.000, y =   0.000, z =  440.000 },
        { x =    0.020, y =  -4.409, z =  -75.405 },
        { x =  625.019, y =  -1.045, z =  316.154 },
    },

    [xi.zone.PASHHOW_MARSHLANDS] =
    {
        { x =  552.000, y =  24.500, z =  492.000 },
        { x =  547.841, y =  23.192, z =  696.323 },
        { x = -420.000, y =  24.150, z = -230.000 },
        { x = -536.418, y =  24.999, z = -632.179 },
        { x = -543.423, y =  22.197, z = -647.550 },
        { x =  250.000, y =  24.200, z =   92.000 },
        { x =  477.439, y =  24.648, z =  419.927 },
    },

    [xi.zone.QUFIM_ISLAND] =
    {
        { x = -120.000, y = -19.304, z =  375.000 },
        { x =   73.000, y = -20.000, z =  244.000 },
        { x =  150.000, y = -20.000, z =  150.000 },
        { x =  179.180, y = -20.791, z =  -25.059 },
        { x = -257.517, y = -20.000, z =  299.657 },
    },

    [xi.zone.ROLANBERRY_FIELDS] =
    {
        { x = -117.506, y =  -3.282, z = -920.604 },
        { x = -630.000, y = -23.770, z = -270.000 },
        { x = -435.000, y =  -7.910, z =   15.000 },
        { x = -261.791, y =  10.000, z =  186.604 },
        { x = -360.000, y =   8.000, z =  279.000 },
        { x = -228.000, y =   4.120, z =  386.000 },
        { x =  -39.230, y =  21.178, z =  635.328 },
        { x =  339.741, y =  21.798, z =  608.166 },
        { x =  372.582, y =  19.363, z =  475.631 },
        { x =  200.404, y =  24.256, z =  489.175 },
        { x =  -93.268, y =  -1.614, z = -903.464 },
    },

    [xi.zone.SAUROMUGUE_CHAMPAIGN] =
    {
        { x =  520.391, y = -15.885, z = -502.917 },
        { x =  500.000, y =   8.200, z = -290.000 },
        { x =   80.000, y =  32.000, z =  323.000 },
        { x = -245.000, y =   7.750, z =  245.000 },
        { x = -458.391, y =   0.918, z =  359.792 },
        { x = -574.647, y =  -0.680, z =  399.974 },
        { x = -475.679, y =  -3.228, z =  201.675 },
        { x =  472.422, y =  -8.864, z = -440.169 },
    },

    [xi.zone.SOUTH_GUSTABERG] =
    {
        { x =  579.993, y =  -1.928, z = -305.077 },
        { x =  605.000, y =  -0.471, z = -520.000 },
        { x =  250.000, y =  -0.018, z = -640.000 },
        { x =   49.825, y =  -0.411, z = -457.071 },
        { x =    0.840, y =  -5.027, z =   76.838 },
        { x =  259.963, y =  -1.928, z = -183.317 },
        { x =  400.000, y =  -0.042, z = -240.000 },
        { x =  550.415, y =  -0.933, z = -315.455 },
    },

    [xi.zone.TAHRONGI_CANYON] =
    {
        { x =  -65.655, y =  44.371, z = -737.096 },
        { x =  205.000, y =  15.746, z = -680.000 },
        { x =  200.000, y = -24.000, z = -160.000 },
        { x =  319.094, y = -16.983, z =  -88.081 },
        { x =  442.781, y =  -1.641, z =  -40.144 },
        { x =  360.000, y =  24.000, z =  280.000 },
        { x =  117.676, y =  39.999, z =  358.262 },
        { x = -160.000, y =  47.000, z =  648.000 },
        { x = -239.016, y =  49.663, z =  699.986 },
        { x =  -53.205, y =  33.090, z =  279.338 },
        { x = -173.257, y =  16.604, z =   74.571 },
        { x =   89.718, y =   0.200, z = -106.187 },
        { x =  -14.016, y = -14.352, z = -165.192 },
        { x =  -88.305, y =  46.963, z = -720.889 },
    },

    [xi.zone.THE_SANCTUARY_OF_ZITAH] =
    {
        { x =  -90.000, y =   0.600, z = -312.000 },
        { x =  -34.000, y =   0.057, z = -150.177 },
        { x = -238.888, y =  -2.225, z =  642.089 },
        { x = -252.454, y =  -0.958, z =  624.366 },
        { x = -275.000, y =   0.200, z =   46.000 },
        { x = -400.000, y =   0.300, z = -130.000 },
    },

    [xi.zone.VALKURM_DUNES] =
    {
        { x =  350.637, y =  -9.071, z =   96.798 },
        { x =  490.476, y = -15.726, z =  146.868 },
        { x =  760.069, y =  -9.949, z =  409.269 },
        { x =  754.167, y =  -8.858, z =  388.238 },
        { x =  720.000, y =  -8.078, z =  195.000 },
        { x =  650.000, y =   0.293, z =    0.000 },
        { x =  905.900, y =  -0.638, z = -410.649 },
        { x =  919.989, y =  -2.101, z = -436.816 },
        { x =   60.989, y =  -4.898, z = -151.001 },
        { x =  -75.000, y =  -0.312, z =  -45.000 },
        { x =  133.164, y =  -7.463, z =   96.594 },
    },

    [xi.zone.WESTERN_ALTEPA_DESERT] =
    {
        { x = -170.000, y =   0.000, z =  327.000 },
        { x = -216.138, y = -11.805, z =  102.130 },
        { x = -228.000, y =  -1.000, z = -498.000 },
        { x = -113.032, y =  -2.101, z = -474.046 },
        { x =  420.000, y =  -3.290, z =   11.000 },
        { x =  554.000, y =   0.700, z =  260.000 },
        { x =  446.106, y =  -1.824, z =  353.842 },
    },

    [xi.zone.WEST_RONFAURE] =
    {
        { x = -125.880, y = -64.637, z =  274.100 },
        { x =  -24.427, y = -53.107, z =  140.000 },
        { x = -261.853, y = -15.841, z = -300.572 },
        { x = -320.000, y = -10.000, z = -360.000 },
        { x = -559.963, y =  -7.062, z = -602.479 },
        { x = -560.292, y =   0.039, z = -576.655 },
        { x = -463.937, y =  -5.608, z = -375.940 },
        { x = -450.649, y = -19.800, z = -223.387 },
        { x = -340.000, y = -29.751, z =  -40.000 },
        { x = -382.047, y = -35.841, z =  139.333 },
        { x = -360.000, y = -50.500, z =  270.000 },
        { x = -433.969, y = -46.630, z =  337.566 },
        { x = -501.233, y = -46.139, z =  378.439 },
        { x = -172.186, y = -64.596, z =  379.998 },
        { x = -163.752, y = -60.000, z =  295.530 },
    },

    [xi.zone.WEST_SARUTABARUTA] =
    {
        { x =  141.500, y =  -3.500, z =   19.125 },
        { x =   58.931, y =  -4.000, z =   62.453 },
        { x =   99.833, y =  -2.000, z =  -29.733 },
        { x =   71.000, y =  -2.000, z = -198.400 },
        { x =  147.968, y =  -0.647, z = -313.836 },
        { x =  166.612, y =  -2.610, z = -319.972 },
        { x =  120.000, y =   4.000, z = -440.000 },
        { x = -166.266, y =  -2.000, z = -379.900 },
        { x = -441.000, y =   4.000, z = -357.000 },
        { x =  -20.333, y = -14.133, z =  292.950 },
        { x =   -9.975, y = -12.375, z =  322.987 },
        { x =  -56.056, y = -14.354, z =  349.539 },
        { x = -170.266, y = -17.966, z =  379.833 },
        { x =    0.000, y = -28.000, z =  560.000 },
        { x =  152.800, y = -22.000, z =  500.333 },
        { x =  399.450, y = -24.858, z =  727.545 },
        { x =  421.970, y = -28.059, z =  694.068 },
        { x =  501.209, y = -12.111, z =  134.432 },
        { x =  320.018, y =  -6.684, z =  -45.166 },
        { x =  289.632, y =  -4.864, z =   -5.926 },
    },

    [xi.zone.XARCABARD] =
    {
        { x =  571.209, y =  -1.108, z = -262.822 },
        { x =  596.626, y =  -2.495, z = -259.979 },
        { x = -136.287, y = -23.268, z =  137.302 },
        { x = -133.678, y = -21.517, z =  112.224 },
        { x =  200.884, y = -23.895, z = -205.316 },
    },

    [xi.zone.YHOATOR_JUNGLE] =
    {
        { x = -586.840, y =   6.758, z = -263.946 },
        { x = -476.878, y =   6.665, z = -500.774 },
        { x = -280.777, y =   0.267, z = -152.416 },
        { x =  194.933, y =   0.000, z =  -83.997 },
    },

    [xi.zone.YUHTUNGA_JUNGLE] =
    {
        { x = -239.661, y =  -1.575, z =  528.069 },
        { x =  116.813, y =   6.428, z = -299.969 },
        { x = -236.903, y =   0.000, z = -403.785 },
        { x = -457.094, y =   8.102, z =  -38.796 },
        { x = -242.000, y =   0.550, z =  405.000 },
        { x = -241.334, y =   0.000, z =  478.602 },
        { x = -224.526, y =  -0.298, z =  497.211 },
    },
}

-- Capture needed. The herd runs, and skips any point the navmesh can't reach.
local function walkOn(npc)
    local route = routes[npc:getZoneID()]
    for _ = 1, #route do
        local point       = npc:getLocalVar(varNames.POINT) % #route + 1
        local destination = route[point]
        npc:setLocalVar(varNames.POINT, point)
        npc:pathTo(destination.x, destination.y, destination.z, xi.path.flag.RUN)

        if npc:isFollowingPath() then
            return
        end
    end
end

-- Capture needed. The whole herd stands still for 10 seconds when the Mirthful Ovis is talked to or traded.
local function pauseHerd(lead)
    -- A herd that is already standing still isn't paused again.
    if lead:getLocalVar(varNames.PAUSED) == 1 then
        return
    end

    lead:setLocalVar(varNames.PAUSED, 1)
    lead:timer(10000, function(npc)
        npc:setLocalVar(varNames.PAUSED, 0)
    end)

    local zone = lead:getZone()
    for _, name in ipairs(herd) do
        local sheep = zone:queryEntitiesByName(name)[1]
        if sheep then
            sheep:wait(10000)
        end
    end
end

-- The engine clears the path right after onPathComplete, so the next walk starts a tick later.
local function onPathComplete(npc)
    npc:timer(100, walkOn)
end

local follower = { onPathComplete = onPathComplete }

local mirthfulOvis =
{
    onPathComplete = onPathComplete,

    onTrade = function(player, npc, trade)
        local item = trade:getItem(0)
        if
            trade:getSlotCount() ~= 1 or
            not item
        then
            return
        end

        -- Gil, stacks and items that can't be sold come back and never win a gift.
        local price     = item:getBasePrice()
        local sellable  = price > 0 and trade:getSlotQty(0) == 1 and bit.band(item:getFlag(), xi.itemFlag.NO_SALE) == 0
        local holdsGift = false
        for _, giftId in ipairs(allGifts) do
            if player:hasItem(giftId) then
                holdsGift = true
                break
            end
        end

        local zoneId = player:getZoneID()
        local ID     = zones[zoneId]
        if
            sellable and
            not holdsGift and
            player:getFreeSlotsCount() == 0
        then
            player:messageSpecial(ID.text.ITEM_CANNOT_BE_OBTAINED, gifts2007[1])
            return
        end

        local winsGift = false
        if
            sellable and
            player:tradeComplete()
        then
            for _, row in ipairs(giftChances) do
                if
                    item:getID() == row.item or
                    (row.price and price >= row.price)
                then
                    winsGift = math.randomInt(1, 100) <= row.chance
                    break
                end
            end
        end

        pauseHerd(npc)
        player:messageText(npc, herdText[zoneId] + (winsGift and 1 or 0), 2)

        if winsGift then
            if holdsGift then
                player:messageSpecial(ID.text.ITEM_CANNOT_BE_OBTAINED, gifts2007[1])
            else
                local giftId = gifts2007[math.randomInt(1, #gifts2007)]
                ---@cast giftId xi.item
                npcUtil.giveItem(player, giftId)
            end
        end

        -- Capture needed. A player keeps one fortune until JST midnight, whatever they trade.
        local fortune = player:getCharVar(varNames.FORTUNE)
        if fortune == 0 then
            fortune = math.randomInt(1, 6)
            player:setCharVar(varNames.FORTUNE, fortune, JstMidnight())
        end

        player:messageText(npc, herdText[zoneId] + 2 + fortune, 2)

        if
            winsGift and
            not holdsGift
        then
            return
        end

        -- Four in five trades without a gift come with a blessing.
        if math.randomInt(1, 100) > 80 then
            return
        end

        local blessing = blessings[math.randomInt(1, #blessings)]
        for _, effectId in ipairs(blessing.keeps) do
            if player:hasStatusEffect(effectId) then
                return
            end
        end

        player:addStatusEffect(blessing.effect, { power = blessing.power, duration = math.randomInt(30, 60), origin = player })
    end,

    onTrigger = function(player, npc)
        pauseHerd(npc)
        player:messageText(npc, herdText[player:getZoneID()], 2)
    end,
}

-- Runs every time server tick. Each zone keeps its own state, so a zone that loads later catches up.
local function update()
    local day     = JstDayOfTheMonth()
    local inDates = JstMonth() == 1 and (day < 15 or (day == 15 and JstHour() < 17))

    isActive = xi.settings.main.NEW_YEAR_YEAR == 2007 and (xi.settings.main.NEW_YEAR_YEAR_ROUND == 1 or inDates)

    local wanted = isActive and 1 or 0
    local status = isActive and xi.status.NORMAL or xi.status.DISAPPEAR

    for zoneId, name in pairs(cityNpcs) do
        local zone = GetZone(zoneId)
        if zone and zone:getLocalVar(varNames.ACTIVE) ~= wanted then
            local npc = zone:queryEntitiesByName(name)[1]
            if npc then
                npc:setStatus(status)
                zone:setLocalVar(varNames.ACTIVE, wanted)
            end
        end
    end

    for zoneId, route in pairs(routes) do
        local zone = GetZone(zoneId)
        if zone and zone:getLocalVar(varNames.ACTIVE) ~= wanted then
            for i, name in ipairs(herd) do
                local sheep = zone:queryEntitiesByName(name)[1]
                if sheep then
                    -- The first start in a zone gives each sheep its handlers and lets it walk.
                    if sheep:getLocalVar(varNames.READY) == 0 then
                        xi.module.ensureTable(string.format('xi.zones.%s.npcs', zone:getName()))
                        xi.zones[zone:getName()].npcs[name] = i == 1 and mirthfulOvis or follower
                        sheep:initNpcAi()
                        sheep:setLocalVar(varNames.READY, 1)
                    end

                    sheep:setStatus(status)
                    sheep:clearPath()
                    sheep:clearTimerQueue()
                    sheep:setLocalVar(varNames.PAUSED, 0)

                    if isActive then
                        local lastPoint = route[#route]
                        sheep:setPos(lastPoint.x, lastPoint.y, lastPoint.z)
                        sheep:setLocalVar(varNames.POINT, #route)

                        -- Capture needed. The other four follow the Mirthful Ovis 2.5 seconds apart.
                        sheep:timer((i - 1) * 2500, walkOn)
                    end

                    zone:setLocalVar(varNames.ACTIVE, wanted)
                end
            end
        end
    end
end

-- Using a New Year's Gift gives fishing image support.
-- Capture needed. The strength and duration copy the free support from the fishing guild.
-- Source: https://wiki.ffo.jp/html/9147.html
---@type TItem
local newYearsGift =
{
    onItemCheck = function(target, item, caster)
        if target:hasStatusEffect(xi.effect.FISHING_IMAGERY) then
            return xi.msg.basic.ITEM_UNABLE_TO_USE
        end

        return 0
    end,

    onItemUse = function(target, user)
        target:delStatusEffectsByFlag(xi.effectFlag.SYNTH_SUPPORT, true)
        target:addStatusEffect(xi.effect.FISHING_IMAGERY, { power = 1, duration = 3600, origin = user })
    end,
}

-- A kid takes exactly one New Year's Gift of any version.
local function tradesGift(trade)
    for _, giftId in ipairs(allGifts) do
        if npcUtil.tradeMatches(trade, { { giftId, 1 } }) then
            return true
        end
    end

    return false
end

-- Capture needed. The reading is the Pythagorean number of the player's name, ending at 1 to 9, 11 or 22.
local function nameReading(player)
    local number = 0
    for letter in string.gmatch(string.upper(player:getName()), '%a') do
        number = number + (string.byte(letter) - string.byte('A')) % 9 + 1
    end

    while number > 9 and number ~= 11 and number ~= 22 do
        local digits = 0
        for digit in string.gmatch(tostring(number), '%d') do
            digits = digits + tonumber(digit)
        end

        number = digits
    end

    return number
end

-- Options 0 to 2 all use up the gift, and option 2 also gives a Battledore or fireworks.
local function finishKidGift(player, option)
    if option > 2 then
        return
    end

    if option ~= 2 then
        player:tradeComplete()
        return
    end

    local reward = xi.item.BATTLEDORE
    if player:hasItem(xi.item.BATTLEDORE) then
        reward = fireworks[math.randomInt(1, #fireworks)]
    end

    if npcUtil.giveItem(player, reward, { fromTrade = true }) then
        player:tradeComplete()
    end
end

local quest = HiddenQuest:new('newYear2007')

quest.sections =
{
    {
        check = function(player, questVars, vars)
            return isActive
        end,

        [xi.zone.BASTOK_MARKETS] =
        {
            ['Bunta'] =
            {
                onTrade = function(player, npc, trade)
                    if not tradesGift(trade) then
                        return quest:noAction()
                    end

                    return quest:progressEvent(458, xi.item.BATTLEDORE)
                end,

                onTrigger = function(player, npc)
                    return quest:event(457)
                end,
            },

            onEventUpdate =
            {
                [458] = function(player, csid, option, npc)
                    player:updateEvent(nameReading(player))
                end,
            },

            onEventFinish =
            {
                [458] = function(player, csid, option, npc)
                    finishKidGift(player, option)
                end,
            },
        },

        [xi.zone.NORTHERN_SAN_DORIA] =
        {
            ['Jeanparmand'] =
            {
                onTrade = function(player, npc, trade)
                    if not tradesGift(trade) then
                        return quest:noAction()
                    end

                    return quest:progressEvent(824, xi.item.BATTLEDORE)
                end,

                onTrigger = function(player, npc)
                    return quest:event(823)
                end,
            },

            onEventUpdate =
            {
                [824] = function(player, csid, option, npc)
                    player:updateEvent(nameReading(player))
                end,
            },

            onEventFinish =
            {
                [824] = function(player, csid, option, npc)
                    finishKidGift(player, option)
                end,
            },
        },

        [xi.zone.PORT_WINDURST] =
        {
            ['Pyru-Copyru'] =
            {
                onTrade = function(player, npc, trade)
                    if not tradesGift(trade) then
                        return quest:noAction()
                    end

                    return quest:progressEvent(627, xi.item.BATTLEDORE)
                end,

                onTrigger = function(player, npc)
                    return quest:event(626)
                end,
            },

            onEventUpdate =
            {
                [627] = function(player, csid, option, npc)
                    player:updateEvent(nameReading(player))
                end,
            },

            onEventFinish =
            {
                [627] = function(player, csid, option, npc)
                    finishKidGift(player, option)
                end,
            },
        },

        [xi.zone.WINDURST_JEUNO_AIRSHIP] =
        {
            ['Dilauriome'] =
            {
                onTrade = function(player, npc, trade)
                    -- He ignores trades from a player not wearing a Battledore.
                    if
                        player:getEquipID(xi.slot.MAIN) ~= xi.item.BATTLEDORE and
                        player:getEquipID(xi.slot.SUB) ~= xi.item.BATTLEDORE
                    then
                        return quest:noAction()
                    end

                    -- A player who has a Hoary Spire is turned down whatever they trade.
                    if player:hasItem(xi.item.COPY_OF_HOARY_SPIRE) then
                        return quest:progressEvent(120, 6, 442630786, 4194946)
                    end

                    if not npcUtil.tradeMatches(trade, { { xi.item.JAR_OF_BLACK_INK, 2 }, { xi.item.SHEET_OF_BAST_PARCHMENT, 1 } }) then
                        return quest:noAction()
                    end

                    return quest:progressEvent(120, 5, 442630786, 4194946)
                end,

                onTrigger = function(player, npc)
                    -- A player not wearing a Battledore gets the stranger reply.
                    if
                        player:getEquipID(xi.slot.MAIN) ~= xi.item.BATTLEDORE and
                        player:getEquipID(xi.slot.SUB) ~= xi.item.BATTLEDORE
                    then
                        return quest:event(119, 3, 442630786, 4194946)
                    end

                    return quest:event(119, 4, 442630786, 4194946)
                end,
            },

            onEventFinish =
            {
                [120] = function(player, csid, option, npc)
                    if
                        option ~= xi.item.COPY_OF_HOARY_SPIRE or
                        player:hasItem(xi.item.COPY_OF_HOARY_SPIRE)
                    then
                        return
                    end

                    if player:getFreeSlotsCount() == 0 then
                        player:messageSpecial(zones[xi.zone.WINDURST_JEUNO_AIRSHIP].text.ITEM_CANNOT_BE_OBTAINED, xi.item.COPY_OF_HOARY_SPIRE)
                        return
                    end

                    if player:tradeComplete() then
                        npcUtil.giveItem(player, xi.item.COPY_OF_HOARY_SPIRE)
                    end
                end,
            },
        },
    },
}

m:addOverride('xi.server.onServerStart', function()
    super()

    xi.items = xi.items or {}
    xi.items['new_years_gift'] = newYearsGift
    InteractionGlobal.lookup:addContainer(quest)
    update()
end)

-- Starts and ends the event on time.
m:addOverride('xi.server.onTimeServerTick', function()
    super()

    update()
end)
