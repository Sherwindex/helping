#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\gametypes\_hud_util;
#include zw\utility\utility;
/* Zombietypes  Note: not all bosses work on each map  normal dog crawler heroes (not spawnable normally, considered as normal) mangler keeper fat parasite brutus mech george dragon shadowman samantha giant (only on deathmarch maps) titan (only on deathmarch maps) hitler witch avogadro thief screecher  Buttons  "+scores" "togglemenu" "+stance" (Change Stance) "+movedown" (Hold Crouch) "togglecrouch" "+prone" (Hold Prone) "toggleprone" "+gostand" (Stand/Jump) "+right" (Turn Right) "+left" (Turn Left) "+strafe" (Hold Strafe) "+back" "+forward" "+moveright" "+moveleft" "+lookdown" "+lookup" "+mlook" (Mouse Look) "+actionslot 1" "+actionslot 2" "+actionslot 1" "+actionslot 4" "centerview" "+activate" "+attack" "+reload" "+melee" "weapnext" "+smoke" "+frag" "+speed_throw" (Hold Aim Down the Sight) "+toggleads_throw" (Aim Down the Sight) "+holdbreath" "+sprint" "+breath_sprint" "chatmodepublic" "chatmodeteam" "+talk" "+ads"  Spoiler: godmode  Spoiler: unlimited ammo  Spoiler: hide  Spoiler: doheart  Spoiler: all perks  Spoiler: master (not sure if it works)  Spoiler: max rank (not sure if works)  Spoiler: Button Detection  Spoiler: stat functions  Spoiler: button binds  Spoiler: Infinite Ammo   if(self sprintbuttonpressed()) self iprintln("SPRINT"); if(self inventorybuttonpressed()) self iprintln("INVENTORY"); if(self secondaryoffhandbuttonpressed()) self iprintln("SECONDARY OFFHAND"); if(self fragbuttonpressed()) self iprintln("FRAG"); if(self stancebuttonpressed()) self iprintln("STANCE"); if(self jumpbuttonpressed()) self iprintln("JUMP"); if(self meleebuttonpressed()) self iprintln("MELEE"); if(self throwbuttonpressed()) self iprintln("THROW"); if(self adsbuttonpressed()) self iprintln("ADS"); if(self actionslotfourbuttonpressed()) self iprintln("ACTION SLOT FOUR"); if(self actionslotthreebuttonpressed()) self iprintln("ACTION SLOT THREE"); if(self actionslottwobuttonpressed()) self iprintln("ACTION SLOT TWO"); if(self actionslotonebuttonpressed()) self iprintln("ACTION SLOT ONE"); if(self attackbuttonpressed()) self iprintln("ATTACK"); if(self changeseatbuttonpressed()) self iprintln("CHANGE SEAT"); if(self usebuttonpressed()) self iprintln("USE");  */
/* setanim 8. knife 9. stab 10. disable 11. return weapon 12. reload  */
Init() {
    level.version = "3.0.2";
    level.api = "https:/" + getSlash() + "stats.zw3.eu";
    thread zw\settings::Init();
    thread onPlayerConnect();
    thread setupGame();
    thread monitorMenus();
    thread setBossRounds();
    thread zw\bosses\boss::initBossHUD();
    thread zw\utility\powerups::setupPowerups();
    thread zw\weather::Init();
    thread zw\utility\equipment::Init();
    thread zw\utility\quests::Init();
    thread zw\utility\rank::initRank();
    thread onPlayerSizeChange();
    thread eventuallyRestart();
    thread playTempShadows();
    thread init_distance_cache();
    thread zw\bots::monitorBots();
    thread setDeathAnimation();
    thread setPauseMapDisplayName();
}

getSlash() {
    return "/";
}

onPlayerConnect() {
    level endon("game_over");
    level.shadowman_spawned = false;
    while(true) {
        level waittill("connected", player);
        zw\bots::monitorBotDisconnecting(player);
        thread onConnect(player);
    }

}

onConnect(firstPlayer) {
    firstPlayer thread zw\player::setupPlayer();
    level notify("playersize_changed");
    if(level.paused && level.players.size >= 2) {
        level.paused = false;
        foreach(player in level.players) {
            player playLocalSound("flag_spawned");
        }

    }

    if(!level.shadowman_spawned) firstPlayer thread maySpawnShadowman();
}

eventuallyRestart() {
    prev = 0;
    while(true) {
        wait 1.5;
        if(level.players.size > 0) {
            prev = 1;
            continue;
        }

        if(prev != 0) {
            map(level.currentMap, false);
        }

    }

}

onPlayerSizeChange() {
    level endon("game_over");
    wait .5;
    while(true) {
        level waittill("playersize_changed");
        waitFrame();
        zw\utility\hud::destroyAll(level.scoreLine);
        level.scoreLine = [];
        if(level.players.size > 1) continue;
        foreach(player in level.players) {
            level.scoreLine[level.scoreLine.size] = level createGlobalImage("line_horizontal", "LEFT", "BOTTOM", -460, -115-(level.scoreLine.size*30), 150,2,.75);
            level.scoreLine[level.scoreLine.size-1].color = (1,0,0);
            level.scoreLine[level.scoreLine.size-1].sort = -3;
        }

    }

}

