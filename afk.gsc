#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\gametypes\_hud_util;
#include zw\utility\utility;

/*
    AFK / Unreachable-Spot Anti-Cheat
    ---------------------------------------------------
    Downs a player after a sustained period with:
      - no meaningful position change
      - no velocity
      - no zombie contact (a real zombie actually landing a hit)

    This specifically targets players sitting in spots zombies can't
    reach to inflate round/score on the leaderboard, on top of catching
    plain AFK/macro botting. Camera angle and held buttons deliberately
    do NOT count as activity, since both can be faked for free with a
    controller rubber band.

    The "kill" is routed through the exact same finishPlayerDamageWrapper
    call zombies already use against players (see zombies.gsc,
    ZombieAttack()), so it goes through the normal last-stand/revive
    pipeline instead of us trying to reimplement it separately.

    Tunable via dvars, no recompile needed to adjust:
      scr_zm_afkwarntime       - seconds idle before on-screen warning (default 90)
      scr_zm_afkkilltime       - seconds idle before being downed (default 213 / 3:33)
      scr_zm_afkcheckinterval  - seconds between activity checks (default 5)
      scr_zm_afkmovethreshold  - units of movement that count as activity (default 100)
*/

init_afkAnticheat()
{
    SetDvarIfUninitialized("scr_zm_afkwarntime", 90);
    SetDvarIfUninitialized("scr_zm_afkkilltime", 213);
    SetDvarIfUninitialized("scr_zm_afkcheckinterval", 5);
    SetDvarIfUninitialized("scr_zm_afkmovethreshold", 100);

    level.afkWarnTime      = getDvarInt("scr_zm_afkwarntime");
    level.afkKillTime      = getDvarInt("scr_zm_afkkilltime");
    level.afkCheckInterval = getDvarInt("scr_zm_afkcheckinterval");
    level.afkMoveThreshold = getDvarInt("scr_zm_afkmovethreshold");

    level thread monitorAFK();
}

monitorAFK()
{
    level endon("game_over");

    while(1)
    {
        foreach(player in level.players)
        {
            if(isDefined(player) && !isDefined(player.afkWatchStarted) && !player isBot())
            {
                player.afkWatchStarted = true;
                player.lastOrigin = player.origin;
                player.afkGotContact = false;
                player thread watchForAFK();
            }
        }
        wait 1;
    }
}

watchForAFK()
{
    self endon("disconnect");

    idleTime = 0;
    warned = false;

    while(1)
    {
        wait level.afkCheckInterval;

        if(!isDefined(self))
            return;

        // Skip while dead/spectating or already downed waiting on revive -
        // that's not cheating, and shouldn't burn idle time.
        if(!isAlive(self) || self.isDown == 1)
        {
            self.lastOrigin = self.origin;
            self.afkGotContact = false;
            idleTime = 0;
            warned = false;
            continue;
        }

        moved   = Distance(self.origin, self.lastOrigin) > level.afkMoveThreshold;
        moving  = length(self getVelocity()) > 10;
        contact = self.afkGotContact;

        if(moved || moving || contact)
        {
            self.lastOrigin = self.origin;
            self.afkGotContact = false;
            idleTime = 0;
            warned = false;
            continue;
        }

        idleTime += level.afkCheckInterval;

        if(idleTime >= level.afkWarnTime && !warned)
        {
            warned = true;
            self iPrintLnBold("^3Move or fight within " + (level.afkKillTime - level.afkWarnTime) + "s or you'll go down!");
        }

        if(idleTime >= level.afkKillTime)
        {
            self iPrintLnBold("^1AFK / unreachable position detected");
            self thread maps\mp\gametypes\_damage::finishPlayerDamageWrapper( self, self, 99999, 0, "MOD_MELEE", "none", self.origin, (0,0,1), "none", 0, 0 );
            idleTime = 0;
            warned = false;
        }
    }
}

// Called from zombies.gsc ZombieAttack() whenever a zombie actually lands
// a hit on a player. Counts as activity and resets the idle timer - this
// is the part that specifically catches players sitting somewhere
// zombies physically cannot reach, even if they're faking movement or
// velocity to dodge the checks above.
onZombieContact()
{
    if(!isDefined(self))
        return;

    self.afkGotContact = true;
}
