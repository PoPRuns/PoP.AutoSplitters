state("TheLostCrown") {}
state("TheLostCrown_plus") {}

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
            "Components/POPTLC.Settings.xml",
            "settings/POPTLC.Settings.xml",
            "POPTLC.Settings.xml"
        };

        string xmlFile = searchPaths.FirstOrDefault(p => File.Exists(p));
        if (xmlFile != null) {
            System.Xml.Linq.XDocument doc = System.Xml.Linq.XDocument.Load(xmlFile);
            if (doc.Root != null) {
                loadSettingsRecursive(doc.Root.Elements("Setting"), null);
            }
            doc = null;
        } else {
            throw new FileNotFoundException("POPTLC.Settings.xml not found in Components/, settings/, or current folder.");
        }

        // de-reference unneeded objects to allow for garbage collection
        loadSettingsRecursive = null;
        searchPaths = null;

        if (timer.CurrentTimingMethod != TimingMethod.GameTime) {
            DialogResult mbox = MessageBox.Show(timer.Form,
                "This game uses an in-game timer as the primary timing method.\nWould you like to switch to Game Time?",
                "LiveSplit | Prince of Persia: The Lost Crown",
                MessageBoxButtons.YesNo);

            if (mbox == DialogResult.Yes) {
                timer.CurrentTimingMethod = TimingMethod.GameTime;
            }
        }
    #endregion

    #region Memory layout
        // Type infos (from the base address of the module) and Unity globals
        const int PauseManagerTypeInfo = 0x359B678;       // GameAssembly.dll
        const int LootManagerTypeInfo = 0x35AA360;        // GameAssembly.dll
        const int SpeedrunManagerTypeInfo = 0x35A7F00;    // GameAssembly.dll
        const int ChallengeManagerTypeInfo = 0x359BAA0;   // GameAssembly.dll
        const int TypeInfoDefinitionTable = 0x37486D8;    // GameAssembly.dll
        const int UIManagerTableOffset = 4449 * 8;        // UIManager entry in the type info definition table
        const int RuntimeSceneManager = 0x1B1FEB0;        // UnityPlayer.dll (g_runtimeSceneManager)

        const int ParentClassOffset = 0x58;
        const int StaticsOffset = 0xB8;
        const int ActiveSceneOffset = 0x48;
        const int SceneAssetPathOffset = 0x10;

        // Slots of the string cache
        const int LevelSlot = 0;
        const int ShortLevelSlot = 1;

        // IL2CPP string: length, then UTF-16 characters
        const int StringLengthOffset = 0x10;
        const int StringCharsOffset = 0x14;

        // IL2CPP List<T> and Dictionary<K, V>
        const int ListItemsOffset = 0x10;
        const int ListSizeOffset = 0x18;
        const int ListFirstItemOffset = 0x20;
        const int DictEntriesOffset = 0x18;
        const int DictCountOffset = 0x20;

        // PauseManager statics
        const int IsPausedOffset = 0x10;
        const int PlayerComponentOffset = 0x28;

        // PlayerComponent
        const int PlayerInputOffset = 0x310;
        const int IsClairvoyanceEnabledOffset = 0xC8;
        const int UnlockableAbilitiesOffset = 0x280;
        const int AbilityEnabledOffset = 0x20;
        const int MaxStonePointsOffset = 0x24;
        const int AvailableStonesOffset = 0x38;
        const int InventoryDictOffset = 0x10;
        const int InventoryItemAmountOffset = 0x14;

        // LootManager
        const int LootEntryTypeOffset = 0x2C;
        const int LevelNameOffset = 0x28;
        const int ShortLevelNameOffset = 0x38;

        // ChallengeManager
        const int ChallengeTypeOffset = 0x90;

        // Size of one Dictionary<EItemType, InventoryItem> entry (hash, next, key, value pointer)
        const int InventoryEntrySize = 24;

        // Sanity limits on the number of items in the lists and dictionaries that are read. Anything bigger is treated as garbage memory.
        const int MaxAbilityCount = 100;
        const int MaxAmuletCount = 100;
        const int MaxLootCount = 500;
        const int MaxInventoryCount = 200;

        // Pointer paths, allocated once. Each offset except the last is dereferenced (see Follow).
        int[] InputModePath = { 0x48, 0x68 };                          // from PlayerInput: m_inputStateInfo -> m_inputMode
        int[] PlayerAbilitiesStateInfoPath = { 0x328, 0xA8 };          // from PlayerComponent: PlayerAbilities -> m_stateInfo
        int[] CurrentPlayerActionPath = { 0x1B0, 0x84 };               // from abilities state: m_ability -> m_currentPlayerActionInternal
        int[] StoneOfKnowledgeStateInfoPath = { 0x378, 0x40 };         // from PlayerComponent: PlayerStoneOfKnowledge -> StateInfo
        int[] InventoryStateInfoPath = { 0x370, 0x40 };                // from PlayerComponent: PlayerInventory -> StateInfo
        int[] SpeedrunTimerPath = { 0x88, 0x20 };                      // from SpeedrunManager: main -> timer
        int[] ChallengeStatePath = { 0x88, 0x40 };                     // from ChallengeManager: handler -> state
        int[] LootSaveDataListPath = { 0x88, 0x10 };                   // from LootManager: m_saveData -> m_data
        int[] CurrentLevelDataPath = { 0x90, 0x10 };                   // from LootManager: current level instance -> level data
        int[] Boss1HealthPath = { 0x3E8, 0x48, 0x28 };                 // from UIManager: boss bar 1 -> health state info -> health
        int[] Boss1LocIdPath = { 0x3E8, 0x58, 0x18, 0x10 };            // from UIManager: boss bar 1 -> ed -> loc string info -> loc id
        int[] Boss2HealthPath = { 0x3F0, 0x48, 0x28 };                 // from UIManager: boss bar 2 -> health state info -> health
    #endregion

    #region State management
        const string NormalStartScene = "KIN_BAT_02";
        const string DlcStartScene = "RAD_INT_01_BATTLEFIELD";
        const string MainMenuScene = "GameManager";

        HashSet<string> CompletedSplits = new HashSet<string>();
        long IGTTicks = 0L;
        int mode = 0; // 0: Not running, 1: Full game, 2: DLC, 3: Divine Trials IL
        bool ready = false;
        IntPtr gaBase = IntPtr.Zero;
        IntPtr upBase = IntPtr.Zero;

        // Current / previous values of everything read from the game (allocating dynamic `current` and `old` objects is slow)
        string activeScene = "", prevActiveScene = "";
        string level = "", prevLevel = "";
        string shortLevel = "", prevShortLevel = "";
        int inputMode = 0, prevInputMode = 0;
        int playerAction = 0, prevPlayerAction = 0;
        bool isPaused = false, prevIsPaused = false;
        bool isClairvoyanceUnlocked = false;
        int amuletCapacity = 0, prevAmuletCapacity = 0;
        double speedrunTimer = 0.0, prevSpeedrunTimer = 0.0;
        int challengeType = 0;
        int challengeState = 0, prevChallengeState = 0;
        int boss1LocId = 0, prevBoss1LocId = 0;
        int boss1Health = 0, prevBoss1Health = 0;
        int boss2Health = 0, prevBoss2Health = 0;
        int lootCount = 0, prevLootCount = 0;

        // Collections of the current cycle only: cleared and reused instead of reallocated
        List<IntPtr> lootEntries = new List<IntPtr>();
        List<int> lootTypes = new List<int>();
        List<IntPtr> unlockableAbilities = new List<IntPtr>();
        List<int> availableAmulets = new List<int>();

        // The inventory is compared against the previous cycle, so these two dictionaries are swapped each time it is read
        Dictionary<int, int> inventory = new Dictionary<int, int>();
        Dictionary<int, int> prevInventory = new Dictionary<int, int>();
        bool inventoryRead = false; // whether the inventory was refreshed this cycle

        // Split keys are cached so that no strings get built on every cycle
        Dictionary<int, string> abilityKeys = new Dictionary<int, string>();
        Dictionary<int, string> lootKeys = new Dictionary<int, string>();
        Dictionary<int, string> amuletKeys = new Dictionary<int, string>();
        Dictionary<int, string> playerActionKeys = new Dictionary<int, string>();
        string levelActionKey = "level_action____0";
        string bossKey = "boss__0__";

        // Strings read from the game are only re-read when the pointer to them changes. A failed read is never cached.
        IntPtr scenePathPtrCache = IntPtr.Zero, sceneObjCache = IntPtr.Zero;
        string sceneNameCache = "";
        IntPtr[] stringPtrCache = new IntPtr[2]; // indexed by LevelSlot and ShortLevelSlot
        string[] stringCache = new string[] { "", "" };
    #endregion

    #region Helpers
        Action<object> Log = msg => print("[TLC] " + (msg != null ? msg.ToString() : "null"));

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

        Func<IntPtr, bool> ReadBool = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return false;
            try {
                bool val;
                return game.ReadValue<bool>(addr, out val) ? val : false;
            } catch { return false; }
        };

        Func<IntPtr, double> ReadDouble = addr =>
        {
            if (addr == IntPtr.Zero || game == null) return 0.0;
            try {
                double val;
                return game.ReadValue<double>(addr, out val) ? val : 0.0;
            } catch { return 0.0; }
        };

        Func<IntPtr, int, string> ReadUtf8 = (addr, maxLen) =>
        {
            if (addr == IntPtr.Zero || game == null) return null;
            try {
                byte[] bytes = game.ReadBytes(addr, maxLen);
                if (bytes == null || bytes.Length == 0) return null;
                int len = 0;
                while (len < bytes.Length && bytes[len] != 0) len++;
                return len > 0 ? System.Text.Encoding.UTF8.GetString(bytes, 0, len) : null;
            } catch { return null; }
        };

        Func<IntPtr, string> ReadIL2CppString = ptr =>
        {
            if (ptr == IntPtr.Zero || game == null) return null;
            try {
                int len;
                if (!game.ReadValue<int>(ptr + StringLengthOffset, out len) || len <= 0 || len > 512) return null;
                byte[] bytes = game.ReadBytes(ptr + StringCharsOffset, len * 2);
                if (bytes == null) return null;
                return System.Text.Encoding.Unicode.GetString(bytes);
            } catch { return null; }
        };

        Func<IntPtr, int, string> ReadCachedString = (ptr, slot) =>
        {
            if (ptr == IntPtr.Zero || ptr != stringPtrCache[slot]) {
                string name = ReadIL2CppString(ptr);
                if (name != null) {
                    stringCache[slot] = name;
                    stringPtrCache[slot] = ptr;
                }
                else {
                    stringCache[slot] = "";
                    stringPtrCache[slot] = IntPtr.Zero;
                }
            }
            return stringCache[slot];
        };

        // Gets (or builds once) a split key like "loot__5"
        Func<Dictionary<int, string>, string, int, string> GetKey = (cache, prefix, n) =>
        {
            string key;
            if (!cache.TryGetValue(n, out key)) {
                key = prefix + n;
                cache[n] = key;
            }
            return key;
        };

        // IL2CPP List<T>: returns the raw bytes of all of its items, or null if the list is missing, empty, or larger than maxCount (a sanity limit)
        Func<IntPtr, int, int, byte[]> ReadListBytes = (list, itemSize, maxCount) =>
        {
            if (list == IntPtr.Zero) return null;

            IntPtr items = ReadPtr(list + ListItemsOffset);
            int count = ReadInt(list + ListSizeOffset);
            if (items == IntPtr.Zero || count <= 0 || count > maxCount) return null;

            return game.ReadBytes(items + ListFirstItemOffset, count * itemSize);
        };

        // Fills `output` (cleared first) with the items of a List<T> of pointers. Returns false if the list could not be read.
        Func<IntPtr, int, List<IntPtr>, bool> ReadPtrList = (list, maxCount, output) =>
        {
            output.Clear();
            byte[] raw = ReadListBytes(list, 8, maxCount);
            if (raw == null) return false;

            for (int i = 0; i < raw.Length / 8; i++) {
                output.Add((IntPtr)BitConverter.ToInt64(raw, i * 8));
            }
            return true;
        };

        // Same, for a List<int>
        Func<IntPtr, int, List<int>, bool> ReadIntList = (list, maxCount, output) =>
        {
            output.Clear();
            byte[] raw = ReadListBytes(list, 4, maxCount);
            if (raw == null) return false;

            for (int i = 0; i < raw.Length / 4; i++) {
                output.Add(BitConverter.ToInt32(raw, i * 4));
            }
            return true;
        };

        // IL2CPP Dictionary<K, V>: returns the raw bytes of all of its entries, or null if it is missing, empty, or larger than maxCount
        Func<IntPtr, int, int, byte[]> ReadDictEntries = (dict, entrySize, maxCount) =>
        {
            if (dict == IntPtr.Zero) return null;

            IntPtr entries = ReadPtr(dict + DictEntriesOffset);
            int count = ReadInt(dict + DictCountOffset);
            if (entries == IntPtr.Zero || count <= 0 || count > maxCount) return null;

            return game.ReadBytes(entries + ListFirstItemOffset, count * entrySize);
        };

        // Fixed pointer paths from GameAssembly.dll. They are built once the module is found (see CreatePointers),
        // not on every cycle. DerefType.Bit64 is passed explicitly so that DeepPointer doesn't have to query the process bitness each time.
        // Note that DeepPointer dereferences its base address first, and then every offset except the last one.
        DeepPointer pmStaticsPtr = null;
        DeepPointer lmInstPtr = null;
        DeepPointer smInstPtr = null;
        DeepPointer cmInstPtr = null;
        DeepPointer uimInstPtr = null;

        // IL2CPP Singleton<T> pattern: [TypeInfo] -> klass -> [+0x58] parent -> [+0xB8] statics -> [+0x0] m_instance
        Func<int, DeepPointer> CreateSingletonPtr = typeInfoRva =>
            new DeepPointer(gaBase + typeInfoRva, DeepPointer.DerefType.Bit64, ParentClassOffset, StaticsOffset, 0x0);

        Action CreatePointers = () =>
        {
            // PauseManager TypeInfo -> [+0xB8] statics
            pmStaticsPtr = new DeepPointer(gaBase + PauseManagerTypeInfo, DeepPointer.DerefType.Bit64, StaticsOffset);
            lmInstPtr = CreateSingletonPtr(LootManagerTypeInfo); // LootManager
            smInstPtr = CreateSingletonPtr(SpeedrunManagerTypeInfo); // SpeedrunManager
            cmInstPtr = CreateSingletonPtr(ChallengeManagerTypeInfo); // ChallengeManager
            // UIManager: typeInfoDefinitionTable [GameAssembly.dll + 0x37486D8] -> entry 4449 (4449 * 8 = 0x8AF8) -> [+0x58] parent -> [+0xB8] statics -> [+0x0] m_instance
            uimInstPtr = new DeepPointer(gaBase + TypeInfoDefinitionTable, DeepPointer.DerefType.Bit64, UIManagerTableOffset, ParentClassOffset, StaticsOffset, 0x0);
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
        // So every use of `settings` goes through one of these helpers (one call site each), and WarmUp runs them all once in the init block,
        // so that the binding is done long before the run starts and not at the moment the timer starts.
        Func<string, bool> HasSetting = key => settings.ContainsKey(key);
        Func<string, bool> GetSetting = key => settings[key];

        Action WarmUp = () =>
        {
            try {
                GetSetting("boss");
                HasSetting("boss");
                Log("Warmed up.");
            } catch { }
        };

        // Split handler helper
        Func<string, bool> CheckSplit = key =>
        {
            // already completed splits are by far the most common case, so they are rejected before touching the dynamic settings object
            if (CompletedSplits.Contains(key)) return false;

            if (timer.CurrentPhase != TimerPhase.Running) return false;

            if (!HasSetting(key)
              || !GetSetting(key)
              || !CompletedSplits.Add(key)
            ) {
                return false;
            }

            Log("Completed: " + key);
            return true;
        };
    #endregion

    #region IL2CPP hooking
        // forgets the module addresses, so that the hook is redone the next time the game is available
        Action Unhook = () =>
        {
            ready = false;
            gaBase = IntPtr.Zero;
            upBase = IntPtr.Zero;
        };

        // Finds GameAssembly and UnityPlayer, and returns true once the IL2CPP runtime and the Unity scene manager are ready to be read
        Func<bool> TryHook = () =>
        {
            game.Refresh();

            ProcessModule gaModule = null;
            ProcessModule upModule = null;

            foreach (ProcessModule m in game.Modules) {
                if (gaModule == null && (
                    m.ModuleName.Equals("GameAssembly.dll", StringComparison.OrdinalIgnoreCase) ||
                    m.ModuleName.Equals("GameAssembly_plus.dll", StringComparison.OrdinalIgnoreCase))) {
                    gaModule = m;
                }
                if (upModule == null && m.ModuleName.Equals("UnityPlayer.dll", StringComparison.OrdinalIgnoreCase)) {
                    upModule = m;
                }
                if (gaModule != null && upModule != null) break;
            }

            if (gaModule == null || upModule == null) return false;
            if (gaModule.BaseAddress == IntPtr.Zero || upModule.BaseAddress == IntPtr.Zero) return false;

            IntPtr newGaBase = gaModule.BaseAddress;
            IntPtr newUpBase = upModule.BaseAddress;

            IntPtr pmClass = IntPtr.Zero;
            if (!game.ReadPointer(newGaBase + PauseManagerTypeInfo, out pmClass) || pmClass == IntPtr.Zero) return false;

            IntPtr pmStatics = IntPtr.Zero;
            if (!game.ReadPointer(pmClass + StaticsOffset, out pmStatics) || pmStatics == IntPtr.Zero) return false;

            IntPtr sceneMgr = IntPtr.Zero;
            if (!game.ReadPointer(newUpBase + RuntimeSceneManager, out sceneMgr) || sceneMgr == IntPtr.Zero) return false;

            IntPtr activeSceneCheck = IntPtr.Zero;
            if (!game.ReadPointer(sceneMgr + ActiveSceneOffset, out activeSceneCheck) || activeSceneCheck == IntPtr.Zero) return false;

            gaBase = newGaBase;
            upBase = newUpBase;
            CreatePointers();
            ready = true;
            Log("Successfully hooked: GameAssembly=0x" + gaBase.ToString("X") + ", UnityPlayer=0x" + upBase.ToString("X"));
            return true;
        };
    #endregion

    #region Reading game memory
        // Unity scene manager -> active scene -> asset path
        Action ReadScene = () =>
        {
            IntPtr sceneMgr = ReadPtr(upBase + RuntimeSceneManager);
            IntPtr activeSceneObj = ReadPtr(sceneMgr + ActiveSceneOffset);
            IntPtr assetPathPtr = ReadPtr(activeSceneObj + SceneAssetPathOffset);

            if (assetPathPtr != IntPtr.Zero && assetPathPtr == scenePathPtrCache && activeSceneObj == sceneObjCache) {
                activeScene = sceneNameCache;
            }
            else {
                string path = ReadUtf8(assetPathPtr, 256);
                if (!string.IsNullOrEmpty(path)) {
                    sceneNameCache = System.IO.Path.GetFileNameWithoutExtension(path);
                    scenePathPtrCache = assetPathPtr;
                    sceneObjCache = activeSceneObj;
                    activeScene = sceneNameCache;
                }
                else {
                    activeScene = prevActiveScene;
                }
            }
        };

        // PlayerAbilities
        Func<IntPtr, bool> ReadAbilities = pc =>
        {
            IntPtr abilInfo = ReadPtr(Follow(pc, PlayerAbilitiesStateInfoPath));
            if (abilInfo == IntPtr.Zero) return false;

            isClairvoyanceUnlocked = ReadBool(abilInfo + IsClairvoyanceEnabledOffset);
            playerAction = ReadInt(Follow(abilInfo, CurrentPlayerActionPath));
            ReadPtrList(ReadPtr(abilInfo + UnlockableAbilitiesOffset), MaxAbilityCount, unlockableAbilities);
            return true;
        };

        // PlayerStoneOfKnowledge
        Func<IntPtr, bool> ReadAmulets = pc =>
        {
            availableAmulets.Clear();

            IntPtr sokInfo = ReadPtr(Follow(pc, StoneOfKnowledgeStateInfoPath));
            if (sokInfo == IntPtr.Zero) return false;

            int cap = ReadInt(sokInfo + MaxStonePointsOffset);
            if (cap > 0) amuletCapacity = cap;

            ReadIntList(ReadPtr(sokInfo + AvailableStonesOffset), MaxAmuletCount, availableAmulets);
            return true;
        };

        // PlayerInventory: Dictionary<EItemType, InventoryItem>
        Func<IntPtr, bool> ReadInventory = pc =>
        {
            // swap, so that last cycle's inventory becomes "old" and the oldest dictionary is reused
            Dictionary<int, int> swapInv = prevInventory;
            prevInventory = inventory;
            inventory = swapInv;
            inventory.Clear();
            inventoryRead = true;

            IntPtr invInfo = ReadPtr(Follow(pc, InventoryStateInfoPath));
            if (invInfo == IntPtr.Zero) return false;

            byte[] entries = ReadDictEntries(ReadPtr(invInfo + InventoryDictOffset), InventoryEntrySize, MaxInventoryCount);
            if (entries == null) return false;

            for (int i = 0; i < entries.Length / InventoryEntrySize; i++) {
                int offset = i * InventoryEntrySize;
                if (BitConverter.ToInt32(entries, offset) < 0) continue; // unused entry

                int key = BitConverter.ToInt32(entries, offset + 8);
                IntPtr item = (IntPtr)BitConverter.ToInt64(entries, offset + 16);
                inventory[key] = item != IntPtr.Zero ? ReadInt(item + InventoryItemAmountOffset) : 0;
            }
            return true;
        };

        // PauseManager: pause state and the player component (input, abilities, amulets, inventory)
        Func<bool> ReadPlayer = () =>
        {
            IntPtr pmStatics = DerefPtr(pmStaticsPtr);
            if (pmStatics == IntPtr.Zero) return false;

            isPaused = ReadBool(pmStatics + IsPausedOffset);

            IntPtr pc = ReadPtr(pmStatics + PlayerComponentOffset);
            if (pc == IntPtr.Zero) return false;

            IntPtr pInput = ReadPtr(pc + PlayerInputOffset);
            if (pInput != IntPtr.Zero) {
                inputMode = ReadInt(Follow(pInput, InputModePath));
            }

            ReadAbilities(pc);
            ReadAmulets(pc);
            ReadInventory(pc);
            return true;
        };

        // LootManager: collected loot and the current level
        Func<bool> ReadLoot = () =>
        {
            lootTypes.Clear();
            lootCount = 0;

            IntPtr lmInst = DerefPtr(lmInstPtr);
            if (lmInst == IntPtr.Zero) return false;

            // m_saveData -> m_data: List<LootSaveData.EntryData>
            if (ReadPtrList(ReadPtr(Follow(lmInst, LootSaveDataListPath)), MaxLootCount, lootEntries)) {
                lootCount = lootEntries.Count;
                foreach (IntPtr entry in lootEntries) {
                    if (entry != IntPtr.Zero) lootTypes.Add(ReadInt(entry + LootEntryTypeOffset));
                }
            }

            IntPtr lvlData = ReadPtr(Follow(lmInst, CurrentLevelDataPath));
            if (lvlData == IntPtr.Zero) return false;

            level = ReadCachedString(ReadPtr(lvlData + LevelNameOffset), LevelSlot);
            shortLevel = ReadCachedString(ReadPtr(lvlData + ShortLevelNameOffset), ShortLevelSlot);
            return true;
        };

        Func<bool> ReadSpeedrun = () =>
        {
            IntPtr smInst = DerefPtr(smInstPtr);
            if (smInst == IntPtr.Zero) return false;

            IntPtr timerAddress = Follow(smInst, SpeedrunTimerPath);
            if (timerAddress != IntPtr.Zero) speedrunTimer = ReadDouble(timerAddress);
            return true;
        };

        Func<bool> ReadChallenge = () =>
        {
            IntPtr cmInst = DerefPtr(cmInstPtr);
            if (cmInst == IntPtr.Zero) return false;

            challengeType = ReadInt(cmInst + ChallengeTypeOffset);

            IntPtr stateAddress = Follow(cmInst, ChallengeStatePath);
            if (stateAddress != IntPtr.Zero) challengeState = ReadInt(stateAddress);
            return true;
        };

        // UIManager boss health bars (zero when missing)
        Func<bool> ReadBoss = () =>
        {
            boss1Health = 0;
            boss2Health = 0;
            boss1LocId = 0;

            IntPtr uimInst = DerefPtr(uimInstPtr);
            if (uimInst == IntPtr.Zero) return false;

            boss1Health = ReadInt(Follow(uimInst, Boss1HealthPath));
            boss1LocId = ReadInt(Follow(uimInst, Boss1LocIdPath));
            boss2Health = ReadInt(Follow(uimInst, Boss2HealthPath));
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
            level = prevLevel = "";
            shortLevel = prevShortLevel = "";
            inputMode = prevInputMode = 0;
            playerAction = prevPlayerAction = 0;
            isPaused = prevIsPaused = false;
            isClairvoyanceUnlocked = false;
            amuletCapacity = prevAmuletCapacity = 0;
            speedrunTimer = prevSpeedrunTimer = 0.0;
            challengeType = 0;
            challengeState = prevChallengeState = 0;
            boss1LocId = prevBoss1LocId = 0;
            boss1Health = prevBoss1Health = 0;
            boss2Health = prevBoss2Health = 0;
            lootCount = prevLootCount = 0;
            lootTypes.Clear();
            unlockableAbilities.Clear();
            availableAmulets.Clear();
            inventory.Clear();
            prevInventory.Clear();
            inventoryRead = false;
            scenePathPtrCache = sceneObjCache = IntPtr.Zero;
            sceneNameCache = "";
            stringPtrCache[LevelSlot] = stringPtrCache[ShortLevelSlot] = IntPtr.Zero;
            stringCache[LevelSlot] = stringCache[ShortLevelSlot] = "";
            levelActionKey = "level_action____0";
            bossKey = "boss__0__";

            WarmUp();
        };
        vars.Init = Init;
    #endregion

    #region exit
        Action Exit = Unhook;
        vars.Exit = Exit;
    #endregion

    #region shutdown
        Action Shutdown = () =>
        {
            Unhook();
            mode = 0;
            IGTTicks = 0L;
        };
        vars.Shutdown = Shutdown;
    #endregion

    #region update
        // Rebuilds composite split keys when their inputs change, and logs changes
        Action UpdateKeysAndLog = () =>
        {
            if (level != prevLevel || playerAction != prevPlayerAction) {
                levelActionKey = "level_action__" + level + "__" + playerAction;
            }
            if (boss1LocId != prevBoss1LocId || level != prevLevel) {
                bossKey = "boss__" + boss1LocId + "__" + level;
            }

            if (activeScene != prevActiveScene) Log("activeScene: " + prevActiveScene + " -> " + activeScene);
            if (level != prevLevel) Log("level: " + prevLevel + " -> " + level);
            if (shortLevel != prevShortLevel) Log("shortLevel: " + prevShortLevel + " -> " + shortLevel);
            if (inputMode != prevInputMode) Log("inputMode: " + prevInputMode + " -> " + inputMode);
            if (boss1LocId != prevBoss1LocId) Log("boss1LocId: " + prevBoss1LocId + " -> " + boss1LocId);
            if (lootCount != prevLootCount) Log("lootCount: " + prevLootCount + " -> " + lootCount);
            if (amuletCapacity != prevAmuletCapacity) Log("amuletCapacity: " + prevAmuletCapacity + " -> " + amuletCapacity);

            for (int i = prevLootCount; i < lootCount; i++) {
                Log("New Loot Added: index=" + i + ", type=" + lootTypes[i]);
            }
        };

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
            prevLevel = level;
            prevShortLevel = shortLevel;
            prevInputMode = inputMode;
            prevPlayerAction = playerAction;
            prevIsPaused = isPaused;
            prevAmuletCapacity = amuletCapacity;
            prevSpeedrunTimer = speedrunTimer;
            prevChallengeState = challengeState;
            prevBoss1LocId = boss1LocId;
            prevBoss1Health = boss1Health;
            prevBoss2Health = boss2Health;
            prevLootCount = lootCount;
            inventoryRead = false;

            try {
                // deferred hook: wait until the game's modules and managers are ready
                if (!ready && !TryHook()) return false;

                ReadScene();
                ReadPlayer();
                ReadLoot();
                ReadSpeedrun();
                ReadChallenge();
                ReadBoss();
                UpdateKeysAndLog();
            } catch {
                return false;
            }

            return true;
        };
        vars.Update = Update;
    #endregion

    #region onStart
        Action OnStart = () =>
        {
            Log(isPaused);
            Log(level);
            Log(inputMode);
            Log(playerAction);

            Log(boss1LocId);
            Log(boss1Health);
            Log(boss2Health);
        };
        vars.OnStart = OnStart;
    #endregion

    #region onReset
        Action OnReset = () =>
        {
            // Refresh all splits when the run is reset, none are yet completed
            CompletedSplits.Clear();
            IGTTicks = 0L;
            mode = 0;
        };
        vars.OnReset = OnReset;
    #endregion

    #region start
        Func<bool> Start = () =>
        {
            if (prevActiveScene == "UIManager") return false;

            if (activeScene == NormalStartScene && prevActiveScene == NormalStartScene) {
                mode = 1;
            }
            else if (activeScene == DlcStartScene && prevActiveScene != DlcStartScene) {
                mode = 2;
            }
            else if (challengeType == 6 && prevChallengeState == 2 && challengeState == 4 && speedrunTimer > 0) {
                mode = 3;
            }

            if (mode > 0) {
                IGTTicks = 0L;
                return true;
            }
            return false;
        };
        vars.Start = Start;
    #endregion

    #region reset
        // Auto-reset only for Divine Trials
        Func<bool> Reset = () => mode == 3 && challengeState != 4 && challengeState != 8;
        vars.Reset = Reset;
    #endregion

    #region gameTime
        Func<TimeSpan> GameTime = () =>
        {
            long currentTicks = (long)Math.Round(speedrunTimer * 10000000.0);
            long oldTicks = (long)Math.Round(prevSpeedrunTimer * 10000000.0);
            long tickDelta = currentTicks - oldTicks;

            if (oldTicks > 0 && tickDelta > 0) {
                IGTTicks += tickDelta;
            }

            // IGT doesn't start until cutscene is playing in the opening scene of the respective categories
            if ((activeScene == NormalStartScene || (activeScene == DlcStartScene && mode == 2)) && inputMode == 3) {
                IGTTicks = 0L;
            }

            return TimeSpan.FromTicks(IGTTicks);
        };
        vars.GameTime = GameTime;
    #endregion

    #region split
        Func<bool> CheckAbilitySplits = () =>
        {
            for (int index = 0; index < unlockableAbilities.Count; index++) {
                // completed abilities are skipped first so that their memory is not read every cycle
                string key;
                if (!abilityKeys.TryGetValue(index, out key)) {
                    key = "ability__" + index;
                    abilityKeys[index] = key;
                }
                IntPtr ability = unlockableAbilities[index];
                if (!CompletedSplits.Contains(key) && ability != IntPtr.Zero && ReadBool(ability + AbilityEnabledOffset) && CheckSplit(key)) {
                    return true;
                }
            }
            return isClairvoyanceUnlocked && CheckSplit("clairvoyance");
        };

        Func<bool> CheckCollectibleSplits = () =>
        {
            for (int i = 0; i < lootTypes.Count; i++) {
                int lootType = lootTypes[i];
                string lootKey;
                if (!lootKeys.TryGetValue(lootType, out lootKey)) {
                    lootKey = "loot__" + lootType;
                    lootKeys[lootType] = lootKey;
                }
                if (CheckSplit(lootKey)) return true;
            }

            if (GetSetting("amulet_holder") && amuletCapacity > prevAmuletCapacity && prevAmuletCapacity >= 3) {
                if (CompletedSplits.Add("amulet_holder__" + amuletCapacity)) {
                    Log("Completed: amulet_holder (" + amuletCapacity + ")");
                    return true;
                }
            }

            if (GetSetting("amulets")) {
                for (int i = 0; i < availableAmulets.Count; i++) {
                    int stoneId = availableAmulets[i];
                    string amuletKey;
                    if (!amuletKeys.TryGetValue(stoneId, out amuletKey)) {
                        amuletKey = "amulet__" + stoneId;
                        amuletKeys[stoneId] = amuletKey;
                    }
                    if (CheckSplit(amuletKey)) return true;
                }
            }

            if (GetSetting("divine_trials") && prevChallengeState != 8 && challengeState == 8) return true;

            // the inventory is only compared on cycles where it was actually refreshed
            if (inventoryRead) {
                foreach (KeyValuePair<int, int> kvp in inventory) {
                    int oldAmount;
                    if (!prevInventory.TryGetValue(kvp.Key, out oldAmount)) oldAmount = 0;

                    if (kvp.Value > oldAmount) {
                        string keyStr = kvp.Key.ToString();
                        if (HasSetting(keyStr) && GetSetting(keyStr)) {
                            Log("Item gained: " + keyStr + " (" + oldAmount + " -> " + kvp.Value + ")");
                            return true;
                        }
                    }
                }
            }

            return false;
        };

        Func<bool> CheckQuestSplits = () =>
        {
            if (prevShortLevel != shortLevel && CheckSplit("inlevel_" + shortLevel)) return true;
            return level == prevLevel && CheckSplit(levelActionKey);
        };

        Func<bool> CheckBossSplits = () =>
        {
            bool bothDead = boss1Health <= 0 && boss2Health <= 0;
            bool oneWasAlive = prevBoss1Health > 0 || prevBoss2Health > 0;
            bool playerAlive = playerAction != 65 && !prevIsPaused;

            if (bothDead && oneWasAlive && playerAlive && CheckSplit(bossKey)) return true;

            return prevPlayerAction != playerAction && CheckSplit(GetKey(playerActionKeys, "player_action__", prevPlayerAction));
        };

        Func<bool> Split = () =>
        {
            if (activeScene == MainMenuScene) return false;

            if (mode != 3) {
                if (GetSetting("abilites") && CheckAbilitySplits()) return true;
                if (GetSetting("collectibles") && CheckCollectibleSplits()) return true;
                if (GetSetting("quest") && CheckQuestSplits()) return true;
                if (GetSetting("boss") && CheckBossSplits()) return true;
            }

            // Divine Trials (IL mode)
            if (mode == 3 && challengeState == 8) {
                mode = 0;
                return true;
            }

            return false;
        };
        vars.Split = Split;
    #endregion

    // Force garbage collection now so that it doesn't cause a lag spike after the run starts
    GC.Collect();

    print("pop_tlc.asl " + DateTime.Now.ToString());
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
    return vars.Update();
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