maySpawnShadowman() {
    self endon("disconnect");
    wait 1;
    if(level.bosses["shadowman"] && level.players.size > 0) {
        level.shadowman_spawned = true;
        thread zw\bosses\shadowman::spawnPseudoShadowman();
        wait 12;
    }

    self.waitWithQuote = false;
}

getShadowCounter() {
    if(level.players.size == 1) return 4;
    else if(level.players.size == 2) return 3;
    else if(level.players.size == 3) return 2;
    else return 1;
}

playTempShadows() {
    level endon("game_over");
    wait 15;
    while(true) {
        counter = 0;
        wait 1;
        foreach(shadow in level.shadows) {
            if(counter > getShadowCounter()) break;
            if(cointoss()) continue;
            if(level.players.size == 0) continue;
            foreach(player in level.players) {
                if(Distance(player.origin, shadow.origin) < 600) {
                    if(!shadow.active) {
                        thread playShadow(shadow);
                        counter++;
                    }

                }

            }

        }

    }

}

playShadow(shadow) {
    level endon("game_over");
    shadow.active = true;
    fx = playLoopedFX(level.redfog_1,6,shadow.origin+(0,0,-10));
    wait 3;
    while(true) {
        wait 1;
        close = false;
        foreach(player in level.players) {
            if(distance(player.origin, shadow.origin) < 300) {
                close = true;
                break;
            }

        }

        if(!close) {
            fx delete();
            shadow.active = false;
            return;
        }

    }

}

updatePlayerPositions() {
    level endon("game_over");
    while(true) {
        wait 1;
        counter = 0;
        foreach(player in level.players) {
            if(!isDefined(player.oldOrigin)) player.oldOrigin = player.origin;
            if(Distance(player.oldOrigin, player.origin) > 100) {
                player.oldOrigin = player.origin;
                wait 3;
            }

        }

    }

}

playAmbience() {
    wait 18;
    world = spawn("script_model",level.spawns_humans[0].origin);
    world setModel("tag_origin");
}

setupGame() {
    level.gameStatus = "prematch";
    level.round = getDvarInt("round");
    level.uploadStats = true;
    level.zombie_current_amount = 0;
    level.zombie_max_amount = 10;
    level.zombie_amount = level.zombie_max_amount;
    level.zombie_elite_max_amount = 0;
    level.powerup_max_amount = 0;
    level.drop_timeout = 32;
    level.boxCost = 950;
    level.money_spend = 0;
    level.normal_zombie_spawn = true;
    level.paused = false;
    level.isBossRound = false;
    level.min_horde_round = 8;
    level.zombies_attracted = undefined;
    level.blockWeaponDrops = true;
    level.soulboxActive = false;
    level.leroy = undefined;
    level.current_high_bones = 0;
    level.max_high_bones = 4;
    level.isBossFight = false;
    level.earnMoney = true;
    level.characterSelectionInProcess = false;
    level.tempDebugText = false;
    level.inAether = false;
    level.exfiltrated = false;
    level.jets = [];
    level.scoreLine = [];
    level.currentRockets = [];
    if(level.currentMap == "mp_cod5_prototype") level.zombieRaiseHeight = 25;
    else level.zombieRaiseHeight = 40;
    if(level.currentMap == "mp_sumpf_sh") level.maxZombies = 13;
    else level.maxZombies = 24;
    thread playAmbience();
    thread updatePlayerPositions();
    thread killChickens();
    thread destroyGlass();
    thread zw\aether::monitorAetherWorld();
    if(getDvarInt("ui_zombiecounter") == 1) thread zw\utility\hud::createZombieCounter();
    while(level.gameStatus == "prematch") {
        if(isDefined(level.players) && level.players.size > 0) {
            if(!isDefined(level.spawns_heli[0])) level.gameStatus = "intermission";
            else {
                foreach(player in level.players) {
                    if(isdefined(player.isSpawning) && !player.isSpawning) {
                        level.gameStatus = "intermission";
                    }

                }

            }

        }

        wait 1;
    }

    level.seconds = 0;
    level.minutes = 0;
    level.hours = 0;
    waitFrame();
    success = loadSaveGame();
    level thread clock();
    if(!success) {
        signalSetSessionToken();
    }

    level.gameStatus = "game";
    while(level.missionMap && getDvar("zombiemode") != "Classic") {
        wait 1;
    }

    while(level.gameStatus != "end") {
        if(level.isChopperIntro) time = 20;
        else if(level.spawns_heli.size > 0) time = 9;
        else time = 7;
        thread zw\utility\hud::createRoundIcon(time);
        wait time;
        while(level.players.size == 0) {
            wait 1;
        }

        level.round++;
        foreach(player in level.players) {
            player.rounds++;
        }

        level.zombie_health = calculateZombieHealth();
        bossRound = isBossRound();
        setZombieAmount(bossRound);
        setEliteZombieAmount();
        zw\bosses\boss::manageBossZombies();
        setPowerupAmount();
        playNewRoundSound(bossRound);
        if(level.gameStatus != "end") level notify("new_round");
        thread endRoundOnBoring();
        if(level.round > 1) thread saveGame();
        spawnZombies(bossRound);
        while(level.zombie_amount > 0 || level.zombie_current_amount > 0) wait .5;
        level notify("end_round");
        level.zombies = remove_undefined_from_array(level.zombies);
        level.zombie_amount = 0;
        level.zombie_current_amount = 0;
        wait .1;
        foreach(player in level.players) player playLocalSound("mp_killstreak_ac130");
    }

    map(level.currentMap, false);
}

