state("The Rogue Prince of Persia") {}

startup
{
    #region Settings
        // Load Settings from XML
        Action<IEnumerable<System.Xml.Linq.XElement>, string> loadSettingsRecursive = null;
        loadSettingsRecursive = (elements, defaultParent) => {
            foreach (System.Xml.Linq.XElement el in elements) {
                System.Xml.Linq.XAttribute idAttr = el.Attribute("Id");
                System.Xml.Linq.XAttribute labelAttr = el.Attribute("Label");
                System.Xml.Linq.XAttribute stateAttr = el.Attribute("State");
                System.Xml.Linq.XAttribute parentAttr = el.Attribute("Parent");
                System.Xml.Linq.XAttribute tipAttr = el.Attribute("ToolTip");

                string id = idAttr != null ? idAttr.Value : (labelAttr != null ? labelAttr.Value : null);
                if (string.IsNullOrEmpty(id)) continue;

                string label = labelAttr != null ? labelAttr.Value : id;
                bool state = true;
                if (stateAttr != null) {
                    bool parsed;
                    if (bool.TryParse(stateAttr.Value, out parsed)) state = parsed;
                }

                string parent = parentAttr != null ? parentAttr.Value : defaultParent;
                settings.Add(id, state, label, parent);

                if (tipAttr != null && !string.IsNullOrEmpty(tipAttr.Value)) {
                    settings.SetToolTip(id, tipAttr.Value);
                }

                IEnumerable<System.Xml.Linq.XElement> children = el.Elements("Setting");
                if (children != null && children.Any()) {
                    loadSettingsRecursive(children, id);
                }
            }
        };

        string[] searchPaths = new string[] {
            "Components/RoguePoP.Settings.xml",
            "settings/RoguePoP.Settings.xml",
            "RoguePoP.Settings.xml"
        };

        string xmlFile = searchPaths.FirstOrDefault(p => File.Exists(p));
        if (xmlFile != null) {
            System.Xml.Linq.XDocument doc = System.Xml.Linq.XDocument.Load(xmlFile);
            if (doc.Root != null) {
                loadSettingsRecursive(doc.Root.Elements("Setting"), null);
            }
            doc = null;
        } else {
            throw new FileNotFoundException("RoguePoP.Settings.xml not found in Components/, settings/, or current folder.");
        }

        // de-reference unneeded objects to allow for garbage collection
        loadSettingsRecursive = null;
        searchPaths = null;

        if (timer.CurrentTimingMethod != TimingMethod.GameTime) {
            DialogResult mbox = MessageBox.Show(timer.Form,
                "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
                "LiveSplit | The Rogue Prince of Persia",
                MessageBoxButtons.YesNo);

            if (mbox == DialogResult.Yes) {
                timer.CurrentTimingMethod = TimingMethod.GameTime;
            }
        }
    #endregion

    #region Memory layout
        // Game versions are told apart by the MD5 of the executable. The addresses are relative to the module base (GameAssembly.dll or UnityPlayer.dll).
        const string Version110Md5 = "ca60d55448eceb43b01aca825185a619";
        const int Version110SceneManager = 0x1F42158;          // UnityPlayer.dll
        const int Version110RuntimeServiceLocator = 0x6721FC0; // GameAssembly.dll (type info)
        const int Version110VariableListSaver = 0x677A008;     // GameAssembly.dll (type info)
        const int Version110NogaiFlagIndex = 52;
        const int Version110FinalBossFlagIndex = 53;

        // 1.0.4 (MD5 cac15c68fb5a0fd4cbdc08def295afac) is also what any unknown version is treated as
        const int Version104SceneManager = 0x1D1C188;
        const int Version104RuntimeServiceLocator = 0x5669DF0;
        const int Version104VariableListSaver = 0x566DB28;
        const int Version104NogaiFlagIndex = 51;
        const int Version104FinalBossFlagIndex = 52;

        const int StaticsOffset = 0xB8;
        const int ActiveSceneOffset = 0x48;
        const int ScenePathOffset = 0x10;
        const int MaxScenePathLength = 256;

        // IL2CPP string: length, then UTF-16 characters
        const int StringLengthOffset = 0x10;
        const int StringCharsOffset = 0x14;
        const int MaxStringLength = 256;

        // IL2CPP List<T>
        const int ListItemsOffset = 0x10;
        const int ListSizeOffset = 0x18;
        const int ListFirstItemOffset = 0x20;

        // RuntimeServiceLocator: the services are a list, and PlaytimeService is the 23rd one
        const int PlaytimeServiceIndex = 23;
        const int TotalRunsPlaytimeOffset = 0x8; // from runPlaytime

        // VariableListSaver
        const int ListToSaveOffset = 0x20;
        const int VariableNameOffset = 0x18;
        const int VariableValueOffset = 0x20; // the value of a bool variable is stored here, or one byte after it

        const string NogaiFlagName = "Boss_RunDefeated_Nogai";
        const string FinalBossFlagName = "Boss_RunDefeated_CorruptedNogai";

        // Pointer paths, allocated once. Each offset except the last is dereferenced (see Follow).
        int[] PlaytimePath = { 0x18, 0x10, ListFirstItemOffset + PlaytimeServiceIndex * 8, 0x28, 0x28 };  // from RuntimeServiceLocator: variables -> items -> PlaytimeService variable -> instance -> runPlaytime
        int[] AppSeedPath = { 0x20, 0x18, 0x10, ListFirstItemOffset, 0x24 };                              // from the variable groups: group 0 -> variables -> items -> appSeed variable -> value
        int[] Group1VariablesPath = { 0x28, 0x18 };                                                       // from the variable groups: group 1 -> variables (a list)
        byte[] AssetsPrefix = System.Text.Encoding.ASCII.GetBytes("Assets/");
    #endregion

    #region State
        const string FreshFileStartScene = "TutoScene";
        const string OasisScene = "HUBScene";
        const string StartScene = "Start";
        const string BootScene = "Boot";

        HashSet<string> initialScenes = new HashSet<string> { "", "Bootstrap", "BootLoader", "GCManagerService", "Start", "HUBScene", "Boot" };

        long IGTTicks = 0L;
        bool isFreshFileMode = false;
        bool justCreatedFile = false;
        bool justExitedOasis = false;

        bool ready = false;
        string gameVersion = "";
        IntPtr gaBase = IntPtr.Zero;
        IntPtr upBase = IntPtr.Zero;
        int sceneManagerRva = 0;
        int runtimeServiceLocatorRva = 0;
        int variableListSaverRva = 0;

        // Variable list indices of the boss flags: they are found by name once the variables are loaded
        int nogaiFlagIndex = 51;
        int finalBossFlagIndex = 52;
        bool indicesResolved = false;

        // Current / previous values of everything read from the game (allocating dynamic `current` and `old` objects is slow)
        string activeScene = "", prevActiveScene = "";
        float runPlaytime = 0f, prevRunPlaytime = 0f;
        float totalRunsPlaytime = 0f, prevTotalRunsPlaytime = 0f;
        bool nogaiKilled = false, prevNogaiKilled = false;
        bool finalBossKilled = false, prevFinalBossKilled = false;
        int appSeed = 0;
        string appSeedText = "0";

        // The scene name is only worked out again when the path changes
        string scenePathCache = "";
        string sceneNameCache = "";
    #endregion

    #region Helpers
        Action<object> Log = msg => print("[RoguePoP] " + (msg != null ? msg.ToString() : "null"));

        // Memory reading helpers (safe against Win32Exception during game launch/exit)
        Func<IntPtr, IntPtr> ReadPtr = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return IntPtr.Zero;
            try {
                IntPtr val;
                return game.ReadPointer(addr, out val) ? val : IntPtr.Zero;
            } catch { return IntPtr.Zero; }
        };

        Func<IntPtr, int> ReadInt = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return 0;
            try {
                int val;
                return game.ReadValue<int>(addr, out val) ? val : 0;
            } catch { return 0; }
        };

        Func<IntPtr, float> ReadFloat = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return 0f;
            try {
                float val;
                return game.ReadValue<float>(addr, out val) ? val : 0f;
            } catch { return 0f; }
        };

        Func<IntPtr, bool> ReadBool = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return false;
            try {
                bool val;
                return game.ReadValue<bool>(addr, out val) ? val : false;
            } catch { return false; }
        };

        Func<IntPtr, int, byte[]> ReadBytes = (addr, count) =>
        {
            if (addr == IntPtr.Zero || game == null) return null;
            try {
                return game.ReadBytes(addr, count);
            } catch { return null; }
        };

        Func<IntPtr, string> ReadIL2CppString = ptr =>
        {
            if (ptr == IntPtr.Zero) return null;
            int len = ReadInt(ptr + StringLengthOffset);
            if (len <= 0 || len > MaxStringLength) return null;

            byte[] bytes = ReadBytes(ptr + StringCharsOffset, len * 2);
            return bytes != null ? System.Text.Encoding.Unicode.GetString(bytes) : null;
        };

        // The path of a scene, if the bytes start with "Assets/" (up to the terminating zero), otherwise null
        Func<byte[], string> ParseAssetPath = bytes =>
        {
            if (bytes == null || bytes.Length < AssetsPrefix.Length) return null;

            for (int i = 0; i < AssetsPrefix.Length; i++) {
                if (bytes[i] != AssetsPrefix[i]) return null;
            }

            int len = 0;
            while (len < bytes.Length && bytes[len] != 0) len++;
            return System.Text.Encoding.UTF8.GetString(bytes, 0, len);
        };

        // The scene path is either stored inline at addr, or addr holds a pointer to it
        Func<IntPtr, string> ReadScenePath = addr =>
        {
            string path = ParseAssetPath(ReadBytes(addr, 128));
            if (path == null) {
                path = ParseAssetPath(ReadBytes(ReadPtr(addr), MaxScenePathLength));
            }
            return path;
        };

        Func<string, string> GetMD5 = path =>
        {
            try {
                using (System.Security.Cryptography.MD5 md5 = System.Security.Cryptography.MD5.Create())
                using (FileStream s = File.OpenRead(path)) {
                    return BitConverter.ToString(md5.ComputeHash(s)).Replace("-", "").ToLowerInvariant();
                }
            } catch { return ""; }
        };

        // Fixed pointers, built once the game version is known (see CreatePointers). DerefType.Bit64 is passed explicitly so that DeepPointer
        // doesn't have to query the process bitness each time. DeepPointer dereferences its base address first, and then every offset except the last one.
        DeepPointer activeSceneObjPtr = null;
        DeepPointer runtimeServiceLocatorPtr = null;
        DeepPointer variableListSaverPtr = null;

        // IL2CPP Singleton: [TypeInfo] -> [+0xB8] statics -> [+0x0] instance
        Func<int, DeepPointer> CreateSingletonPtr = typeInfoRva =>
            new DeepPointer(gaBase + typeInfoRva, DeepPointer.DerefType.Bit64, StaticsOffset, 0x0);

        Action CreatePointers = () =>
        {
            activeSceneObjPtr = new DeepPointer(upBase + sceneManagerRva, DeepPointer.DerefType.Bit64, ActiveSceneOffset);
            runtimeServiceLocatorPtr = CreateSingletonPtr(runtimeServiceLocatorRva);
            variableListSaverPtr = CreateSingletonPtr(variableListSaverRva);
        };

        Func<DeepPointer, IntPtr> DerefPtr = ptr =>
        {
            if (ptr == null || game == null) return IntPtr.Zero;
            try {
                return ptr.Deref<IntPtr>(game);
            } catch { return IntPtr.Zero; }
        };

        // Follows a path of pointers starting at p: reads the pointer at [p + offsets[0]], then [that + offsets[1]], and so on
        // for every offset except the last, which is only added. Returns the final address, or IntPtr.Zero if any pointer is null.
        // Reading from IntPtr.Zero gives zero/false/null, so the result can be passed straight to ReadInt, ReadBool, etc.
        Func<IntPtr, int[], IntPtr> Follow = (p, offsets) =>
        {
            if (p == IntPtr.Zero) return IntPtr.Zero;
            for (int i = 0; i < offsets.Length - 1; i++) {
                p = ReadPtr(p + offsets[i]);
                if (p == IntPtr.Zero) return IntPtr.Zero;
            }
            return p + offsets[offsets.Length - 1];
        };

        // `settings` is a dynamic object, and the first time each dynamic call site runs the runtime has to bind it, which causes a noticeable lag spike.
        // So every use of `settings` goes through this helper (one call site), and WarmUp runs it once in the init block,
        // so that the binding is done long before the run starts and not at the moment the timer starts.
        Func<string, bool> GetSetting = key => settings[key];

        Action WarmUp = () =>
        {
            try {
                GetSetting("biome_split");
                Log("Warmed up.");
            } catch { }
        };

        Func<string, bool> IsRealScene = scene => !string.IsNullOrEmpty(scene) && !initialScenes.Contains(scene);
    #endregion

    #region IL2CPP hooking
        // forgets the module addresses, so that the hook is redone the next time the game is available
        Action Unhook = () =>
        {
            ready = false;
            gaBase = IntPtr.Zero;
            upBase = IntPtr.Zero;
            sceneManagerRva = 0;
            runtimeServiceLocatorRva = 0;
            variableListSaverRva = 0;
            gameVersion = "";
            indicesResolved = false;
        };

        // Finds GameAssembly and UnityPlayer, works out the game version, and returns true once the IL2CPP runtime and the Unity scene manager are ready to be read
        Func<bool> TryHook = () =>
        {
            game.Refresh();

            ProcessModule mainModule = null;
            ProcessModule gaModule = null;
            ProcessModule upModule = null;

            foreach (ProcessModule m in game.Modules) {
                if (mainModule == null && m.ModuleName.Equals("The Rogue Prince of Persia.exe", StringComparison.OrdinalIgnoreCase)) {
                    mainModule = m;
                }
                if (gaModule == null && m.ModuleName.Equals("GameAssembly.dll", StringComparison.OrdinalIgnoreCase)) {
                    gaModule = m;
                }
                if (upModule == null && m.ModuleName.Equals("UnityPlayer.dll", StringComparison.OrdinalIgnoreCase)) {
                    upModule = m;
                }
                if (mainModule != null && gaModule != null && upModule != null) break;
            }

            if (gaModule == null || upModule == null) return false;
            if (gaModule.BaseAddress == IntPtr.Zero || upModule.BaseAddress == IntPtr.Zero) return false;

            IntPtr newGaBase = gaModule.BaseAddress;
            IntPtr newUpBase = upModule.BaseAddress;

            string exePath = (mainModule != null && !string.IsNullOrEmpty(mainModule.FileName))
                ? mainModule.FileName
                : (game.MainModule != null ? game.MainModule.FileName : "");
            string exeMd5 = !string.IsNullOrEmpty(exePath) ? GetMD5(exePath) : "";

            string newVersion;
            int newSceneManagerRva, newRuntimeServiceLocatorRva, newVariableListSaverRva, newNogaiFlagIndex, newFinalBossFlagIndex;
            if (exeMd5 == Version110Md5) {
                newVersion = "1.1.0";
                newSceneManagerRva = Version110SceneManager;
                newRuntimeServiceLocatorRva = Version110RuntimeServiceLocator;
                newVariableListSaverRva = Version110VariableListSaver;
                newNogaiFlagIndex = Version110NogaiFlagIndex;
                newFinalBossFlagIndex = Version110FinalBossFlagIndex;
            }
            else {
                newVersion = "1.0.4";
                newSceneManagerRva = Version104SceneManager;
                newRuntimeServiceLocatorRva = Version104RuntimeServiceLocator;
                newVariableListSaverRva = Version104VariableListSaver;
                newNogaiFlagIndex = Version104NogaiFlagIndex;
                newFinalBossFlagIndex = Version104FinalBossFlagIndex;
            }

            // RuntimeServiceLocator and VariableListSaver: TypeInfo -> statics -> instance
            IntPtr rslStatics = ReadPtr(ReadPtr(newGaBase + newRuntimeServiceLocatorRva) + StaticsOffset);
            if (ReadPtr(rslStatics) == IntPtr.Zero) return false;

            IntPtr vlsStatics = ReadPtr(ReadPtr(newGaBase + newVariableListSaverRva) + StaticsOffset);
            if (ReadPtr(vlsStatics) == IntPtr.Zero) return false;

            if (ReadPtr(newUpBase + newSceneManagerRva) == IntPtr.Zero) return false;

            gaBase = newGaBase;
            upBase = newUpBase;
            gameVersion = newVersion;
            sceneManagerRva = newSceneManagerRva;
            runtimeServiceLocatorRva = newRuntimeServiceLocatorRva;
            variableListSaverRva = newVariableListSaverRva;
            nogaiFlagIndex = newNogaiFlagIndex;
            finalBossFlagIndex = newFinalBossFlagIndex;
            CreatePointers();
            ready = true;
            Log("Successfully hooked [" + gameVersion + "] (MD5=" + exeMd5 + "): GameAssembly=0x" + gaBase.ToString("X") + ", UnityPlayer=0x" + upBase.ToString("X"));
            return true;
        };
    #endregion

    #region Reading game memory
        // Unity scene manager -> active scene -> asset path. The previous scene is kept while the game is booting or the scene can't be read.
        Func<bool> ReadScene = () =>
        {
            IntPtr activeSceneObj = DerefPtr(activeSceneObjPtr);
            if (activeSceneObj == IntPtr.Zero) return false;

            string path = ReadScenePath(activeSceneObj + ScenePathOffset);
            if (string.IsNullOrEmpty(path)) return false;

            if (path != scenePathCache) {
                scenePathCache = path;
                sceneNameCache = System.IO.Path.GetFileNameWithoutExtension(path);
            }

            if (!string.IsNullOrEmpty(sceneNameCache) && sceneNameCache != BootScene) {
                activeScene = sceneNameCache;
            }
            return true;
        };

        // PlaytimeService: runPlaytime and totalRunsPlaytime (floats that pause when the game is paused)
        Func<bool> ReadPlaytime = () =>
        {
            IntPtr playtime = Follow(DerefPtr(runtimeServiceLocatorPtr), PlaytimePath);
            if (playtime == IntPtr.Zero) return false;

            runPlaytime = ReadFloat(playtime);
            totalRunsPlaytime = ReadFloat(playtime + TotalRunsPlaytimeOffset);
            return true;
        };

        // The value of a bool variable of the variable list
        Func<IntPtr, bool> ReadFlag = variable =>
            ReadBool(variable + VariableValueOffset) || ReadBool(variable + VariableValueOffset + 1);


        // VariableListSaver: appSeed (group 0), and the boss flags (group 1). The variables are in groups, and every group has a list of variables.
        Func<bool> ReadVariables = () =>
        {
            IntPtr instance = DerefPtr(variableListSaverPtr);
            if (instance == IntPtr.Zero) return false;

            IntPtr listToSave = ReadPtr(instance + ListToSaveOffset);
            if (listToSave == IntPtr.Zero) return false;

            IntPtr groups = ReadPtr(listToSave + ListItemsOffset);
            if (groups == IntPtr.Zero) return false;

            int groupCount = ReadInt(listToSave + ListSizeOffset);

            if (groupCount > 0) {
                IntPtr seed = Follow(groups, AppSeedPath);
                if (seed != IntPtr.Zero) {
                    int newSeed = ReadInt(seed);
                    if (newSeed != appSeed) {
                        appSeed = newSeed;
                        appSeedText = newSeed.ToString();
                    }
                }
            }

            if (groupCount > 1) {
                IntPtr variables = ReadPtr(Follow(groups, Group1VariablesPath));
                IntPtr items = ReadPtr(variables + ListItemsOffset);
                int count = ReadInt(variables + ListSizeOffset);

                // The indices are found by name, once, as soon as group 1 is populated
                if (!indicesResolved) {
                    if (items != IntPtr.Zero && count > 0) {
                        for (int i = 0; i < count; i++) {
                            IntPtr variable = ReadPtr(items + ListFirstItemOffset + i * 8);
                            if (variable == IntPtr.Zero) continue;

                            string name = ReadIL2CppString(ReadPtr(variable + VariableNameOffset));
                            if (name == NogaiFlagName) nogaiFlagIndex = i;
                            else if (name == FinalBossFlagName) finalBossFlagIndex = i;
                        }
                    }
                    indicesResolved = true;
                    Log("Resolved VLS indices: Nogai=" + nogaiFlagIndex + ", Final=" + finalBossFlagIndex);
                }

                if (items != IntPtr.Zero) {
                    IntPtr nogai = ReadPtr(items + ListFirstItemOffset + nogaiFlagIndex * 8);
                    if (nogai != IntPtr.Zero) nogaiKilled = ReadFlag(nogai);

                    IntPtr finalBoss = ReadPtr(items + ListFirstItemOffset + finalBossFlagIndex * 8);
                    if (finalBoss != IntPtr.Zero) finalBossKilled = ReadFlag(finalBoss);
                }
            }
            return true;
        };
    #endregion

    #region init
        Action<object, Process> Init = (newSettings, newGame) =>
        {
            settings = newSettings;
            game = newGame;

            Unhook();

            activeScene = prevActiveScene = "";
            runPlaytime = prevRunPlaytime = 0f;
            totalRunsPlaytime = prevTotalRunsPlaytime = 0f;
            nogaiKilled = prevNogaiKilled = false;
            finalBossKilled = prevFinalBossKilled = false;
            appSeed = 0;
            appSeedText = "0";
            nogaiFlagIndex = Version104NogaiFlagIndex;
            finalBossFlagIndex = Version104FinalBossFlagIndex;
            scenePathCache = "";
            sceneNameCache = "";

            WarmUp();
        };
        vars.Init = Init;
    #endregion

    #region exit
        Action Exit = Unhook;
        vars.Exit = Exit;
    #endregion

    #region shutdown
        Action Shutdown = Unhook;
        vars.Shutdown = Shutdown;
    #endregion

    #region update
        Func<bool> Update = () =>
        {
            if (game == null) return false;
            try {
                if (game.HasExited) return false;
            } catch {
                return false;
            }

            // snapshot of the previous cycle
            prevActiveScene = activeScene;
            prevRunPlaytime = runPlaytime;
            prevTotalRunsPlaytime = totalRunsPlaytime;
            prevNogaiKilled = nogaiKilled;
            prevFinalBossKilled = finalBossKilled;

            try {
                // deferred hook: wait until the game's modules and managers are ready
                if (!ready && !TryHook()) return false;

                ReadScene();
                ReadPlaytime();
                ReadVariables();

                // LiveSplit custom metadata variable
                timer.Run.Metadata.SetCustomVariable("seed", appSeedText);

                if (activeScene != prevActiveScene) {
                    Log("Scene: " + prevActiveScene + " -> " + activeScene);
                }
            } catch (Exception ex) {
                Log("Exception in update: " + ex);
                return false;
            }

            return true;
        };
        vars.Update = Update;

        // the version is set from the update block, because lambdas can't assign it
        vars.GetVersion = (Func<string>)(() => gameVersion);
    #endregion

    #region onStart
        Action OnStart = () =>
        {
            justExitedOasis = false;
            justCreatedFile = false;

            double startSeconds = isFreshFileMode ? totalRunsPlaytime : runPlaytime;
            IGTTicks = (long)Math.Round(startSeconds * 10000000.0);
        };
        vars.OnStart = OnStart;
    #endregion

    #region onReset
        Action OnReset = () =>
        {
            IGTTicks = 0L;
            isFreshFileMode = false;
            justCreatedFile = false;
            justExitedOasis = false;
        };
        vars.OnReset = OnReset;
    #endregion

    #region start
        Func<bool> Start = () =>
        {
            justCreatedFile |= prevActiveScene != FreshFileStartScene && activeScene == FreshFileStartScene;
            justExitedOasis |= prevActiveScene == OasisScene && activeScene != OasisScene && activeScene != StartScene;

            isFreshFileMode = justCreatedFile && totalRunsPlaytime > 0 && GetSetting("fresh_file_start");
            bool oasisStart = justExitedOasis && runPlaytime < prevRunPlaytime && GetSetting("oasis_start");

            return isFreshFileMode || oasisStart;
        };
        vars.Start = Start;
    #endregion

    #region reset
        Func<bool> Reset = () =>
            !isFreshFileMode && prevActiveScene != OasisScene && activeScene == OasisScene && GetSetting("oasis_reset");
        vars.Reset = Reset;
    #endregion

    #region gameTime
        Func<TimeSpan> GameTime = () =>
        {
            if (!ready) return TimeSpan.FromTicks(IGTTicks);

            double oldSeconds = isFreshFileMode ? prevTotalRunsPlaytime : prevRunPlaytime;
            double currentSeconds = isFreshFileMode ? totalRunsPlaytime : runPlaytime;

            long currentTicks = (long)Math.Round(currentSeconds * 10000000.0);
            long oldTicks = (long)Math.Round(oldSeconds * 10000000.0);
            long tickDelta = currentTicks - oldTicks;

            if (tickDelta > 0 && (oldTicks > 0 || IGTTicks == 0L)) {
                IGTTicks += tickDelta;
            }

            return TimeSpan.FromTicks(IGTTicks);
        };
        vars.GameTime = GameTime;
    #endregion

    #region split
        Func<bool> Split = () =>
        {
            bool inRealScene = IsRealScene(activeScene);

            // Biome and boss arena scene transitions, and (Fresh File Mode / Story Journey) leaving the Oasis into a successive run
            if (inRealScene && activeScene != prevActiveScene
                && (IsRealScene(prevActiveScene) || (isFreshFileMode && prevActiveScene == OasisScene))
                && GetSetting("biome_split"))
            {
                return true;
            }

            // Nogai phase 1
            if (inRealScene && !prevNogaiKilled && nogaiKilled && GetSetting("nogai_one")) return true;

            // Nogai final boss
            if (inRealScene && !prevFinalBossKilled && finalBossKilled && GetSetting("final_split")) return true;

            return false;
        };
        vars.Split = Split;
    #endregion

    // Force garbage collection now so that it doesn't cause a lag spike after the run starts
    GC.Collect();

    print("rogue_pop.asl " + DateTime.Now.ToString());
}

init
{
    vars.Init(settings, game);
}

exit
{
    vars.Exit();
}

shutdown
{
    vars.Shutdown();
}

update
{
    bool updated = vars.Update();
    version = vars.GetVersion();
    return updated;
}

onStart
{
    vars.OnStart();
}

onReset
{
    vars.OnReset();
}

start
{
    return vars.Start();
}

reset
{
    return vars.Reset();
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
