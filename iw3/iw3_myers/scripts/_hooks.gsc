#include maps\mp\gametypes\_hud_util;
#include maps\mp\_utility;
#include common_scripts\utility;
#include scripts\utils;
#include scripts\main;

init_new_hooks()
{
    replacefunc( maps\mp\gametypes\sd::sd_endGame, ::sd_endGameHook );
	replacefunc( maps\mp\gametypes\sd::onStartGameType, ::onStartGameTypeHook );

	replacefunc( maps\mp\gametypes\_globallogic::maySpawn, ::maySpawnHook );
	replacefunc( maps\mp\gametypes\_globallogic::gracePeriod, ::gracePeriodHook );

	replacefunc( maps\mp\gametypes\_class::giveLoadout, ::giveLoadoutHook );

	replacefunc( maps\mp\gametypes\_hud_message::oldNotifyMessage, ::force_null );
	
	replacefunc( maps\mp\gametypes\_menus::onMenuResponse, ::onMenuResponseHook );

	replacefunc( maps\mp\gametypes\_teams::playerModelForWeapon, ::playerModelForWeaponHook );

	level.callbackplayerdamage_stub = level.callbackplayerdamage; // Rehook Damage Callbacks
	level.callbackplayerdamage = ::rehook_damage; // Rehook Damage Callbacks
	level.onPlayerKilled = ::rehook_killed; // Rehook Killed Callbacks
}

sd_endGameHook(winningTeam, endReasonText)
{
	thread scripts\_finalkillcam::endGame(winningTeam, endReasonText);
}

maySpawnHook()
{
    if(isDefined(self.pers["force_role_respawn"]) && self.pers["force_role_respawn"])
        return true;

    if(level.inOvertime)
        return false;

    if(level.numLives)
    {
        if(level.teamBased)
            gameHasStarted = level.everExisted["axis"] && level.everExisted["allies"];
        else
            gameHasStarted = level.maxPlayerCount > 1;

        if(!self.pers["lives"] && gameHasStarted)
            return false;

        if(gameHasStarted)
        {
            if(!level.inGracePeriod && !self.hasSpawned)
                return false;
        }
    }

    return true;
}

giveLoadoutHook( team, class )
{
	self takeAllWeapons();
	self clearperks();
	wait 0.05;
	if(self.pers["mike_myers"])
		self set_weapons("h1_cleaver_mp", 0, 0, 0);
	else
		self set_weapons("codo_fists_mp", 0, 0, 0);
	self set_proper_perks();
	self setMoveSpeedScale( 1.0 );
}

gracePeriodHook()
{
	level endon("game_ended");
	
	level notify ( "grace_period_ending" );
	
	level.inGracePeriod = false;
	
	if ( game["state"] != "playing" )
		return;
	
	if ( level.numLives )
	{
		// Players on a team but without a weapon show as dead since they can not get in this round
		players = level.players;
		
		for ( i = 0; i < players.size; i++ )
		{
			player = players[i];
			
			if ( !player.hasSpawned && player.sessionteam != "spectator" && !isAlive( player ) )
				player.statusicon = "hud_status_dead";
		}
	}
	
	level thread maps\mp\gametypes\_globallogic::updateTeamStatus();
}