calculateZombieHealth() {
    health = level.initial_zombie_health;
    loopBuff = 10;
    if(level.round <= 10) loopBuff = level.round;
    for(i = 0;
    i < loopBuff;
    i++) {
        health += 100;
    }

    if(level.round > 10) {
        counter = 0;
        for(i = 11;
        i < level.round;
        i++) {
            health = int(health * 1.1);
            counter++;
            if(counter == 20) {
                waitFrame();
                counter = 0;
            }

        }

    }

    return health;
}

endRoundOnBoring() {
    level endon("end_round");
    level endon("endBoringRound");
    if(level.round < 4) return;
    while(true) {
        wait 1;
        if(level.zombie_amount <= 5 && level.zombie_current_amount <= 5) {
            for(i = 0;
            i < 30;
            i++) {
                if(level.paused || level.isBossFight) i--;
                wait 1;
            }

            eliteZombiesAlive = false;
            foreach(zombie in level.zombies) {
                if(isElite(zombie.type)) {
                    eliteZombiesAlive = true;
                    break;
                }

            }

            if(eliteZombiesAlive) continue;
            foreach(zombie in level.zombies) {
                zombie notify("death");
                waitFrame();
            }

            level.zombie_amount = 0;
            level.zombie_current_amount = 0;
            level notify("endBoringRound");
        }

    }

}

getRoundExp() {
    return level.round;
}

spawnLastMaxAmmo(bossRound) {
    if(isDefined(bossRound)) {
        while(level.zombie_amount == 0 && level.zombie_current_amount == 1) {
            foreach(zombie in level.zombies) {
                if(isDefined(zombie.hitbox)) {
                    zombie thread onLastZombieDeath();
                    return;
                }

            }

        }

    }

}

playNewRoundSound(bossRound) {
    sound = "mp_killstreak_choppergunner";
    if(isDefined(bossRound)) sound = "mp_killstreak_hellfire";
    foreach(player in level.players) {
        player playLocalSound(sound);
    }

}

isBossRound() {
    foreach(bossround in level.bossrounds) {
        if(level.round == bossRound.number) {
            return bossRound;
        }

    }

    return undefined;
}

spawnZombies(bossRound) {
    level endon("game_over");
    if(isDefined(bossRound)) {
        foreach(player in level.players) {
            player playLocalSound("fetchsouls");
        }

    }

    time = getSpawnTime(bossRound);
    eliteZombies = getRandomEliteIndices(level.zombie_elite_max_amount);
    powerupZombies = getRandomPowerupIndices(level.powerup_max_amount);
    if(level.round >= level.min_horde_round && (level.zombie_max_amount-11) > 0 ) hordeIdx = randomInt(level.zombie_max_amount-11);
    else hordeIdx = -1;
    for(i = 0;
    i < level.zombie_max_amount;
    i++) {
        while(!level.normal_zombie_spawn || level.paused) {
            wait 1;
        }

        isElite = isZombieElite(i, eliteZombies);
        isPowerup = isZombieWithPowerup(i, powerupZombies);
        if(isDefined(bossRound)) {
            zombie = zw\zombies::spawnZombie(getBossRoundZombie(bossRound), undefined, false);
            zombie thread onLastZombieDeath();
        }

        else {
            if(isElite && level.bossZombies.size > 0) zw\zombies::spawnZombie(getBossType(), undefined, isPowerup);
            else zw\zombies::spawnZombie(getNormalType(), undefined, isPowerup);
        }

        if(!isDefined(bossRound) && i == hordeIdx) {
            spawnHorde();
        }

        else {
            wait time;
        }

    }

}

onLastZombieDeath() {
    self waittill("death");
    if((level.zombie_current_amount == 1 && level.zombie_amount == 1) || (level.zombie_current_amount == 0 && level.zombie_amount == 0)) {
        pos = self.origin;
        if(isDefined(self) && !self zw\zombies::hasWindowBefore()) {
            self thread zw\utility\powerups::spawnPowerup("Max Ammo");
        }

        else {
            minDist = 99999;
            user = undefined;
            foreach(player in level.players) {
                if(Distance(player.origin, pos) < minDist) {
                    minDist = Distance(player.origin, pos);
                    user = player;
                }

            }

            if(isDefined(user)) {
                user thread zw\utility\powerups::spawnPowerup("Max Ammo");
            }

        }

    }

}

