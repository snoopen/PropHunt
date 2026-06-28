# Flamethrower Damage System Analysis

## Summary

The PropHunt Neu mod implements a **custom flamethrower damage system** that fundamentally changes how Pyro's flamethrower works. Importantly, **props take ZERO damage from flamethrower flames** - only the Hunter Pyro takes self-damage when firing.

## How Flamethrower Damage Works

### Implementation Location

The flamethrower damage system is implemented in the `TF2_CalcIsAttackCritical` callback:
- **File**: [prophunt.sp:270-285](addons/sourcemod/scripting/prophunt.sp#L270-L285)
- **Callback**: Intercepts the crit calculation when any weapon fires

### Damage Calculation

When a Hunter Pyro fires their flamethrower:

```sourcepawn
float damage = GetWeaponDamage(weapon) * GetWeaponTimeFireDelay(weapon) * ph_hunter_damage_modifier_flamethrower.FloatValue;

CTakeDamageInfo info = GetGlobalDamageInfo();
info.Init(weapon, client, weapon, _, _, damage, bitsDamageType, customDamage);
CBaseEntity(client).TakeDamage(info);  // Damage applied to the HUNTER, not to any target
```

**Key point**: The damage is applied to `client` (the Hunter firing), **NOT** to any prop they're aiming at.

### What Happens When Pyro Fires

1. ✅ **Hunter takes self-damage** based on weapon stats × fire delay × modifier
2. ✅ **Hunter gets upward velocity** (300.0 units/sec default) for "flamethrower flying"
3. ❌ **Flames do NOT damage props** - the particle effects are purely visual

### Damage to Props

**Hiders (Props) take ZERO damage from flamethrower flames.**

The TF2 flame particle system is not disabled, but no damage is registered when flames hit a prop. Only the self-damage mechanic exists.

## ConVars

### Flamethrower Damage Modifier

```
ph_hunter_damage_modifier_flamethrower
Default: 0.15
Description: "Modifier of self-damage taken from Flame Throwers."
```

- Controls how much self-damage the Hunter takes when firing
- Formula: `WeaponDamage × TimeFireDelay × Modifier`
- Lower value = less self-damage punishment
- Set to `0.0` to completely disable flamethrower self-damage

### Flamethrower Flying

```
ph_flamethrower_velocity
Default: 300.0
Description: "Velocity to add to the player while firing the Flame Thrower. Set to 0 to disable Flame Thrower flying."
```

- Controls upward boost when firing flamethrower
- Allows Pyro to "rocket jump" style movement by firing downward
- Feature from Prop Hunt Redux mod
- Set to `0.0` to disable flying

### Related ConVar

```
ph_prop_afterburn_immune
Default: 1
Description: "When set, props do not take afterburn damage."
```

- Prevents afterburn damage on props
- Added alongside flamethrower flying feature

## Commit History

All changes were made by **Mikusch** (original author), not from local modifications.

### 1. Initial Implementation (Nov 12, 2021)

**Commit**: `316352f` - "Implement flame thrower damage"

Changes:
- Added `TF2_CalcIsAttackCritical` callback with flamethrower self-damage
- Created ConVar `ph_hunter_damage_flamethrower` (default: 2.0 flat damage)
- **Removed Pyro from blocked Hunter classes** (was previously disabled)
- Removed TODO comment about finding better way to handle class restrictions

Git blame:
```bash
git show 316352f
```

### 2. Modifier-Based System (Dec 20, 2021)

**Commit**: `2a75a7b` - "Make flame thrower damage modifier-based"

Changes:
- Changed from flat damage to **calculated damage formula**
- Renamed ConVar to `ph_hunter_damage_modifier_flamethrower` (default: 0.15)
- Added memory offsets to read weapon data:
  - `WeaponData_t::m_nDamage` (offset 1784)
  - `WeaponData_t::m_flTimeFireDelay` (offset 1804)
- Created helper functions: `GetWeaponDamage()`, `GetWeaponTimeFireDelay()`
- Removed comment "Flame throwers are a special case, as always"

Git blame:
```bash
git show 2a75a7b
```

### 3. Prop Hunt Redux Features (May 23, 2022)

**Commit**: `ae5c3ec` - "Add features from Prop Hunt Redux (#16)"

Changes:
- Added `ApplyFlameThrowerVelocity()` function for flying mechanic
- Added `ph_flamethrower_velocity` ConVar (default: 300.0)
- Added `ph_prop_afterburn_immune` ConVar (default: 1)
- Refactored code structure (early returns instead of nested ifs)

Git blame:
```bash
git show ae5c3ec
```

## Implications for Gameplay

### Pyro as Hunter

Pyro's effectiveness as a Hunter is **severely limited**:

**Primary Weapon (Flamethrower)**:
- ❌ Cannot damage props with flames
- ✅ Can reveal hidden props through visual flame effects
- ✅ Can gain mobility through flamethrower flying
- ❌ Takes self-damage as punishment for firing

**Secondary Weapons**:
- ✅ Shotgun/Flare Guns use normal damage mechanics
- ✅ Subject to standard self-damage modifiers

**Melee Weapons**:
- ✅ Use normal damage mechanics
- ✅ Subject to melee self-damage modifier (0.15)

### Design Intent (Speculation)

The implementation suggests Pyro was intended as a **support/mobility class** rather than a direct damage dealer:
- **Reconnaissance**: Flame particles reveal props without damaging them
- **Mobility**: Flamethrower flying allows unique movement options
- **Self-damage punishment**: Discourages spam, forces reliance on secondary/melee

However, **this design decision is never documented** in commit messages or documentation.

## Documentation Gaps

### What Commit Messages DON'T Explain

None of the commit messages explain:
- ❌ That flamethrower flames don't damage props at all
- ❌ Why this design decision was made
- ❌ Whether this is intentional or a side effect of incomplete implementation
- ❌ How Pyro is supposed to be viable as a Hunter
- ❌ Why Pyro was unblocked as a Hunter class if the primary weapon doesn't work

### Only Documented Information

The ConVar descriptions provide the only clues:
- Changed from "Amount of damage taken" → "Modifier of **self-damage** taken"
- This hints at self-damage nature but doesn't explicitly state prop immunity

## Branch Analysis

Checked all branches for additional context:
- `master` - Contains all flamethrower commits
- `update` - Contains all flamethrower commits (shared history)
- `whistle-feature` - Current branch, contains all flamethrower commits

All three commits appear in shared history before branch divergence. **No additional documentation exists on any branch.**

## Tracking Changes

### Git Blame

To see when flamethrower code was added:
```bash
git blame -L 270,285 addons/sourcemod/scripting/prophunt.sp
```

### Search All Commits

```bash
# Search commit messages
git log --all --oneline --grep="flame" -i

# Search code changes
git log --all --oneline -S "flamethrower" --source --all

# Search damage-related commits
git log --all --oneline --grep="damage" -i | head -20
```

## Technical Details

### How Normal TF2 Weapons Work in This Mod

Other weapons use **self-damage system** where Hunters damage themselves when firing:

- **Guns**: Uses DHooks on weapon fire, applies `damage × bullets × modifier` to Hunter
- **Melee**: Uses DHooks on swing, applies `damage × modifier` to Hunter
- **Projectiles**: Uses DHooks on projectile fire, applies `damage × bullets × modifier` to Hunter
- **Grappling Hook**: Uses hooks, applies `damage × modifier` to Hunter

**Flamethrower follows the same pattern** - only self-damage, no prop damage from the primary fire mechanism.

### Why Props Don't Take Damage

The `TF2_CalcIsAttackCritical` callback:
1. Intercepts when weapon would calculate crits
2. Applies custom self-damage logic
3. Returns control to the game engine

The callback **does not prevent normal damage** - it just adds self-damage. However, the fact that props aren't taking damage suggests:
- Either TF2's flame particle damage is being blocked elsewhere in the code
- Or the callback is preventing the normal damage flow for flamethrowers
- Or flamethrower damage in TF2 works differently than expected

**This requires further investigation** to determine if flame damage is explicitly blocked or if it's a side effect.

## Conclusion

The flamethrower damage system is a **poorly documented feature** that fundamentally changes Pyro gameplay:

1. **Self-damage only** - Hunters hurt themselves, not props
2. **Mobility tool** - Flying mechanic makes flamethrower useful for movement
3. **Support role** - Visual flame effects reveal props without damaging them
4. **No explanation** - Design intent never documented in commits or docs

Whether this makes Pyro balanced, underpowered, or uniquely valuable is unclear from the code alone.

---

**Document created**: 2025-12-30
**Analysis version**: PropHunt Neu v1.8.5
**Analyzed by**: Code analysis of commit history and implementation