onStartGameTypeHook()
{
	if ( !isDefined( game["switchedsides"] ) )
		game["switchedsides"] = false;
	
	if ( game["switchedsides"] )
	{
		oldAttackers = game["attackers"];
		oldDefenders = game["defenders"];
		game["attackers"] = oldDefenders;
		game["defenders"] = oldAttackers;
	}
	
	setClientNameMode( "manual_change" );
	
	game["strings"]["target_destroyed"] = &"MP_TARGET_DESTROYED";
	game["strings"]["bomb_defused"] = &"MP_BOMB_DEFUSED";
	
	precacheString( game["strings"]["target_destroyed"] );
	precacheString( game["strings"]["bomb_defused"] );

	level._effect["bombexplosion"] = loadfx("explosions/tanker_explosion");

	level.spawnMins = ( 0, 0, 0 );
	level.spawnMaxs = ( 0, 0, 0 );	
	maps\mp\gametypes\_spawnlogic::placeSpawnPoints( "mp_sd_spawn_attacker" );
	maps\mp\gametypes\_spawnlogic::placeSpawnPoints( "mp_sd_spawn_defender" );
	
	level.mapCenter = maps\mp\gametypes\_spawnlogic::findBoxCenter( level.spawnMins, level.spawnMaxs );
	setMapCenter( level.mapCenter );
	
	allowed[0] = "sd";
	allowed[1] = "bombzone";
	allowed[2] = "blocker";
	maps\mp\gametypes\_gameobjects::main(allowed);
	
	maps\mp\gametypes\_rank::registerScoreInfo( "win", 2 );
	maps\mp\gametypes\_rank::registerScoreInfo( "loss", 1 );
	maps\mp\gametypes\_rank::registerScoreInfo( "tie", 1.5 );
	
	maps\mp\gametypes\_rank::registerScoreInfo( "kill", 5 );
	maps\mp\gametypes\_rank::registerScoreInfo( "headshot", 5 );
	maps\mp\gametypes\_rank::registerScoreInfo( "assist", 2 );
	maps\mp\gametypes\_rank::registerScoreInfo( "plant", 10 );
	maps\mp\gametypes\_rank::registerScoreInfo( "defuse", 10 );
	
	thread maps\mp\gametypes\sd::updateGametypeDvars();
	
	thread maps\mp\gametypes\sd::bombs();
}

rehook_damage(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime)
{
    if( sMeansofDeath != "MOD_FALLING" && sMeansofDeath != "MOD_TRIGGER_HURT" && sMeansofDeath != "MOD_SUICIDE") 
    {
        /* mike_myers Damage */
        if( eAttacker.pers["team"] == getDvar("mike_myers_team") && sMeansOfDeath == "MOD_MELEE" )
			iDamage = 9999;
		
        /* Normal Players Damage */
		if( sMeansOfDeath == "MOD_MELEE" && eAttacker.pers["team"] != getDvar("mike_myers_team") && eAttacker.pers["is_last_player"] )
			iDamage = 9999;
        
        if(eAttacker.pers["team"] != getDvar("mike_myers_team") && !eAttacker.pers["is_last_player"])
            return 0;
    }
    [[level.callbackplayerdamage_stub]] (eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime);
}

rehook_killed( eInflictor, eAttacker, iDamage, sMeansOfDeath, sWeapon, vDir, sHitLoc, psOffsetTime, deathAnimDuration )
{
	thread scripts\_finalkillcam::onPlayerKilled(eInflictor, eAttacker, iDamage, sMeansOfDeath, sWeapon, vDir, sHitLoc, psOffsetTime, deathAnimDuration);
    if ( eAttacker.pers["team"] == getDvar("mike_myers_team") )
    {
        if ( !isDefined( level.first_killed ) && isPlayer( eAttacker ) && eAttacker != self )
        {
            if ( sHitLoc != "none" ) //not displaying own name if suicide ( probably better way to handle this )
                level.first_killed = self;
        }

        if ( isPlayer( eAttacker ) && eAttacker != self && sHitLoc != "none" ) 
        {
			if ( !level.is_last_alive )
				return;

			eAttacker set_myers_player( level.first_killed );
			eAttacker.pers["mike_myers"] = false;
			wait 0.05;
			for ( i = 0; i < level.players.size; i++ )
			{
				player = level.players[i];
				if ( player.pers["team"] == getDvar("mike_myers_team") && player.pers["mike_myers"] == false )
					player force_teams_other();
			}
        }
    }
}