spawnHorde(amount, initialSpawnpoint, countForRound) {
    if(!isDefined(amount)) amount = randomInt(15) + 5;
    if((level.zombie_current_amount + amount) > level.maxZombies) {
        return;
    }

    foreach(player in level.players) player playLocalSound("RU_1mc_thirdp_armsrace");
    level.zombie_amount += amount;
    if(!isDefined(initialSpawnpoint)) initialSpawnpoint = zw\zombies::getZombieSpawnPoint();
    if(!isDefined(countForRound)) countForRound = true;
    for(i = 0;
    i < amount;
    i++) {
        while(level.zombie_current_amount > 24) waitFrame();
        startPos = initialSpawnpoint.origin+(0,0,80);
        x = randomInt(250);
        y = randomInt(250);
        if(cointoss()) x = invertNumber(x);
        if(cointoss()) y = invertNumber(y);
        trace1 = BulletTrace(startPos, startPos+(x,y,0), false);
        trace2 = BulletTrace(trace1["position"], trace1["position"]+(0,0,-200), false);
        if(trace2["position"] == startPos+(x,y,0)) {
            i--;
            waitFrame();
            continue;
        }

        spawnPoint = spawnStruct();
        middlePoint = getMiddlePoint(initialSpawnpoint.origin+(0,0,80), trace2["position"]);
        middlePoint = bulletTrace(middlePoint, middlePoint+(0,0,-100), false)["position"];
        spawnPoint.origin = middlePoint;
        spawnPoint.angles = initialSpawnpoint.angles;
        thread zw\zombies::spawnZombie(getNormalType(), countForRound, false, spawnPoint);
        wait .4;
    }

}

tryEndGame() {
    if(level.gameStatus == "prematch") return false;
    pos = self.origin;
    wait .1;
    allies = 0;
    isDown = 0;
    foreach(player in level.players) {
        if(player.team == "allies") {
            allies++;
            if(player.isDown == 1) isDown++;
        }

        else if(player.team == "spectator") {
            isDown++;
        }

    }

    foreach(target in level.targets) {
        if(isDefined(target.isBot)) {
            if((isDefined(target.isDown) && target.isDown == 0) || !isDefined(target.isDown)) allies++;
        }

    }

    if(allies == 0) {
        level notify("game_over");
        level thread startEndGame(self,pos);
        return true;
    }

    else if(isDown == level.players.size) {
        if(isDown > 1) {
            level notify("game_over");
            level thread startEndGame(self,pos);
            return true;
        }

        else if(isDown == 1) {
            if(!self.zombiePerks["Quick Revive"]) {
                level notify("game_over");
                level thread startEndGame(self,pos);
                return true;
            }

            else return false;
        }

        else return false;
    }

    else return false;
}

startEndGame(lastplayer,pos) {
    if(!isDefined(level.endcounter)) level.endcounter = 0;
    level.endcounter++;
    if(level.endcounter > 1) return;
    level.gameStatus = "end";
    foreach(player in level.players) {
        player thread uploadStats();
        player playLocalSound("NS_1mc_bomb_planted");
        player setStance("prone");
        player giveWeapon("deathhands_mp");
        player switchToWeapon("deathhands_mp");
    }

    FileRemove("autosave");
    if(!isDefined(lastplayer)) {
        lastplayer = level.players[randomInt(level.players.size)];
    }

    foreach(zombie in level.zombies) {
        zombie.attract = 1;
        zombie.mode = "stand";
        if(zombie.type == "dog") zombie setZombieAnimation("dog_stand");
        else zombie setZombieAnimation("stand");
    }

    wait 2.3;
    foreach(player in level.players) {
        player notify("menuresponse", game["menu_team"], "spectator");
    }

    wait .1;
    Camera = spawn("script_model", pos+(0,100,100));
    Camera setModel("tag_origin");
    Camera NotSolid();
    Camera.angles = (30,0,0);
    Camera thread createCameraPos();
    foreach(player in level.players) {
        player CameraLinkTo(Camera, "tag_origin" );
    }

}

destroyOtherHUD() {
    zw\utility\hud::tryDestroyHUD(self.scrollHUD);
    zw\utility\hud::tryDestroyHUD(self.questActivateHUD);
    zw\utility\hud::tryDestroyHUD(self.questText);
    zw\utility\hud::tryDestroyHUD(self.glowbulb);
    zw\utility\hud::tryDestroyHUD(self.glowbulb2);
    zw\utility\hud::tryDestroyHUD(self.line);
    zw\utility\hud::tryDestroyHUD(self.weaponHud);
    zw\utility\hud::tryDestroyHUD(self.clipHud);
    zw\utility\hud::tryDestroyHUD(self.stockHud);
    zw\utility\hud::tryDestroyHUD(self.firevision);
    zw\utility\hud::tryDestroyHUD(self.armorHud);
    zw\utility\hud::tryDestroyHUD(self.vest);
    zw\utility\hud::tryDestroyHUD(self.vestText);
    zw\utility\hud::tryDestroyHUD(self.vestAmount);
    zw\utility\hud::tryDestroyHUD(self.streakHUD);
    zw\utility\hud::tryDestroyHUD(self.streakText);
    foreach(scoreText in self.scoreText) {
        zw\utility\hud::tryDestroyHUD(scoreText);
    }

    foreach(icon in self.characterIcons) {
        zw\utility\hud::tryDestroyHUD(icon);
    }

    foreach(grenade in self.grenadeHUD) {
        zw\utility\hud::tryDestroyHUD(grenade);
    }

}

