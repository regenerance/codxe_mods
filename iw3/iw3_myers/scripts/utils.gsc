#include common_scripts\utility;
#include maps\mp\_utility;
#include maps\mp\gametypes\_hud_util;

setDvarIfUninitialized( dvar, value )
{
	if ( getDvar( dvar ) == "" )
		setDvar( dvar, value );
}

print_for_all( text, bold )
{
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
		if ( !isDefined( player ) )
			continue;

		if ( isDefined( bold ) && bold )
			player iPrintLnBold( text );
		else
			player iPrintLn( text );
	}
}

print_lower_all( name, message, time )
{
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
		if ( isAlive( player ) )
		{
			player.pers[name] = true;
			player setLowerMessage( message, time );
		}
	}
}

clear_lower_all( name )
{
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
		if ( isDefined( player.pers[name] ) && player.pers[name] )
		{
			player.pers[name] = undefined;
			player clearLowerMessage( 0 );
		}
	}
}

freeze_all_players( value )
{
	for ( i = 0; i < level.players.size; i++ )
		level.players[i] freezeControls( value );
}

play_sound_for_all( sound, delay )
{
	if ( isDefined( delay ) && delay )
		wait delay;
	else
		wait 0.05;

	for ( i = 0; i < level.players.size; i++ )
		level.players[i] playLocalSound( sound );
}

bool( value )
{
	if ( value )
		return "ON";

	return "OFF";
}

clear_streaks()
{
	self.cur_kill_streak = 0;
	self.cur_death_streak = 0;
	self.kill_streak = 0;
}

notify_all_players(event)
{
	players = level.players;
    for(i = 0; i < players.size; i++)
        players[i] notify(event);
}

grab_enemy_ingame()
{
	for ( i = 0; i < level.players.size; i++ )
	{
		player = level.players[i];
    	if(player != self && player.pers["team"] != self.pers["team"] )
        	return player;
	}
}

set_weapons(weapon_type, camo, ammo)
{
    wait 0.15;
    if(!self hasWeapon(weapon_type))
        self giveWeapon(weapon_type, camo);
    self switchToWeapon(weapon_type);
    self setspawnweapon(weapon_type);
	self setweaponammoclip(weapon_type, ammo);
	self setweaponammostock(weapon_type, ammo);
	self setMoveSpeedScale( 1.0 );
	self maps\mp\gametypes\_teams::playerModelForWeapon( weapon_type );
}

force_true( var1, var2, var3, var4, var5 )
{
    return true;
}

force_false( var1, var2, var3, var4, var5 )
{
    return false;
}

force_null( var1, var2, var3, var4, var5 )
{
}

pers_uninitialized(var)
{
    if(!isDefined(self.pers[var]))
        self.pers[var] = false;
}

set_pers(var, value)
{
    self.pers[var] = value;
}

get_pers(var)
{
    return self.pers[var];
}

toggle_pers(var)
{
    self.pers[var] = !self.pers[var];
}

reset_all_spawnpoints()
{
    for ( i = 0; i < level.players.size; i++ )
    {
		player = level.players[i];
        if(player.team != getDvar("mike_myers_team"))
            player setOrigin(player.lastSpawnPoint.origin + ( 0, 0, 10 ));
    }
}

toast(message)
{
	self endon("disconnect");

	self thread maps\mp\gametypes\_hud_message::hintMessage( message );
}

createNewSafeText(font, scale, x, y)
{
    element = newClientHudElem(self);
    element.elemType = "font";
    element.type = "text"; 
    element.font = font;
    element.fontScale = scale;
    element.x = x;
    element.y = y;
    element.alignX = "left";
    element.alignY = "top";
    element.horzAlign = "left";
    element.vertAlign = "top";
    element.color = (1, 1, 1);
    element.alpha = 1;
    element.hidewheninmenu = false;
    
    self addTextTableEntry(element, -1); 
    return element;
}

initOverFlowFix()
{
    self.stringTable = [];
    self.stringTableEntryCount = 0;
    self.textTable = [];
    self.textTableEntryCount = 0;
    if(isDefined(level.anchorText) == false)
    {
        level.anchorText = createServerFontString("default",1.5);
        level.anchorText setText("anchor");
        level.anchorText.alpha = 0;
        level.stringCount = 0;
        level thread monitorOverflow();
    }
}

monitorOverflow()
{
    level endon("disconnect");
    level endon("game_ended");
    while(true)
    {
        if(level.stringCount >= 45)
        {
            level.anchorText clearAllTextAfterHudElem();
            level.anchorText clearAllTextAfterHudElem();
            level.anchorText clearAllTextAfterHudElem();
            level.stringCount = 0;
            
            for(i = 0; i < level.players.size; i++)
            {
                player = level.players[i];
                player purgeTextTable();
                player purgeStringTable();
                player recreateText();
            }
        }
        wait 0.05;
    }
}