onMenuResponseHook()
{
	self endon("disconnect");
	
	while(true)
	{
		self waittill("menuresponse", menu, response);
			
		if ( response == "back" )
		{
			self closeMenu();
			self closeInGameMenu();

			if ( level.console )
			{
				if( menu == game["menu_changeclass"] || menu == game["menu_changeclass_offline"] || menu == game["menu_team"] || menu == game["menu_controls"] )
				{
					if( self.pers["team"] == "allies" )
						self openMenu( game["menu_class_allies"] );
					if( self.pers["team"] == "axis" )
						self openMenu( game["menu_class_axis"] );
				}
			}
			continue;
		}
		
		if(response == "changeteam")
		{
			self closeMenu();
			self closeInGameMenu();
			self openMenu(game["menu_team"]);
		}
	
		if(response == "changeclass_marines" )
		{
			self closeMenu();
			self closeInGameMenu();
			self openMenu( game["menu_changeclass_allies"] );
			continue;
		}

		if(response == "changeclass_opfor" )
		{
			self closeMenu();
			self closeInGameMenu();
			self openMenu( game["menu_changeclass_axis"] );
			continue;
		}

		if(response == "changeclass_marines_splitscreen" )
			self openMenu( "changeclass_marines_splitscreen" );

		if(response == "changeclass_opfor_splitscreen" )
			self openMenu( "changeclass_opfor_splitscreen" );
					
		if(response == "xpTextToggle")
		{
			self.enableText = !self.enableText;
			if (self.enableText)
				self setClientDvar( "ui_xpText", "1" );
			else
				self setClientDvar( "ui_xpText", "0" );
			continue;
		}

		if(response == "waypointToggle")
		{
			self.enable3DWaypoints = !self.enable3DWaypoints;
			if (self.enable3DWaypoints)
				self setClientDvar( "ui_3dwaypointtext", "1" );
			else
				self setClientDvar( "ui_3dwaypointtext", "0" );
			continue;
		}

		if(response == "deathIconToggle")
		{
			self.enableDeathIcons = !self.enableDeathIcons;
			if (self.enableDeathIcons)
				self setClientDvar( "ui_deathicontext", "1" );
			else
				self setClientDvar( "ui_deathicontext", "0" );
			self maps\mp\gametypes\_deathicons::updateDeathIconsEnabled();
			continue;
		}
		
		if(response == "endgame")
		{
			if(level.splitscreen)
			{
				if ( level.console )
					endparty();
				level.skipVote = true;

				if ( !level.gameEnded )
					level thread maps\mp\gametypes\_globallogic::forceEnd();
			}
			continue;
		}

		if ( response == "endround" && level.console )
		{
			if ( !level.gameEnded )
				level thread maps\mp\gametypes\_globallogic::forceEnd();
			else
			{
				self closeMenu();
				self closeInGameMenu();
				self iprintln( &"MP_HOST_ENDGAME_RESPONSE" );
			}			
			continue;
		}

		if(menu == game["menu_team"])
		{
			switch(response)
			{
			case "allies":
				self closeMenu();
				self closeInGameMenu();
				break;

			case "axis":
				self closeMenu();
				self closeInGameMenu();
				break;

			case "autoassign":
				self closeMenu();
				self closeInGameMenu();
				break;

			case "spectator":
				self closeMenu();
				self closeInGameMenu();
				break;
			}
		}
		else if( menu == game["menu_changeclass"] || menu == game["menu_changeclass_offline"] )
		{
			self closeMenu();
			self closeInGameMenu();
			self.selectedClass = true;
			self [[level.class]](response);
		}
		else if ( !level.console )
		{
			if(menu == game["menu_quickcommands"])
				maps\mp\gametypes\_quickmessages::quickcommands(response);
			else if(menu == game["menu_quickstatements"])
				maps\mp\gametypes\_quickmessages::quickstatements(response);
			else if(menu == game["menu_quickresponses"])
				maps\mp\gametypes\_quickmessages::quickresponses(response);
		}
	}
}

playerModelForWeaponHook( weapon )
{
	self detachAll();
	
	weaponClass = tablelookup( "mp/statstable.csv", 4, weapon, 2 );
	
	switch ( weaponClass )
	{
		case "weapon_smg":
			[[game[self.pers["team"]+"_model"]["SPECOPS"]]]();
			break;
		case "weapon_assault":
			[[game[self.pers["team"]+"_model"]["ASSAULT"]]]();
			break;
		case "weapon_sniper":
			[[game[self.pers["team"]+"_model"]["SNIPER"]]]();
			break;
		case "weapon_shotgun":
			[[game[self.pers["team"]+"_model"]["RECON"]]]();
			break;
		case "weapon_lmg":
			[[game[self.pers["team"]+"_model"]["SUPPORT"]]]();
			break;
		default:
			[[game[self.pers["team"]+"_model"]["ASSAULT"]]]();
			break;
	}

    if(self.pers["mike_myers"])
        self set_player_model("mp_body_iw6_mmyers", "vh_iw6_mmyers");
}