createCameraPos() {
    foreach(player in level.players) {
        player thread destroyOtherHUD();
    }

    foreach(line in level.scoreLine) {
        line destroy();
    }

    text = [];
    if(!level.exfiltrated) {
        text[0] = "Game Over";
    }

    else {
        text[0] = "You survived the hell!";
    }

    if(!isDefined(level.round)) {
        iPrintln("^1ERROR: no ROUND defined!");
        randomErrorCode = randomIntRange(100, 999);
        iPrintln("^1Error Code: ^2" + randomErrorCode);
    }

    else {
        if (level.round == 1) {
            survivedText = "You survived ^3" + level.round + " ^7Round";
        }

        else {
            survivedText = "You survived ^3" + level.round + " ^7Rounds";
        }

        text[1] = survivedText;
    }

    totalTime = (level.minutes * 60) + level.seconds;
    hoursText = "";
    if (level.hours > 0) {
        hoursText = "^3" + level.hours + " ^7Hours";
    }

    minutesText = "";
    if (level.minutes > 0) {
        minutesText = "^3" + level.minutes + " ^7Minutes";
    }

    secondsText = "";
    if (level.seconds > 0) {
        secondsText = "^3" + level.seconds + " ^7Seconds";
    }

    text[2] = hoursText + " " + minutesText + " " + secondsText;
    text[3] = getRealChickenID();
    for(i = 0;
    i < 4;
    i++) {
        thread createEndGameHud(text[i],i);
        a = randomInt(1000) + 100;
        b = randomInt(1000) + 100;
        if(i == 0) c = 400;
        else c = 100;
        d = randomInt(360);
        e = randomInt(360);
        f = randomInt(360);
        if(cointoss()) a = a * -1;
        if(cointoss()) b = b * -1;
        if(i > 0) self moveTo(self.origin+(a,b,c), 5,0.5,4);
        else self moveTo(self.origin+(0,0,300), 5,0.5,4);
        if(i != 3 && i != 0) self rotateTo((d,e,f), 5);
        else if(i == 3) self rotateTo((0,0,0), 5);
        else self rotateTo((90,0,0), 5);
        wait 5;
    }

    wait 2;
    thread maps\mp\gametypes\_gamelogic::endGame( "axis", "Zombies ", true );
}

createEndGameHud(text,i) {
    hud = level createServerFontString("objective", 2);
    hud setPoint("CENTER", "CENTER", 0, i*50 - 100);
    hud setText(text);
    hud.alpha = 0;
    hud.glowalpha = 1;
    hud.glowcolor = (1,0,0);
    hud.color = (0,0,0);
    hud fadeovertime(2);
    hud.alpha = 1;
}

clock() {
    level endon("game_over");
    wait 2;
    while(1) {
        wait 1;
        if(level.paused) continue;
        level.seconds++;
        if(level.seconds == 60) {
            level.seconds = 0;
            level.minutes++;
        }

        if(level.minutes == 60) {
            level.minutes = 0;
            level.hours++;
        }

    }

}

setZombieAmount(bossRound) {
    if(isDefined(bossRound)) {
        if(level.round <= 10) {
            amount = level.players.size * 10 + 1;
        }

        else {
            amount = level.players.size * 20 + 1;
        }

    }

    else {
        amount = -1;
        switch(level.round) {
            case 1: if(level.players.size == 1) amount = 6;
            else if(level.players.size == 2) amount = 7;
            else if(level.players.size == 3) amount = 9;
            else if(level.players.size == 4) amount = 10;
            break;
            case 2: if(level.players.size == 1) amount = 8;
            else if(level.players.size == 2) amount = 9;
            else if(level.players.size == 3) amount = 10;
            else if(level.players.size == 4) amount = 12;
            break;
            case 3: if(level.players.size == 1) amount = 13;
            else if(level.players.size == 2) amount = 15;
            else if(level.players.size == 3) amount = 18;
            else if(level.players.size == 4) amount = 21;
            break;
            case 4: if(level.players.size == 1) amount = 18;
            else if(level.players.size == 2) amount = 21;
            else if(level.players.size == 3) amount = 25;
            else if(level.players.size == 4) amount = 28;
            break;
            case 5: if(level.players.size == 1) amount = 24;
            else if(level.players.size == 2) amount = 27;
            else if(level.players.size == 3) amount = 32;
            else if(level.players.size == 4) amount = 37;
            break;
            default: if(level.players.size == 1) amount = level.zombie_max_amount + 5;
            else if(level.players.size == 2) amount = level.zombie_max_amount + 7;
            else if(level.players.size == 3) amount = level.zombie_max_amount + 9;
            else if(level.players.size == 4) amount = level.zombie_max_amount + 11;
            break;
        }

    }

    if(amount == -1) amount = level.zombie_max_amount + 15;
    level.zombie_max_amount = amount;
    level.zombie_amount = level.zombie_max_amount;
}

setEliteZombieAmount() {
    if(getDvar("zombiemode") == "Classic") return 0;
    amount = 0;
    if(level.round < 3) return;
    else if(level.round < 7) {
        amount = 1;
        if(cointoss()) amount--;
    }

    else if(level.round < 14) {
        amount = 3;
        if(cointoss()) amount--;
    }

    else {
        amount = 4;
        if(cointoss()) amount--;
    }

    level.zombie_elite_max_amount = amount;
}

