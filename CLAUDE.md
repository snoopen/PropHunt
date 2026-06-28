# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

PropHunt Neu is a SourceMod plugin for Team Fortress 2 that implements the PropHunt game mode - a hide and seek variant where RED players (Props) disguise as map props while BLU players (Hunters) try to find and eliminate them. The plugin is written in SourcePawn, the scripting language for Source engine game servers.

## Build & Development Commands

### Compilation

The plugin uses GitHub Actions for automated builds, but you can compile locally:

```bash
# Compile the plugin (requires SourceMod compiler - spcomp)
cd addons/sourcemod/scripting
spcomp -v2 -E -i "include" -o "../plugins/prophunt.smx" prophunt.sp
```

The compiled plugin output will be `prophunt.smx` in the plugins directory.

### Dependencies

Before compiling, ensure these include files are in `addons/sourcemod/scripting/include/`:
- `tf2attributes.inc` - https://github.com/FlaminSarge/tf2attributes
- `tf2items.inc` - https://github.com/asherkin/TF2Items
- `tf2utils.inc` - https://github.com/nosoop/SM-TFUtils
- `tf_econ_data.inc` - https://github.com/nosoop/SM-TFEconData
- `morecolors.inc` - https://github.com/DoctorMcKay/sourcemod-plugins
- `StaticProps.inc` - https://github.com/sigsegv-mvm/StaticProps

The GitHub Actions workflow automatically downloads these during build.

### Version Updates

