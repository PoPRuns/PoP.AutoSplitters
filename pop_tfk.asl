state("DeSmuME_0.9.9_x64") { }

startup
{
#region GAME MEMORY

    // =================================================================================================================
    // ================================================== GAME MEMORY ==================================================
    // =================================================================================================================

    uint FrameCount = 0,   PrevFrameCount = 0;   bool FrameCountExists = false,   PrevFrameCountExists = false;   // Emulator frame counter
    byte RenderActive = 0, PrevRenderActive = 0; bool RenderActiveExists = false, PrevRenderActiveExists = false; // Master render active flag (NDS 0x02128984): 1 in gameplay, 0 during loading/blackout
    byte SceneState = 0,   PrevSceneState = 0;   bool SceneStateExists = false,   PrevSceneStateExists = false;   // SceneManager.SceneState (NDS 0x023DEFB4): 255 at ubi, 24 at profile, 0 at loads, 1 at gameplay
    ushort LoaderBusy = 0, PrevLoaderBusy = 0;   bool LoaderBusyExists = false,   PrevLoaderBusyExists = false;   // ResourceLoaderTask Streaming Busy Flag (NDS 0x023DEB90): 1 at loads, 0 when idle
    ushort BossHp = 0,     PrevBossHp = 0;       bool BossHpExists = false,       PrevBossHpExists = false;       // Boss health gauge (NDS 0x023CECC4): valid in Level 6-3

    DeepPointer FrameCountPtr = null;
    DeepPointer RenderActivePtr = null;
    DeepPointer SceneStatePtr = null;
    DeepPointer LoaderBusyPtr = null;
    DeepPointer BossHpPtr = null;

    Action CreatePointers = () =>
    {
        IntPtr moduleBase = game.MainModule.BaseAddress;
        DeepPointer.DerefType derefType = game.Is64Bit() ? DeepPointer.DerefType.Bit64 : DeepPointer.DerefType.Bit32;

        FrameCountPtr   = new DeepPointer(moduleBase + 0x51D04A8, derefType);
        RenderActivePtr = new DeepPointer(moduleBase + 0x5304E34, derefType);
        SceneStatePtr   = new DeepPointer(moduleBase + 0x55BB464, derefType);
        LoaderBusyPtr   = new DeepPointer(moduleBase + 0x55BB040, derefType);
        BossHpPtr       = new DeepPointer(moduleBase + 0x55AB0D4, derefType);
    };

    Action UpdateMemory = () =>
    {
        PrevFrameCount   = FrameCount;   PrevFrameCountExists   = FrameCountExists;
        PrevRenderActive = RenderActive; PrevRenderActiveExists = RenderActiveExists;
        PrevSceneState   = SceneState;   PrevSceneStateExists   = SceneStateExists;
        PrevLoaderBusy   = LoaderBusy;   PrevLoaderBusyExists   = LoaderBusyExists;
        PrevBossHp       = BossHp;       PrevBossHpExists       = BossHpExists;

        FrameCountExists   = FrameCountPtr  .Deref(game, out FrameCount);
        RenderActiveExists = RenderActivePtr.Deref(game, out RenderActive);
        SceneStateExists   = SceneStatePtr  .Deref(game, out SceneState);
        LoaderBusyExists   = LoaderBusyPtr  .Deref(game, out LoaderBusy);
        BossHpExists       = BossHpPtr      .Deref(game, out BossHp);
    };
#endregion

#region TIMING METHOD

    // ===================================================================================================================
    // ================================================== TIMING METHOD ==================================================
    // ===================================================================================================================

    if (timer.CurrentTimingMethod != TimingMethod.GameTime) {
        DialogResult mbox = MessageBox.Show(timer.Form,
            "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
            "LiveSplit | Prince of Persia: The Fallen King",
            MessageBoxButtons.YesNo);

        if (mbox == DialogResult.Yes) {
            timer.CurrentTimingMethod = TimingMethod.GameTime;
        }
    }
#endregion

#region CONSTANTS

    // ===============================================================================================================
    // ================================================== CONSTANTS ==================================================
    // ===============================================================================================================

    // Setting refresh rate of the memory check cycle
    refreshRate = 120;

    const double PlatformFrameRate = 59.82609828808082;
    const int LastSplitIndex = 53;

    // The kinds of run, which decide the splitting logic
    const int FullGame = 0;
    const int StandardIL = 1;
    const int KidnapIL = 2;
    const int WorldEndIL = 3;
    const int LastLevel = 4;

    // Last level in the game
    const string LastLevelIL = "6-3";

    // Mapping the number of levels in each world
    Dictionary<int, int> numberOfLevels = new Dictionary<int, int> {
        {1, 6},
        {2, 10},
        {3, 10},
        {4, 9},
        {5, 8},
        {6, 3},
    };

    // Levels where Zal gets kidnapped
    List<string> kidnapILs = new List<string> { "2-5", "3-5", "4-5" };

    List<string> standardILs = new List<string>();
    List<string> worldEndILs = new List<string>();
    foreach (KeyValuePair<int, int> mapping in numberOfLevels) {
        // All levels except last level in each world and kidnap levels
        for (int i = 1; i < mapping.Value; i++) {
            string levelName = mapping.Key.ToString() + "-" + i.ToString();
            if (!kidnapILs.Contains(levelName)) {
                standardILs.Add(levelName);
            }
        }
        // Last level in each world except the last world
        if (mapping.Key != 6) {
            worldEndILs.Add(mapping.Key.ToString() + "-" + mapping.Value.ToString());
        }
    }

    // de-reference unneeded objects to allow for garbage collection
    numberOfLevels = null;
#endregion

#region STATE

    // ===========================================================================================================
    // ================================================== STATE ==================================================
    // ===========================================================================================================

    long framesPassed = 0;
    int levelType = FullGame;
    bool finalBoss = false;
    bool loadType = false; // alternates every time a loading screen starts, so that the two loads around a level can be told apart
#endregion

#region RUNTIME ACTIONS

    // =====================================================================================================================
    // ================================================== RUNTIME ACTIONS ==================================================
    // =====================================================================================================================

#region init

    // ================================================== init ==================================================

    Action<Process> Init = newGame =>
    {
        game = newGame;
        CreatePointers();
    };
    vars.Init = Init;
#endregion

#region update

    // ================================================== update ==================================================

    Func<bool> Update = () =>
    {
        UpdateMemory();
        return true;
    };
    vars.Update = Update;
#endregion

#region onStart

    // ================================================== onStart ==================================================

    // Works out the kind of run from the category name: an IL has the level before the colon, e.g. "5-1: ...".
    // It can't change during a run, so this is done once at the start instead of on every cycle.
    Action UpdateLevelType = () =>
    {
        string[] categoryParts = timer.Run.GetExtendedCategoryName().Split(':');

        if (categoryParts.Length > 1) {
            // Get the relevant part of the string and remove "I" to handle 5-1 and 5-2
            string ilName = categoryParts[0].Replace("I", "").Trim();

            if (standardILs.Contains(ilName)) {
                levelType = StandardIL;
            }
            else if (kidnapILs.Contains(ilName)) {
                levelType = KidnapIL;
            }
            else if (worldEndILs.Contains(ilName)) {
                levelType = WorldEndIL;
            }
            else if (ilName == LastLevelIL) {
                levelType = LastLevel;
            }
        }
    };

    Action OnStart = () =>
    {
        // Repeating startup to reset the run
        framesPassed = 0;
        finalBoss = false;
        loadType = false;

        UpdateLevelType();
    };
    vars.OnStart = OnStart;
#endregion

#region start

    // ================================================== start ==================================================

    // Detecting first load screen over: SceneManager transitions from 0 (loading) to 1 (gameplay)
    Func<bool> Start = () => PrevSceneState == 0 && SceneState == 1;
    vars.Start = Start;
#endregion

#region gameTime

    // ================================================== gameTime ==================================================

    Func<TimeSpan> GameTime = () =>
    {
        if (FrameCount > PrevFrameCount) {
            framesPassed += FrameCount - PrevFrameCount;
        }
        return TimeSpan.FromMilliseconds((1000 * framesPassed) / PlatformFrameRate);
    };
    vars.GameTime = GameTime;
#endregion

#region split

    // ================================================== split ==================================================

    Func<bool> Split = () =>
    {
        bool oldCycleLoad = (PrevRenderActive == 0 && PrevSceneState == 0 && PrevLoaderBusy == 1 && PrevFrameCount > 0);
        bool currentCycleLoad = (RenderActive == 0 && SceneState == 0 && LoaderBusy == 1 && FrameCount > 0);

        // Setting up loadType to be alternate between true and false every time there's a loading screen
        if (!oldCycleLoad && currentCycleLoad) {
            loadType = !loadType;
        }

        // If the load game screen is entered, loadType is reset (to prevent the alternation from being shifted)
        if (PrevSceneState == 24 && SceneState != 24) {
            loadType = false;
        }


        // Split when exiting a level:

        // End of a standard or kidnap IL
        if (levelType == StandardIL || (levelType == KidnapIL && timer.CurrentSplitIndex == 2)) {
            if (!oldCycleLoad && currentCycleLoad) {
                if (levelType == StandardIL) {
                    return true;
                }
                else {
                    if (loadType == true) {
                        return true;
                    }
                }
            }
        }

        // Full game or middle of kidnap IL
        if (levelType == FullGame && timer.CurrentSplitIndex < LastSplitIndex || (levelType == KidnapIL && timer.CurrentSplitIndex < 2)) {
            if (oldCycleLoad && !currentCycleLoad && loadType == true) {
                return true;
            }
        }

        // World end IL
        if (levelType == WorldEndIL) {
            if (!(PrevRenderActive == 1 && PrevSceneState == 0) &&
                (RenderActive == 1 && SceneState == 0)) {
                return true;
            }
        }

        // Split when final boss dies in full game or IL (Level 6-3)
        if (levelType == FullGame && timer.CurrentSplitIndex == LastSplitIndex || levelType == LastLevel) {
            // Guard against heap buffer recycling outside the boss arena:
            // Boss gauge starts at 24 and decrements during active gameplay (SceneState == 1, RenderActive == 1)
            if (SceneState == 1 && RenderActive == 1 && BossHp == 24) {
                finalBoss = true;
            }
            if (finalBoss == true && BossHp == 0) {
                return true;
            }
        }

        return false;
    };
    vars.Split = Split;
#endregion
#endregion

    // Force garbage collection now so that it doesn't cause a lag spike after the run starts
    GC.Collect();

    print("pop_tfk.asl " + DateTime.Now.ToString());
}

init
{
    vars.Init(game);
}

update
{
    return vars.Update();
}

start
{
    return vars.Start();
}

onStart
{
    vars.OnStart();
}

isLoading
{
    return true;
}

gameTime
{
    return vars.GameTime();
}

split
{
    return vars.Split();
}
