#include maps\mp\gametypes\_hud_util;
#include maps\mp\_utility;
#include common_scripts\utility;
#include scripts\utils;

init_myers()
{
	//Failsafe
	if(getdvar("g_gametype") != "sd")
		setDvar("g_gametype", "sd");
	
	//Custom Dvars
	setDvarIfUninitialized("m_graceperiod", 15);
	setDvarIfUninitialized("m_players_required", 2);
	setDvarIfUninitialized("mike_myers_team", "axis");
	setDvarIfUninitialized("m_random_timer", 15);
	setDvarIfUninitialized("m_random_myers_each_game", 0);

	if(!isDefined(game["precache_items"]))
	{
		precachemodel("mp_body_iw6_mmyers");
		precachemodel("vh_iw6_mmyers");
		precacheitem("codo_fists_mp");
		precacheitem("h1_cleaver_mp");
		game["precache_items"] = true;
	}

	//Normal Dvars
	setDvarAll("sv_cheats", 0);

	level.picking_random = false;
	level.is_last_alive = false;
	level.hardcoreMode = true;
	level.myers_selection_complete = false;

	level thread onPlayerConnectHook();
	level thread monitor_game_over();
	level thread scripts\_finalkillcam::init_kc();
	level thread prematch_setter();
}

onPlayerConnectHook()
{
    self endon("disconnect");
    while(true)
    {
        level waittill( "connected", player );

		if(!isDefined(player.pers["initial_connect"]))
		{
			player [[level.allies]]();
			player notify("menuresponse", "changeclass", "custom1" );
			player.pers["initial_connect"] = true;
		}

        player pers_uninitialized("mike_myers");
        player pers_uninitialized("is_last_player");
		if ( getDvarInt("m_random_myers_each_game") || level.myers_selection_complete )
			player.pers["mike_myers"] = false;

		player reset_all_steps();

        player thread monitor_spawn();
		player thread monitor_weapon_switch();
		player thread monitor_disconnect();
    }
}

monitor_disconnect()
{
	self waittill( "disconnect" );
	if ( self.pers["mike_myers"] )
	{
		self.pers["mike_myers"] = false;
		level.myers_selection_complete = false;
		if ( isDefined(level.myers_selection_active) && level.myers_selection_active )
		{
			if ( isDefined(level.myers_selection_candidate) && self == level.myers_selection_candidate )
				level.myers_selection_restart = true;
		}
		else
		{
			level.myers_selection_active = true;
			level thread random_myers();
		}
	}
	else if ( getDvarInt("m_random_myers_each_game") )
		self.pers["mike_myers"] = false;
	level notify( "player_disconnected" );
}

monitor_spawn()
{
    self endon( "disconnect" );
	done_once = false;
	first_threads = false;
    while(true)
    {
        self waittill( "spawned_player" );
        level notify ("player_has_spawned");

		if(!first_threads)
		{
			self toast("Welcome To Michael Myers: " + self.name);
			first_threads = true;
		}

        if( self.pers["mike_myers"] )
        {
			self maps\mp\gametypes\_globallogic::freezePlayerForRoundEnd();
			self setplayerangles((-90,0,0));
			if(!done_once)
			{
				if ( self.pers["team"] != getDvar("mike_myers_team") )
					self force_teams();

				for ( index = 0; index < level.bombZones.size; index++ )
					level.bombZones[index] maps\mp\gametypes\_gameobjects::disableObject();
				level.sdBomb maps\mp\gametypes\_gameobjects::allowCarry( "none" );
				level.sdBomb maps\mp\gametypes\_gameobjects::setVisibleTeam( "none" );
				level.sdBomb maps\mp\gametypes\_gameobjects::setDropped();

				self toast("You are Michael Myers - Eliminate the survivors!");

				self thread start_timer();
				done_once = true;
			}
        }
    }
}

monitor_weapon_switch()
{
	level endon("game_ended");
	while(true)
	{
		self waittill_any("weapon_changed", "weapon_switch_started");
		self setMoveSpeedScale( 1.0 );
	}
}

prematch_setter()
{
	level waittill("prematch_over");

    setDvar("scr_sd_timelimit", 0);
    setDvar("scr_sd_roundswitch", 0);
    setDvar("scr_sd_roundlimit", 0);
    setDvar("scr_sd_winlimit", 0);
    setDvar("scr_sd_scorelimit", 0);
    setDvar("g_TeamName_Axis", "^2Myers");
    setDvar("g_TeamName_Allies", "^2Survivors");
    setDvar("scr_game_hardpoints", 0);
	setDvar("scr_game_spectatetype", 1);

	setDvarAll("loc_warnings", 0);
    setDvarAll("loc_warningsUI", 0);

	setDvarAll("cg_overheadNamesSize", 0);
	setDvarAll("cg_overheadIconSize", 0);
	setDvarAll("cg_overheadRankSize", 0);
	setDvarAll("cg_overheadtitlesize", 0);
	setDvarAll("cg_drawCrosshair", 1);

	setDvarAll("jump_slowdownEnable", 0);
	setDvarAll("ui_hud_hardcore", 1);
	setDvarAll("scr_player_sprinttime", 9999 );
	//thread initOverFlowFix();
	call_random_myers();

}

monitor_game_over()
{
	level waittill("game_ended");
	for_each_player("clientvar", "cg_thirdPerson", 0);
	maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "axis", false );
	maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "allies", false );
}