setPowerupAmount() {
    if(level.round < 5) level.powerup_max_amount  = 0;
    else if(level.round < 9) level.powerup_max_amount  = 2;
    else if(level.round < 13) level.powerup_max_amount  = 3;
    else level.powerup_max_amount  = 4;
}

monitorMenus() {
    _ = [];
    _["showhitmarker"] = ::togglehitmarker;
    _["showperklocations"] = ::toggleperklocations;
    _["showdamage"] = ::toggleuidamage;
    _["thirdperson"] = ::togglethirdperson;
    _["zombiemode"] = ::toggleZombiemode;
    _["zombiecounter"] = ::togglezombiecounter;
    foreach ( name, func in _ ) self childthread run( name, func );
}

run( name, func ) {
    level endon("game_over");
    while(true) {
        self waittill( name );
        self thread [[func]]();
    }

}

togglezombiecounter() {
    if(getdvarInt("ui_zombiecounter") == 1) setdvar("ui_zombiecounter", 0);
    else setdvar("ui_zombiecounter", 1);
}

togglehitmarker() {
    if(getdvarInt("ui_hitmarker") == 1) setdvar("ui_hitmarker", 0);
    else setdvar("ui_hitmarker", 1);
}

toggleperklocations() {
    if(getdvarInt("ui_perklocations") == 1) setdvar("ui_perklocations", 0);
    else setdvar("ui_perklocations", 1);
}

toggleuidamage() {
    if(getdvarInt("ui_showdamage") == 1) setdvar("ui_showdamage", 0);
    else setdvar("ui_showdamage", 1);
}

togglethirdperson() {
    if(getdvarInt("cg_thirdPerson") == 1) setdvar("cg_thirdPerson", 0);
    else setdvar("cg_thirdPerson", 1);
}

toggleZombiemode() {
    if(getdvar("zombiemode") == "Normal") setdvar("zombiemode", "Classic");
    else if(getdvar("zombiemode") == "Classic") setdvar("zombiemode", "Hardcore");
    else setdvar("zombiemode", "Normal");
}

setBossRounds() {
    lastBossRound = 0;
    available = [];
    available[available.size] = "dog";
    if(getDvar("zombiemode") != "Classic") {
        available[available.size] = "fat";
        if(level.bosses["witch"]) available[available.size] = "witch";
        if(level.bosses["exo"]) available[available.size] = "exo";
        if(level.bosses["parasite"]) available[available.size] = "parasite";
        if(level.bosses["keeper"]) available[available.size] = "keeper";
        if(level.bosses["screecher"]) available[available.size] = "screecher";
    }

    for(i = 0;
    i < 20;
    i++) {
        value = lastBossRound + 4 + randomInt(3);
        level.bossRounds[i] = spawnStruct();
        level.bossRounds[i].number = value;
        level.bossRounds[i].name = available[randomInt(available.size)];
        lastBossRound = value;
    }

}

getBossRoundZombie(bossRound) {
    if(getDvar("zombiemode") == "Classic") {
        return "dog";
    }

    if(bossRound.name == "keeper") {
        if(cointoss() && level.current_high_bones < level.max_high_bones) return bossRound.name;
        else return "dog";
    }

    else if(bossRound.name == "fat") {
        if(cointoss() && level.current_high_bones < level.max_high_bones) return bossRound.name;
        else return "dog";
    }

    else if(bossRound.name == "witch") {
        if(randomInt(3) == 1) return "witch";
        else return "dog";
    }

    return bossRound.name;
}

killChickens() {
    wait 8;
    toys = getEntArray("destructible_toy", "targetname");
    foreach(chicken in toys) {
        if(chicken.model != "chicken") continue;
        chicken notify("death");
        waitFrame();
        chicken delete();
    }

}

getSurvivedTimeText() {
    hours = level.hours;
    minutes = level.minutes;
    seconds = level.seconds;
    if(hours < 10) hoursStr = "0" + hours;
    else hoursStr = "" + hours;
    if(minutes < 10) minutesStr = "0" + minutes;
    else minutesStr = "" + minutes;
    if(seconds < 10) secondsStr = "0" + seconds;
    else secondsStr = "" + seconds;
    return (hoursStr + ":" + minutesStr + ":" + secondsStr);
}

getTimeSaveValue() {
    return ((level.hours * 3600) + (level.minutes * 60) + level.seconds);
}

getLevelText() {
    return "Prestige: "  + self.zombiePrestige + " Level: " + self.zombieLevel;
}

shouldUploadStats() {
    uploadStats = getDvarInt("uploadStats");
    if(!isDefined(uploadStats)) {
        level.uploadStats = true;
        logPrintln("uploadStats not defined");
    }

    else {
        level.uploadStats = uploadStats;
        logPrintln("uploadStats defined: " + uploadStats);
    }

}

