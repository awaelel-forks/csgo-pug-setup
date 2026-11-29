/**
 * CrossStrike compatibility.
 *
 * CrossStrike links this CS:GO server with a CS2 server: every player on the other server is represented here by a
 * proxy bot whose team follows that player, and the round master's match flow (warmup, restarts, rounds, halftime)
 * is followed by the other server. Run pugsetup only on the CS:GO server when it is the round master.
 *
 * With compatibility on:
 * - Proxy bots on a team count as players, always ready (their players cannot use the ready command here).
 * - The map type is forced to the current map: the other server does not follow a map change.
 * - Knife rounds are disabled: the knife config is not synced and a side swap of single players is not followed.
 * - Pausing is disabled: a pause is not synced to the other server.
 * - No proxy bot is ever moved to another team by this plugin.
 */

#define CROSSSTRIKE_CVAR "crossstrike_host"

ConVar g_CrossStrikeCompatCvar;

void CrossStrike_Init() {
  g_CrossStrikeCompatCvar = CreateConVar(
      "sm_pugsetup_crossstrike_compat", "1",
      "CrossStrike compatibility: 0 = off, 1 = on when the CrossStrike plugin is loaded, 2 = always on.", _,
      true, 0.0, true, 2.0);
}

bool CrossStrikeCompat() {
  int mode = g_CrossStrikeCompatCvar.IntValue;
  if (mode == 0) {
    return false;
  }
  return mode == 2 || FindConVar(CROSSSTRIKE_CVAR) != null;
}

/** A bot standing in for a player on the other server (CrossStrike kicks every bot that is not a proxy). */
bool IsCrossStrikeProxy(int client) {
  return CrossStrikeCompat() && IsValidClient(client) && IsClientInGame(client) && IsFakeClient(client) &&
         !IsClientSourceTV(client) && !IsClientReplay(client);
}

/** Proxies on T or CT; they are counted as ready players. */
int CountCrossStrikeProxies() {
  if (!CrossStrikeCompat()) {
    return 0;
  }
  int count = 0;
  for (int i = 1; i <= MaxClients; i++) {
    if (IsCrossStrikeProxy(i)) {
      int team = GetClientTeam(i);
      if (team == CS_TEAM_T || team == CS_TEAM_CT) {
        count++;
      }
    }
  }
  return count;
}

/** Turns off the setup options the other server cannot follow. Called when the setup is finished. */
void CrossStrike_EnforceSetup() {
  if (!CrossStrikeCompat()) {
    return;
  }
  if (g_MapType != MapType_Current) {
    g_MapType = MapType_Current;
    PugSetup_MessageToAll("%t", "CrossStrikeCurrentMap");
    LogMessage("CrossStrike: map type forced to the current map");
  }
  if (g_DoKnifeRound) {
    g_DoKnifeRound = false;
    PugSetup_MessageToAll("%t", "CrossStrikeNoKnife");
    LogMessage("CrossStrike: knife round disabled");
  }
}