setSafeText(player, text)
{
    stringId = player getStringId(text);
    if(stringId == -1)
    {
        player addStringTableEntry(text);
        stringId = player getStringId(text);
    }
    player editTextTableEntry(self.textTableIndex, stringId);
    self setText(text);
}

recreateText()
{
    for(i = 0; i < self.textTable.size; i++)
    {
        entry = self.textTable[i];
        entry.element setSafeText(self, lookUpStringById(entry.stringId));
    }
}

addStringTableEntry(string)
{
    entry = spawnStruct();
    entry.id = self.stringTableEntryCount;
    entry.string = string;
    
    self.stringTable[self.stringTable.size] = entry;
    self.stringTableEntryCount++;
    level.stringCount++;
}

lookUpStringById(id)
{
    string = "";
    for(i = 0; i < self.stringTable.size; i++)
    {
        entry = self.stringTable[i];
        if(entry.id == id)
        {
            string = entry.string;
            break;
        }
    }
    return string;
}

getStringId(string)
{
    id = -1;
    for(i = 0; i < self.stringTable.size; i++)
    {
        entry = self.stringTable[i];
        if(entry.string == string)
        {
            id = entry.id;
            break;
        }
    }
    return id;
}

getStringTableEntry(id)
{
    stringTableEntry = -1;
    for(i = 0; i < self.stringTable.size; i++)
    {
        entry = self.stringTable[i];
        if(entry.id == id)
        {
            stringTableEntry = entry;
            break;
        }
    }
    return stringTableEntry;
}

purgeStringTable()
{
    stringTable = [];
    for(i = 0; i < self.textTable.size; i++)
    {
        entry = self.textTable[i];
        stringTable[stringTable.size] = getStringTableEntry(entry.stringId);
    }
    self.stringTable = stringTable;
}

purgeTextTable()
{
    textTable = [];
    for(i = 0; i < self.textTable.size; i++)
    {
        entry = self.textTable[i];
        if(entry.id != -1)
            textTable[textTable.size] = entry;
    }
    self.textTable = textTable;
}

addTextTableEntry(element, stringId)
{
    entry = spawnStruct();
    entry.id = self.textTableEntryCount;
    entry.element = element;
    entry.stringId = stringId;
    element.textTableIndex = entry.id;
    self.textTable[self.textTable.size] = entry;
    self.textTableEntryCount++;
}

editTextTableEntry(id, stringId)
{
    for(i = 0; i < self.textTable.size; i++)
    {
        entry = self.textTable[i];
        if(entry.id == id)
        {
            entry.stringId = stringId;
            break;
        }
    }
}

deleteTextTableEntry(id)
{
    for(i = 0; i < self.textTable.size; i++)
    {
        entry = self.textTable[i];
        if(entry.id == id)
        {
            entry.id = -1;
            entry.stringId = -1;
        }
    }
}

clear(player)
{
    if(isDefined(self.type) && self.type == "text")
        player deleteTextTableEntry(self.textTableIndex);
    self destroy();
}

toast_all(message)
{
	for(i = 0; i < level.players.size; i++)
		level.players[i] toast(message);
}

for_each_player(type, arg1, arg2)
{
	for(i = 0; i < level.players.size; i++)
	{
		player = level.players[i];

		switch(type)
		{
			case "call":
				player [[arg1]]();
				break;

			case "thread":
				player thread [[arg1]]();
				break;

			case "parse":
				player.pers[arg1] = arg2;
				break;
			
			case "clientvar":
				player setclientdvar(arg1, arg2);
				break;
		}
	}
}

wait_for_clients( requiredPlayersCount ) 
{ 
	while(true)
	{
		wait 0.5;
		count = 0;
		players = getAllPlayers();
		for( i = 0; i < players.size; i++ )
		if( players[i] isPlaying() ) count++;
		if( count >= requiredPlayersCount ) break;
	}
}

getAllPlayers() 
{ 
	return getEntArray( "player", "classname" ); 
}

isReallyAlive()
{
	return self.sessionstate == "playing";
}

isPlaying()
{ 
	return isReallyAlive();
}

setDvarAll(dvar, value)
{
	setdvar(dvar, value);
	makedvarserverinfo(dvar, value);
}

set_player_model(model, vh)
{
    self detachall();
    wait 0.05;
    self setmodel(model);
    if(isDefined(vh))
        self setViewmodel(vh);
}