uploadStats() {
    if(self isBot()) return;
    shouldUploadStats();
    if(!level.uploadStats) return;
    if(getDvarInt("testing") == 1) return;
    logPrintln("-------------------");
    logPrintln("Survived Stats");
    logPrintln("guid: " + self.guid);
    logPrintln("name: " + self.name);
    logPrintln("kills: " + self.kills);
    logPrintln("score: " + self.score);
    logPrintln("downs: " + self.downs);
    logPrintln("revives: " + self.revives);
    logPrintln("map: " + level.currentMap);
    logPrintln("round: " + self.rounds);
    logPrintln("exfiltrated: " + self.exfiltrated);
    logPrintln("time: " + getSurvivedTimeText());
    logPrintln("rank: " + getLevelText());
    logPrintln("-------------------");
    url = level.api + "/matches?";
    json = " {
        ";
        json += "\"guid\": \"" + self.guid + "\",";
        json += "\"name\": \"" + self.name + "\",";
        json += "\"kills\": " + self.kills + ",";
        json += "\"score\": " + self.score + ",";
        json += "\"downs\": " + self.downs + ",";
        json += "\"revives\": " + self.revives + ",";
        json += "\"round\": " + level.round + ",";
        json += "\"zombiemode\": \"" + getDvar("zombiemode") + "\",";
        json += "\"time\": \"" + getSurvivedTimeText() + "\",";
        json += "\"rank\": \"" + self getLevelText() + "\",";
        json += "\"session_token\": \"" + self getSessionToken() + "\",";
        json += "\"exfiltrated\": " + self.exfiltrated + ",";
        json += "\"players\": " + level.players.size + ",";
        json += "\"map\": \"" + level.currentMap + "\"";
        json += "
    }

    ";
    request = httpPost(url, json);
    request waittill("done", success, data);
    isSuccess = getValueFromJson(data, "success");
    message = getValueFromJson(data, "message");
    logPrintln("data: " + data);
    logPrintln("success: " + isSuccess);
    logPrintln("message: " + message);
    if(isDefined(isSuccess) && isSuccess == "true") {
        self zw\utility\hud::createUploadNotification("Uploaded stats to scoreboard: ^3" + level.api);
    }

    else if(isDefined(message)) {
    }

    else {
    }

}

signalSetSessionToken() {
    if(!isDefined(level.sessionToken)) {
        player = level.players[0];
        if(level.players.size == 0) level waittill("connected", player);
        level.sessionToken = player.guid + GetSystemTime();
    }

}

setSessionToken(sessiontoken) {
    if(!isDefined(level.sessionToken)) {
        if(isDefined(sessiontoken)) {
            level.sessionToken = sessionToken;
        }

        else level.sessionToken = self.guid + GetSystemTime();
    }

}

getSessionToken() {
    if(!isDefined(level.sessionToken)) return "";
    return level.sessionToken;
}

saveGame() {
    if(level.currentMap == "estate" && getDvar("zombiemode") != "Classic") return;
    token = "";
    if(isDefined(level.sessionToken)) token = level.sessionToken;
    foreach(player in level.players) {
        if(player isHost() && isPlayer(player)) {
            data = "map: " + level.currentMap + ";
            ";
            data += "sessiontoken: " + token + ";
            ";
            data += "guid: " + player.guid + ";
            ";
            data += "round: " + level.round + ";
            ";
            data += "kills: " + player.kills + ";
            ";
            data += "score: " + player.score + ";
            ";
            data += "downs: " + player.downs + ";
            ";
            data += "revives: " + player.revives + ";
            ";
            data += "exfiltrated: " + player.exfiltrated + ";
            ";
            data += "time: " + getSurvivedTimeText() + ";
            ";
            data += "timeseconds: " + getTimeSaveValue() + ";
            ";
            data += "zombiemode: " + getDvar("zombiemode") + ";
            ";
            data += player getDetailedPlayerWeaponInfo(data);
            data += player getDetailedPlayerPerksInfo(data);
            FileRemove("autosave");
            wait 1;
            secretKey = 16;
            cipher = encryptString( data, secretKey );
            fileWrite("autosave", cipher, "write");
        }

    }

}

getDetailedPlayerWeaponInfo(data) {
    weapons = self GetWeaponsListPrimaries();
    for(i = 0;
    i < weapons.size;
    i++) {
        clip = self GetWeaponAmmoClip(weapons[i]);
        stock = self GetWeaponAmmoStock(weapons[i]);
        if(!isDefined(self.weapons[weapons[i]])) {
            self.weapons[weapons[i]] = "none";
        }

        data += "weapon(" + i + "): " + weapons[i] + ";
        ";
        data += "clip(" + i + "): " + clip + ";
        ";
        data += "stock(" + i + "): " + stock + ";
        ";
        data += "upgrade(" + i + "): " + self.weapons[weapons[i]]  + ";
        ";
    }

    return data;
}

getDetailedPlayerPerksInfo(data) {
    data += "perks('Quick Revive'): " + self.zombiePerks["Quick Revive"] + ";
    ";
    data += "perks('Juggernog'): " + self.zombiePerks["Juggernog"] + ";
    ";
    data += "perks('Speed Cola'): " + self.zombiePerks["Speed Cola"] + ";
    ";
    data += "perks('Double Tap'): " + self.zombiePerks["Double Tap"] + ";
    ";
    data += "perks('Stamin Up'): " + self.zombiePerks["Stamin Up"] + ";
    ";
    data += "perks('Deadshot Daiquiri'): " + self.zombiePerks["Deadshot Daiquiri"] + ";
    ";
    data += "perks('Electric Cherry'): " + self.zombiePerks["Electric Cherry"] + ";
    ";
    return data;
}