The plugin version is defined in [prophunt.sp:34](addons/sourcemod/scripting/prophunt.sp#L34):
```sourcepawn
#define PLUGIN_VERSION	"1.8.5"
```

Update this constant when making releases. The GitHub Actions workflow extracts this version for release tagging.

## Code Architecture

### Main Plugin Structure

The plugin uses a modular architecture with functionality split across multiple files:

- **[prophunt.sp](addons/sourcemod/scripting/prophunt.sp)** - Main plugin file containing core initialization, plugin lifecycle, and player/prop interaction logic
- **[methodmaps.sp](addons/sourcemod/scripting/prophunt/methodmaps.sp)** - `PHPlayer` methodmap providing OOP-style access to per-player state
- **[structs.sp](addons/sourcemod/scripting/prophunt/structs.sp)** - Data structures (`MapConfig`, `PropConfig`) for configuration management
- **[console.sp](addons/sourcemod/scripting/prophunt/console.sp)** - Console commands and admin commands
- **[convars.sp](addons/sourcemod/scripting/prophunt/convars.sp)** - ConVar (server variable) definitions and handlers
- **[dhooks.sp](addons/sourcemod/scripting/prophunt/dhooks.sp)** - DHooks detours/hooks for modifying game engine functions
- **[sdkcalls.sp](addons/sourcemod/scripting/prophunt/sdkcalls.sp)** - SDK calls for invoking game engine functions
- **[sdkhooks.sp](addons/sourcemod/scripting/prophunt/sdkhooks.sp)** - SDKHooks hooks for entity events
- **[events.sp](addons/sourcemod/scripting/prophunt/events.sp)** - Game event handlers
- **[forwards.sp](addons/sourcemod/scripting/prophunt/forwards.sp)** - Forward declarations for plugin API
- **[helpers.sp](addons/sourcemod/scripting/prophunt/helpers.sp)** - Utility functions and helper code
- **[offsets.sp](addons/sourcemod/scripting/prophunt/offsets.sp)** - Memory offsets for accessing game data

### Team Assignment

The plugin uses a constant team mapping defined in [prophunt.sp:57-58](addons/sourcemod/scripting/prophunt.sp#L57-L58):
```sourcepawn
const TFTeam TFTeam_Props = TFTeam_Red;    // Props are RED team
const TFTeam TFTeam_Hunters = TFTeam_Blue; // Hunters are BLU team
```

All team-related logic should use these constants rather than hardcoding team values.

### Prop Selection System

Props are selected through two search mechanisms:

1. **Entity Props** ([prophunt.sp:586-625](addons/sourcemod/scripting/prophunt.sp#L586-L625)) - Props that are actual entities in the map (dynamic props, physics props)
2. **Static Props** ([prophunt.sp:627-678](addons/sourcemod/scripting/prophunt.sp#L627-L678)) - Compiled map geometry accessed via the StaticProps extension

The selection flow:
- Player aims at prop and presses attack (+attack button)
- `SearchForProps()` tries entity search first, then static prop search
- Validates prop against size limits (`ph_prop_min_size`, `ph_prop_max_size`)
- Checks prop against blacklist/whitelist from configuration
- Calls `SetCustomModel()` to apply the prop disguise

### Player State Management

Player state is managed through the `PHPlayer` methodmap which wraps static arrays. Key properties:

- `PropType` - Type of prop (None, Static, or Entity)
- `PropIndex` - Index reference to the prop
- `PropLockEnabled` - Whether player has locked their prop rotation
- `InForcedTauntCam` - Whether player is in third-person view
- `IsLastProp` - Whether this is the last remaining prop

Access player state via: `PHPlayer(client).PropertyName`

### Gamedata and Memory Offsets

The plugin relies heavily on gamedata ([addons/sourcemod/gamedata/prophunt.txt](addons/sourcemod/gamedata/prophunt.txt)) for:

- **Signatures** - Byte patterns to locate game functions
- **Offsets** - Virtual table offsets for hooking functions
- **Keys** - Memory offset keys for data access

When TF2 updates, gamedata may need updating. Recent commits show this pattern:
- d19925a - Update offsets for TF2 version 9738181 (2025-05-12)
- 0300923 - Gamedata update for server version 9704567
- 60af320 - Fix gamedata for server version 9543365

If the plugin breaks after a TF2 update, check gamedata signatures and offsets first.

### Configuration System

Two configuration layers:

1. **Global Prop Config** ([addons/sourcemod/configs/prophunt/props.cfg](addons/sourcemod/configs/prophunt/props.cfg))
   - Central KeyValues file defining prop behaviors
   - Supports regex matching for bulk prop configuration
   - Can blacklist props or configure offsets/rotations
   - Loaded once at plugin start via `ReadPropConfig()`

2. **Map-Specific Configs** (optional)
   - Path: `configs/prophunt/maps/<mapname>.cfg`
   - Provides whitelist/blacklist overrides per map
   - Loaded on map start via `ReadMapConfig()`

### Damage System

The plugin implements a self-damage system for Hunters to prevent spam ([prophunt.sp:284-305](addons/sourcemod/scripting/prophunt.sp#L284-L305)):

- When Hunters fire weapons, they take self-damage
- Damage is calculated dynamically based on weapon type
- Different modifiers apply:
  - `ph_hunter_damage_modifier_gun` - Hitscan weapons
  - `ph_hunter_damage_modifier_melee` - Melee weapons
  - `ph_hunter_damage_modifier_flamethrower` - Flamethrowers
  - `ph_hunter_damage_modifier_projectile` - Projectiles
  - `ph_hunter_damage_modifier_grapplinghook` - Grappling hook

This is controlled through DHooks detours on weapon fire functions.

### Custom Model System

Props disguise using TF2's custom model system:
- `SetCustomModel()` applies the prop model to player
- `ClearCustomModel()` removes the disguise
- Models can have custom offsets and rotations from prop config
- Player health scales with prop size
- Prop lock (IN_ATTACK2) freezes player position and rotation

### Forward API

The plugin provides a forward API for other plugins ([include/prophunt.inc](addons/sourcemod/scripting/include/prophunt.inc)):

- `PropHunt_OnPlayerDisguised(client, model)` - Called when player selects a prop
- `PropHunt_OnPlayerTaunt(client, sound, maxlength)` - Called when player taunts

Extension plugins can hook these forwards to add custom functionality.

## Common Development Patterns

### Adding New ConVars

1. Declare the ConVar handle in the globals section of [prophunt.sp](addons/sourcemod/scripting/prophunt.sp)
2. Create the ConVar in `ConVars_Init()` in [convars.sp](addons/sourcemod/scripting/prophunt/convars.sp)
3. Add change callbacks if needed

### Adding New DHooks

1. Add signature/offset to [gamedata/prophunt.txt](addons/sourcemod/gamedata/prophunt.txt)
2. Create DHook in `DHooks_Init()` in [dhooks.sp](addons/sourcemod/scripting/prophunt/dhooks.sp)
3. Implement callback functions with naming pattern `DHookCallback_FunctionName_Pre/Post`

### Modifying Prop Selection Logic

Prop selection validation occurs in these functions:
- `DoModelNameChecks()` - Validates prop name (blacklist, duplicates)
- `DoModelSizeChecks()` - Validates prop size constraints
- `SearchForEntityProps()` / `SearchForStaticProps()` - Prop search logic

## Important Notes

- **SourcePawn Language**: Code is written in SourcePawn (`.sp` files), not C/C++
- **Team Convention**: Always use `TFTeam_Props` and `TFTeam_Hunters` constants, never hardcode RED/BLU
- **Gamedata Fragility**: The plugin breaks when TF2 updates if signatures/offsets become invalid
- **Static Props**: The StaticProps extension is critical - static props are baked into map BSP files and require special access
- **Arena Mode**: The plugin is designed for TF2's arena game mode and modifies arena behavior
- **Client Kicks**: The plugin kicks clients who attempt to cheat by changing `r_staticpropinfo` ConVar

## Repository Context

- Main branch: `master`
- Latest version: 1.8.5 (as of PLUGIN_VERSION constant)
- License: GPLv3
- Plugin requires SourceMod 1.12+
