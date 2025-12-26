/*
 * Copyright (C) 2021  Mikusch
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#pragma semicolon 1
#pragma newdecls required

// Whistle timer globals
Handle g_WhistleTimer;

void Whistle_Init()
{
	ph_whistle_enable = CreateConVar("ph_whistle_enable", "1", "Enable periodic whistle/taunt sounds from props", _, true, 0.0, true, 1.0);
	ph_whistle_interval = CreateConVar("ph_whistle_interval", "30.0", "Initial interval in seconds between forced prop whistles", _, true, 5.0, true, 300.0);
	ph_whistle_interval_decrease = CreateConVar("ph_whistle_interval_decrease", "5.0", "Amount to decrease whistle interval by each time", _, true, 0.0, true, 60.0);
	ph_whistle_interval_min = CreateConVar("ph_whistle_interval_min", "10.0", "Minimum whistle interval in seconds", _, true, 5.0, true, 300.0);
}

void StartWhistleTimer()
{
	StopWhistleTimer();

	if (!ph_whistle_enable.BoolValue)
		return;

	float interval = ph_whistle_interval.FloatValue;
	g_WhistleTimer = CreateTimer(interval, Timer_ForceWhistle, _, TIMER_FLAG_NO_MAPCHANGE);
}

void StopWhistleTimer()
{
	delete g_WhistleTimer;
}

static Action Timer_ForceWhistle(Handle timer)
{
	if (timer != g_WhistleTimer)
		return Plugin_Stop;

	// Force all living props to taunt
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientInGame(client))
			continue;

		if (TF2_GetClientTeam(client) != TFTeam_Props)
			continue;

		if (!IsPlayerAlive(client))
			continue;

		// Play a random taunt sound for this prop
		PlayRandomTauntSound(client);
	}

	// Calculate next interval (decreasing over time)
	float currentInterval = ph_whistle_interval.FloatValue;
	float decrease = ph_whistle_interval_decrease.FloatValue;
	float minInterval = ph_whistle_interval_min.FloatValue;

	float nextInterval = currentInterval - decrease;
	if (nextInterval < minInterval)
		nextInterval = minInterval;

	// Temporarily update the interval for next timer
	ph_whistle_interval.SetFloat(nextInterval);

	// Restart timer with new interval
	g_WhistleTimer = CreateTimer(nextInterval, Timer_ForceWhistle, _, TIMER_FLAG_NO_MAPCHANGE);

	return Plugin_Stop;
}

static void PlayRandomTauntSound(int client)
{
	// Pick a random sound from the default taunt sounds array
	int soundIndex = GetRandomInt(0, sizeof(g_DefaultTauntSounds) - 1);
	char soundName[PLATFORM_MAX_PATH];
	strcopy(soundName, sizeof(soundName), g_DefaultTauntSounds[soundIndex]);

	// Call the forward to allow other plugins to modify the sound
	Forwards_OnTaunt(client, soundName, sizeof(soundName));

	// Emit the sound from the player's position (custom MP3 file)
	EmitSoundToAll(soundName, client, SNDCHAN_STATIC, 85);
}