getSaveValue(saveData, key) {
    key = trimLeadingSpaces(key);
    foreach(entry in saveData) {
        entryKey = trimLeadingSpaces(strTok(entry, ":")[0]);
        if(entryKey == key) {
            return getSubStr(strTok(entry, ":")[1], 1);
        }

    }

}

getTimeValue2(saveData, key) {
    key = trimLeadingSpaces(key);
    foreach(entry in saveData) {
        entryKey = trimLeadingSpaces(strTok(entry, ":")[0]);
        if(entryKey == key) {
            value = getSubStr(strTok(entry, ":")[1], 1) + ":" + getSubStr(strTok(entry, ":")[2], 1) + ":" + getSubStr(strTok(entry, ":")[3], 1);
            return value;
        }

    }

}

getTimeValue(saveData, key) {
    key = trimLeadingSpaces(key);
    foreach(entry in saveData) {
        tokens = strTok(entry, ":");
        entryKey = trimLeadingSpaces(tokens[0]);
        if(entryKey == key) {
            h = trimLeadingSpaces(tokens[1]);
            m = trimLeadingSpaces(tokens[2]);
            s = trimLeadingSpaces(tokens[3]);
            return h + ":" + m + ":" + s;
        }

    }

    return "00:00:00";
}

trimLeadingSpaces( text ) {
    i = 0;
    while (i < text.size && text[i] == " ") i++;
    return getSubStr(text, i, text.size - i);
}

loadSaveGame() {
    if(level.currentMap == "estate" && getDvar("zombiemode") != "Classic") return;
    player = undefined;
    if(level.players.size == 0) level waittill("connected", player);
    else player = level.players[0];
    if(!isAlive(player)) player waittill("spawned_player");
    rawData = fileRead("autosave");
    if(!isDefined(rawData)) return false;
    rawData = decryptString( rawData, 16 );
    saveData = strTok(rawData, ";
    ");
    map = getSaveValue(saveData, "map");
    if(!isDefined(map)) return false;
    FileRemove("autosave");
    if(map != level.currentMap) return false;
    player setSessionToken(getSaveValue(saveData, "sessiontoken"));
    player thread loadWeapons(saveData);
    player thread loadPerks(saveData);
    player.score = int(getSaveValue(saveData, "score"));
    player notify("cash");
    player.kills = int(getSaveValue(saveData, "kills"));
    round = int(getSaveValue(saveData, "round"))-1;
    setDvar("round", getDvarInt("round"));
    level.round = round;
    totalSeconds = int(getSaveValue(saveData, "timeseconds"));
    level.hours = int(totalSeconds / 3600);
    level.minutes = int((totalSeconds % 3600) / 60);
    level.seconds = int(totalSeconds % 60);
    return true;
}

loadPerks(saveData) {
    if(int(getSaveValue(saveData, "perks('Quick Revive')"))) self thread zw\mapedits\mapedits::givePerk("Quick Revive", true);
    if(int(getSaveValue(saveData, "perks('Juggernog')"))) self thread zw\mapedits\mapedits::givePerk("Juggernog", true);
    if(int(getSaveValue(saveData, "perks('Speed Cola')"))) self thread zw\mapedits\mapedits::givePerk("Speed Cola", true);
    if(int(getSaveValue(saveData, "perks('Double Tap')"))) self thread zw\mapedits\mapedits::givePerk("Double Tap", true);
    if(int(getSaveValue(saveData, "perks('Stamin Up')"))) self thread zw\mapedits\mapedits::givePerk("Stamin Up", true);
    if(int(getSaveValue(saveData, "perks('Deadshot Daiquiri')"))) self thread zw\mapedits\mapedits::givePerk("Deadshot Daiquiri", true);
    if(int(getSaveValue(saveData, "perks('Electric Cherry')"))) self thread zw\mapedits\mapedits::givePerk("Electric Cherry", true);
}

loadWeapons(saveData) {
    self endon("disconnect");
    i = 0;
    newWeapon = undefined;
    self takeAllWeapons();
    while(true) {
        weapon = getSaveValue(saveData, "weapon(" + i + ")");
        if(!isDefined(weapon)) {
            if(isDefined(newWeapon)) {
                self switchToWeapon(newWeapon);
            }

            break;
        }

        if(invalidWeapon(weapon)) {
            i++;
            continue;
        }

        newWeapon = weapon;
        self.weapons[weapon] = getSaveValue(saveData, "upgrade(" + i + ")");
        if(self.weapons[weapon] != "none") camo = randomInt(9);
        else camo = 0;
        if(isSubStr(weapon, "akimbo")) self giveWeapon(weapon, camo, true);
        else self giveWeapon(weapon, camo, false);
        waitFrame();
        self setWeaponAmmoClip(weapon, int(getSaveValue(saveData, "clip(" + i + ")")));
        self setWeaponAmmoStock(weapon, int(getSaveValue(saveData, "stock(" + i + ")")));
        i++;
    }

}

destroyGlass() {
    if(level.currentMap != "mp_highrise") return;
    glass = getEntArray("destructible", "targetname");
}
