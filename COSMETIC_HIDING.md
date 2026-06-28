# Cosmetic Hiding in PropHunt Neu

This document explains how PropHunt Neu handles player cosmetics (hats, misc items, etc.) for the prop team.

## Overview

PropHunt Neu automatically hides cosmetics for players on the **prop team** to maintain the disguise illusion. When disguised as props, players should look like the actual prop, not a player wearing a hat shaped like a prop.

## Implementation Method

The plugin uses **TF2Items** to prevent cosmetic items from being created, rather than hiding them after creation. This is more efficient than the alternative `SDKHook_SetTransmit` approach.

### Code Location

The implementation is in the `TF2Items_OnGiveNamedItem` forward:

**File:** [addons/sourcemod/scripting/prophunt.sp:426-447](addons/sourcemod/scripting/prophunt.sp#L426-L447)

```sourcepawn
public Action TF2Items_OnGiveNamedItem(int client, char[] classname, int itemDefIndex, Handle &item)
{
	if (!g_IsEnabled)
		return Plugin_Continue;

	if (TF2_GetClientTeam(client) == TFTeam_Props)
	{
		// Make sure that all props except the last stay naked
		if (!PHPlayer(client).IsLastProp)
			return Plugin_Handled;

		// Remove all wearables too
		if (strncmp(classname, "tf_wearable", 11) == 0)
			return Plugin_Handled;

		// Lastly, remove power up canteens and spellbooks
		if (strcmp(classname, "tf_powerup_bottle") == 0 || strcmp(classname, "tf_weapon_spellbook") == 0)
			return Plugin_Handled;
	}

	return Plugin_Continue;
}
```

## How It Works

### 1. Event Trigger

When the server attempts to give items to a player (on spawn, class change, etc.), the `TF2Items_OnGiveNamedItem` forward fires.

### 2. Team Check

The plugin checks if the player is on the **prop team** (RED):
- `TF2_GetClientTeam(client) == TFTeam_Props`

### 3. Item Blocking

If the player is a prop, the plugin returns `Plugin_Handled` to prevent these items from being created:

#### Blocked Items:
- **All wearables** - Any item with classname starting with `tf_wearable` (includes hats, misc items, action items)
- **Powerup bottles** - `tf_powerup_bottle` (MvM canteens)
- **Spellbooks** - `tf_weapon_spellbook` (Halloween spellbooks)

#### Allowed Items (for regular props):
- Nothing - regular props are completely naked

### 4. Last Prop Exception

The **last surviving prop** keeps their wearables visible:

```sourcepawn
if (!PHPlayer(client).IsLastProp)
	return Plugin_Handled;
```

This creates a risk/reward dynamic:
- **Risk:** The last prop is more visible to hunters due to cosmetics
- **Reward:** They know they're the last prop and can play more strategically

After the `IsLastProp` check, wearables are still blocked, so the last prop also remains naked.

## Items Post-Creation Handling

For the **last prop** specifically, items that DO get created have their alpha set to 0 (invisible):

**File:** [addons/sourcemod/scripting/prophunt.sp:467-468](addons/sourcemod/scripting/prophunt.sp#L467-L468)

```sourcepawn
// Hide the last prop's items
if (PHPlayer(client).IsLastProp)
	SetItemAlpha(entity, 0);
```

This makes weapons invisible when held by the last prop.

## Comparison with Alternative Approach

The sample hat removal plugin you found uses a different method:

### Alternative: SDKHook_SetTransmit Method

**How it works:**
1. Items are created normally
2. `SDKHook_SetTransmit` hook intercepts transmission to clients
3. Returns `Plugin_Handled` to prevent client from seeing the item

**Advantages:**
- Can toggle visibility per-client (some clients see hats, others don't)
- Can implement player preference toggles (`sm_togglehat`)
- Items still exist server-side

**Disadvantages:**
- Less efficient (items created but hidden)
- More complex state management
- Items still consume server resources

### PropHunt's Approach: TF2Items Blocking

**How it works:**
1. Intercept item creation with `TF2Items_OnGiveNamedItem`
2. Return `Plugin_Handled` to prevent creation
3. Items never exist on server

**Advantages:**
- More efficient (items never created)
- Simpler implementation
- Fewer resources used
- Guaranteed consistency (all clients see the same thing)

**Disadvantages:**
- Cannot toggle per-client
- All-or-nothing approach

## Edge Cases

### Props That Keep Weapons

Regular props keep their weapons but cannot see them:
- Weapons are hidden using alpha transparency (`SetItemAlpha(entity, 0)`)
- This allows props to still deal damage/taunt while remaining invisible

### Class-Specific Items

Some items are not cosmetics but are still blocked:
- **Engineer buildings** - Prevented through separate logic
- **Spy watches** - Not blocked (needed for gameplay)
- **Medic mediguns** - Not blocked (needed if prop is last prop)

## Configuration

Currently, there are **no ConVars** to control cosmetic hiding behavior. It is hardcoded for consistency.

### Possible Future Enhancements

If you wanted to make cosmetic hiding configurable:

1. **Add ConVar:**
   ```sourcepawn
   ConVar ph_hide_cosmetics;
   ph_hide_cosmetics = CreateConVar("ph_hide_cosmetics", "1", "Hide cosmetics for props (0=show, 1=hide)");
   ```

2. **Check in forward:**
   ```sourcepawn
   if (ph_hide_cosmetics.BoolValue && strncmp(classname, "tf_wearable", 11) == 0)
       return Plugin_Handled;
   ```

3. **Implement per-player toggles:**
   Would require switching to the `SDKHook_SetTransmit` method like the sample plugin.

## Related Code Sections

### Player State
- **Last Prop Detection:** [prophunt.sp](addons/sourcemod/scripting/prophunt.sp) - `PHPlayer(client).IsLastProp` property
- **Player Methodmap:** [prophunt/methodmaps.sp](addons/sourcemod/scripting/prophunt/methodmaps.sp) - `PHPlayer` class

### Item Management
- **Item Blocking:** [prophunt.sp:426-447](addons/sourcemod/scripting/prophunt.sp#L426-L447)
- **Item Alpha Setting:** [prophunt.sp:467-468](addons/sourcemod/scripting/prophunt.sp#L467-L468)

## Technical Details

### TF2Items Extension

The `TF2Items` extension provides the forward:
```sourcepawn
forward Action TF2Items_OnGiveNamedItem(int client, char[] classname, int itemDefIndex, Handle &item);
```

**Return Values:**
- `Plugin_Continue` - Allow item creation (default)
- `Plugin_Handled` - Block item creation
- `Plugin_Changed` - Modify item attributes (using Handle parameter)

### Wearable Classnames

Common wearable classnames that get blocked:
- `tf_wearable` - Standard cosmetics
- `tf_wearable_demoshield` - Demoman shields
- `tf_wearable_razorback` - Sniper razorback
- `tf_wearable_robot_arm` - Gunslinger

All are caught by the prefix match: `strncmp(classname, "tf_wearable", 11) == 0`

## Summary

PropHunt Neu hides cosmetics for props by:
1. **Intercepting item creation** via `TF2Items_OnGiveNamedItem`
2. **Blocking wearables** for all props (including last prop)
3. **Hiding weapons** for last prop via alpha transparency
4. **Maintaining performance** by preventing item creation rather than hiding after creation

This approach ensures props look like actual props, maintaining the core disguise mechanic of the game mode.