monitor_last_alive()
{
    level endon("game_ended");
    level endon("last_called_out");
    while(true)
    {
        for ( i = 0; i < level.players.size; i++ )
        {
			player = level.players[i];

            if(!isAlive(player))
                continue;
            
            if(player.pers["team"] != getDvar("mike_myers_team") && level.aliveCount["allies"] == 1 )
            {
                player set_pers("is_last_player", true);
				player toast_all("Last Alive | 1v1");
                play_sound_for_all("claymore_activated");
				maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "axis", true );
				maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "allies", true );
				level.is_last_alive = true;
                wait 0.05;
                level notify("last_called_out");
            }
        }
        wait 0.05;
    }
}

start_timer()
{
	self endon("disconnect");

	if ( getdvarint("m_graceperiod") > 0 )
	{
		reset_all_spawnpoints();
		dark_screen = newClientHudElem(self);
		dark_screen.elemType = "shader";
		dark_screen.archived = false;
		dark_screen.horzAlign = "fullscreen";
		dark_screen.vertAlign = "fullscreen";
		dark_screen.sort = 0;
		dark_screen.foreground = true;
		dark_screen.color = (0, 0, 0);
		dark_screen setShader("white", 9999, 9999);
		dark_screen.alpha = 0.85;

		for (i = getdvarint("m_graceperiod"); i > 0; i--)
		{
			if ( (isDefined(level.gameEnded) && level.gameEnded) )
				break;

			iprintln("Myers Being Released In: " + i);
			play_sound_for_all("oldschool_return");
			wait 1;
		}

		dark_screen fadeOverTime(0.5);
		dark_screen.alpha = 0;
		wait 0.5;
		dark_screen destroy();

		if ( (isDefined(level.gameEnded) && level.gameEnded) )
			return;

		self.pers["force_role_respawn"] = false;
		self freezeControls(false);
		thread monitor_last_alive();
	}
}

get_myers()
{
    player_id = undefined;
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
        if ( player.pers["mike_myers"] )
            player_id = player;
    }
    return player_id;
}

random_myers()
{
	level endon("game_ended");

	while ( true )
	{
		wait_for_clients( getDvarInt("m_players_required") );

		countdown_interrupted = false;
		for (i = getDvarInt("m_random_timer"); i > 0; i--)
		{
			players = get_playing_players();
			if ( players.size < getDvarInt("m_players_required") )
			{
				countdown_interrupted = true;
				break;
			}

			play_sound_for_all("oldschool_pickup");
			iPrintLn("Selecting Myers In: " + i);
			wait 1;
		}

		if ( countdown_interrupted )
			continue;

		candidates = get_playing_players();

		if ( candidates.size < getDvarInt("m_players_required") )
			continue;

		new_myers = candidates[randomint(candidates.size)];
		new_myers set_myers_player( new_myers );
		level.myers_selection_candidate = new_myers;
		level.myers_selection_restart = false;
		new_myers force_teams();
		if ( level.myers_selection_restart )
		{
			level.myers_selection_candidate = undefined;
			continue;
		}
		level.myers_selection_candidate = undefined;
		iPrintLnBold( "Myers Selected: " + new_myers.name );
		level.myers_selection_active = false;
		level.myers_selection_complete = true;
		return;
	}
}

get_playing_players()
{
	players = getAllPlayers();
	playing = [];
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] isPlaying() )
			playing[playing.size] = players[i];
	}
	return playing;
}

set_myers_player( client )
{
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
        if ( client == player )
			player.pers["mike_myers"] = true;
		else
			player.pers["mike_myers"] = false;
    }
}

force_teams()
{
	self.pers["force_role_respawn"] = true;
	self [[level.axis]]();
	self notify("menuresponse", "changeclass", "custom1" );
	wait 0.05;
	self suicide();
}

force_teams_other()
{
	self [[level.allies]]();
	self notify("menuresponse", "changeclass", "custom1" );
	wait 0.05;
	self suicide();
}

reset_all_steps()
{
	self setClientDvars( "ui_hud_hardcore", 1,
							"player_sprintTime", 8,
							"cg_drawCrosshair", 1,
							"jump_slowdownEnable", 0 );
	self setClientDvars( "jump_height", 64,
							"bg_fallDamageMinHeight", 256,
							"bg_fallDamageMaxHeight", 512 );
    self set_pers("is_last_player", false);

	maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "axis", false );
	maps\mp\gametypes\_hardpoints::setTeamRadarWrapper( "allies", false );
}

set_proper_perks()
{
	self clearPerks();
	wait 0.05;
	self.specialty = [];
	self.specialty[self.specialty.size] = "specialty_longersprint";
	self.specialty[self.specialty.size] = "specialty_bulletaccuracy";
	for( i=0; i<self.specialty.size; i++ )
	{
		perk = self.specialty[i];

		// TO DO: ask code to register the inventory perks and null perk
		// not registering inventory and null perks to code
		if ( perk == "specialty_null" || isSubStr( perk, "specialty_weapon_" ) )
			continue;
			
		self setPerk( perk );
	}
	self maps\mp\gametypes\_class::register_perks();
}

call_random_myers()
{
	wait 2;
	myers = get_myers();
	if ( isDefined(myers) && !getDvarInt("m_random_myers_each_game") )
	{
		level.myers_selection_complete = true;
		return;
	}

	if ( !isDefined(level.myers_selection_active) || !level.myers_selection_active )
	{
		level.myers_selection_active = true;
		thread random_myers();
	}
}
