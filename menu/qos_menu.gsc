// =====================================================================
//  Quantum of Solace (Xbox 360)  -  System Link Mod Menu
//
//  Installed into english/common_mp.ff in the slot of maps/_vehicle.gsc
//  (a single-player script that multiplayer never loads).
//  Started from maps\mp\gametypes\_globallogic::init() with:
//      thread maps\_vehicle::init();
//
//  CONTROLS (any button layout):
//      Jump, and while in the air press X   ->  open / close the menu
//      RB (grenade button)                  ->  move down
//      X  (use / reload button)             ->  move up
//      RT (fire button)                     ->  select
//  Your guns are disabled while the menu is open so RT / RB are safe.
//
//  Every player gets their own menu. "Game Mods" and most "Fun" options
//  affect everyone in the match; "Player Mods" and "Weapons" only you.
// =====================================================================

init()
{
	// Server dvars survive map changes and round restarts. Remember the value each one had
	// when the game session started and put it back now, so "Normal" in the menu is true.
	// This runs before the gametype's own init (e.g. Arcade mode raising jump_height).
	mm_dvar_default( "g_gravity" );
	mm_dvar_default( "g_speed" );
	mm_dvar_default( "jump_height" );
	mm_dvar_default( "jump_slowdownEnable" );
	mm_dvar_default( "timescale" );
	mm_dvar_default( "g_knockback" );
	mm_dvar_default( "bg_fallDamageMinHeight" );
	mm_dvar_default( "bg_fallDamageMaxHeight" );
	mm_dvar_default( "player_sprintUnlimited" );

	level.mm_fx = loadfx( "weapons/MP/frag_grenade" );

	level.mm = spawnstruct();
	level.mm.grav = 0;
	level.mm.jump = 0;
	level.mm.speed = 0;
	level.mm.time = 0;
	level.mm.knock = 0;
	level.mm.vision = 0;
	level.mm.oneshot = false;
	level.mm.headshots = false;
	level.mm.nofall = false;
	level.mm.sprint = false;
	level.mm.deathexplode = false;
	level.mm.roulette = false;
	level.mm.notime = false;
	level.mm.noscore = false;
	level.mm.statues = [];

	level.mm_gravnames = [];
	level.mm_gravnames[0] = "Normal";
	level.mm_gravnames[1] = "Moon";
	level.mm_gravnames[2] = "Low";
	level.mm_gravnames[3] = "Heavy";
	level.mm_gravvals = [];
	level.mm_gravvals[0] = 800;
	level.mm_gravvals[1] = 125;
	level.mm_gravvals[2] = 350;
	level.mm_gravvals[3] = 1800;

	level.mm_jumpnames = [];
	level.mm_jumpnames[0] = "Normal";
	level.mm_jumpnames[1] = "High";
	level.mm_jumpnames[2] = "Mega";
	level.mm_jumpvals = [];
	level.mm_jumpvals[0] = 39;
	level.mm_jumpvals[1] = 120;
	level.mm_jumpvals[2] = 300;

	level.mm_speednames = [];
	level.mm_speednames[0] = "Normal";
	level.mm_speednames[1] = "Fast";
	level.mm_speednames[2] = "Turbo";
	level.mm_speednames[3] = "Slow";
	level.mm_speedvals = [];
	level.mm_speedvals[0] = 190;
	level.mm_speedvals[1] = 300;
	level.mm_speedvals[2] = 450;
	level.mm_speedvals[3] = 110;

	level.mm_timenames = [];
	level.mm_timenames[0] = "Normal";
	level.mm_timenames[1] = "Slow-Mo";
	level.mm_timenames[2] = "Fast";
	level.mm_timevals = [];
	level.mm_timevals[0] = "1";
	level.mm_timevals[1] = "0.5";
	level.mm_timevals[2] = "1.5";

	level.mm_knocknames = [];
	level.mm_knocknames[0] = "Normal";
	level.mm_knocknames[1] = "Huge";
	level.mm_knockvals = [];
	level.mm_knockvals[0] = 1000;
	level.mm_knockvals[1] = 15000;

	level.mm_visionnames = [];
	level.mm_visionnames[0] = "Normal";
	level.mm_visionnames[1] = "Night";
	level.mm_visionnames[2] = "Darkness";
	level.mm_visionnames[3] = "Evil Cam";
	level.mm_visionnames[4] = "Good Cam";
	level.mm_visionvals = [];
	level.mm_visionvals[0] = "";
	level.mm_visionvals[1] = "default_night";
	level.mm_visionvals[2] = "darkness";
	level.mm_visionvals[3] = "mp_computer_evil";
	level.mm_visionvals[4] = "mp_computer_good";

	// weapons used by Weapon Roulette (all of these are precached by _weapons.gsc)
	level.mm_weps = [];
	level.mm_weps[level.mm_weps.size] = "golden_gun_mp";
	level.mm_weps[level.mm_weps.size] = "m32_mp";
	level.mm_weps[level.mm_weps.size] = "nailgun_mp";
	level.mm_weps[level.mm_weps.size] = "wa2000_mp";
	level.mm_weps[level.mm_weps.size] = "m60e3_mp";
	level.mm_weps[level.mm_weps.size] = "magnum_mp";
	level.mm_weps[level.mm_weps.size] = "sw500_mp";
	level.mm_weps[level.mm_weps.size] = "s1300_auto_mp";
	level.mm_weps[level.mm_weps.size] = "s1300_pump_mp";
	level.mm_weps[level.mm_weps.size] = "glock_18_mp";
	level.mm_weps[level.mm_weps.size] = "mp5_mp";
	level.mm_weps[level.mm_weps.size] = "scar_mp";
	level.mm_weps[level.mm_weps.size] = "aksu_mp";
	level.mm_weps[level.mm_weps.size] = "calico_mp";
	level.mm_weps[level.mm_weps.size] = "svd_dragunov_mp";
	level.mm_weps[level.mm_weps.size] = "m4_mp";
	level.mm_weps[level.mm_weps.size] = "aug_mp";
	level.mm_weps[level.mm_weps.size] = "saf45_mp";
	level.mm_weps[level.mm_weps.size] = "m14_mp";
	level.mm_weps[level.mm_weps.size] = "vkp08_mp";
	level.mm_weps[level.mm_weps.size] = "gold_m32_mp";
	level.mm_weps[level.mm_weps.size] = "gold_wa2000_mp";
	level.mm_weps[level.mm_weps.size] = "gold_m60e3_mp";
	level.mm_weps[level.mm_weps.size] = "gold_mp5_mp";
	level.mm_weps[level.mm_weps.size] = "gold_glock_18_mp";
	level.mm_weps[level.mm_weps.size] = "gold_s1300_pump_mp";
	level.mm_weps[level.mm_weps.size] = "gold_p99_mp";
	level.mm_weps[level.mm_weps.size] = "p99_mp";
	level.mm_weps[level.mm_weps.size] = "colt1911_mp";
	level.mm_weps[level.mm_weps.size] = "mac11_mp";

	mm_build_menus();

	// let the gametype finish its own init before we hook into it
	waittillframeend;

	// whatever the mode left the dvars at is what "Normal" means here
	level.mm_gravvals[0] = mm_dvar_int( "g_gravity", 800 );
	level.mm_speedvals[0] = mm_dvar_int( "g_speed", 190 );
	level.mm_jumpvals[0] = mm_dvar_int( "jump_height", 39 );
	level.mm_knockvals[0] = mm_dvar_int( "g_knockback", 1000 );
	level.mm_timevals[0] = mm_dvar_str( "timescale", "1" );
	level.mm_slowdown = mm_dvar_str( "jump_slowdownEnable", "1" );
	level.mm_fallmin = mm_dvar_str( "bg_fallDamageMinHeight", "128" );
	level.mm_fallmax = mm_dvar_str( "bg_fallDamageMaxHeight", "300" );
	level.mm_sprintdef = mm_dvar_str( "player_sprintUnlimited", "0" );

	// if a previous map left Unlimited Time / No Score Limit on, put the limits back
	if ( isDefined( level.timeLimitDvar ) )
		mm_dvar_unsave( level.timeLimitDvar );
	if ( isDefined( level.scoreLimitDvar ) )
		mm_dvar_unsave( level.scoreLimitDvar );

	level.tweakPlayerDamage = ::mm_damage;
	level thread mm_connect_loop();
	level thread mm_roulette_loop();
}


// ---------------------------------------------------------------------
//  Menu definitions
// ---------------------------------------------------------------------

mm_build_menus()
{
	level.mm_menus = [];

	m = mm_menu( "main", "^3QoS MOD MENU" );
	mm_item( m, "p_menu" );
	mm_item( m, "w_menu" );
	mm_item( m, "g_menu" );
	mm_item( m, "f_menu" );
	mm_item( m, "o_menu" );
	mm_item( m, "m_menu" );
	mm_item( m, "close" );

	m = mm_menu( "player", "^3PLAYER MODS (you)" );
	mm_item( m, "back" );
	mm_item( m, "god" );
	mm_item( m, "ammo" );
	mm_item( m, "explo" );
	mm_item( m, "thirdp" );
	mm_item( m, "fov" );
	mm_item( m, "perks" );
	mm_item( m, "bond" );
	mm_item( m, "henchman" );
	mm_item( m, "hero" );
	mm_item( m, "heal" );
	mm_item( m, "suicide" );

	m = mm_menu( "weapons", "^3WEAPONS (give to you)" );
	mm_item( m, "back" );
	mm_item( m, "w_golden" );
	mm_item( m, "w_goldmp5" );
	mm_item( m, "w_goldm60" );
	mm_item( m, "w_goldwa" );
	mm_item( m, "w_goldm32" );
	mm_item( m, "w_m32" );
	mm_item( m, "w_nail" );
	mm_item( m, "w_wa" );
	mm_item( m, "w_m60" );
	mm_item( m, "w_magnum" );
	mm_item( m, "w_sw500" );
	mm_item( m, "w_s1300a" );
	mm_item( m, "w_glock18" );
	mm_item( m, "w_phone" );
	mm_item( m, "maxammo" );

	m = mm_menu( "game", "^3GAME MODS (everyone)" );
	mm_item( m, "back" );
	mm_item( m, "grav" );
	mm_item( m, "jump" );
	mm_item( m, "speed" );
	mm_item( m, "time" );
	mm_item( m, "oneshot" );
	mm_item( m, "headshots" );
	mm_item( m, "nofall" );
	mm_item( m, "sprint" );
	mm_item( m, "knock" );
	mm_item( m, "deathexplode" );
	mm_item( m, "roulette" );

	m = mm_menu( "fun", "^3FUN STUFF" );
	mm_item( m, "back" );
	mm_item( m, "quake" );
	mm_item( m, "boom" );
	mm_item( m, "statue" );
	mm_item( m, "nostatues" );
	mm_item( m, "vision" );
	mm_item( m, "drunk" );
	mm_item( m, "clone" );
	mm_item( m, "fireworks" );
	mm_item( m, "launch" );
	mm_item( m, "bots" );

	m = mm_menu( "others", "^3OTHER PLAYERS" );
	mm_item( m, "back" );
	mm_item( m, "tp_to" );
	mm_item( m, "bring" );
	mm_item( m, "swap" );
	mm_item( m, "freeze" );
	mm_item( m, "spin" );
	mm_item( m, "killothers" );
	mm_item( m, "goldall" );
	mm_item( m, "bondall" );
	mm_item( m, "nukeothers" );

	m = mm_menu( "match", "^3MATCH" );
	mm_item( m, "back" );
	mm_item( m, "notime" );
	mm_item( m, "noscore" );
	mm_item( m, "restart" );
}

mm_menu( name, title )
{
	m = spawnstruct();
	m.title = title;
	m.ids = [];
	level.mm_menus[name] = m;
	return m;
}

mm_item( m, id )
{
	m.ids[m.ids.size] = id;
}

// text shown for a menu row (self = the player looking at it)
mm_label( id )
{
	switch ( id )
	{
	case "back":		return "<< Back";
	case "close":		return "Close Menu";
	case "p_menu":		return "Player Mods  >";
	case "w_menu":		return "Weapons  >";
	case "g_menu":		return "Game Mods (everyone) >";
	case "f_menu":		return "Fun Stuff  >";
	case "o_menu":		return "Other Players  >";
	case "m_menu":		return "Match  >";

	case "god":			return "God Mode";
	case "ammo":		return "Infinite Ammo";
	case "explo":		return "Explosive Bullets";
	case "thirdp":		return "Third Person";
	case "fov":			return "Wide FOV";
	case "perks":		return "Give All Perks";
	case "bond":		return "Become Bond";
	case "henchman":	return "Become Henchman";
	case "hero":		return "Hero Type";
	case "heal":		return "Full Health";
	case "suicide":		return "Kill Myself";

	case "w_golden":	return "Golden Gun";
	case "w_goldmp5":	return "Gold MP5";
	case "w_goldm60":	return "Gold M60";
	case "w_goldwa":	return "Gold WA2000";
	case "w_goldm32":	return "Gold M32";
	case "w_m32":		return "M32 Launcher";
	case "w_nail":		return "Nail Gun";
	case "w_wa":		return "WA2000 Sniper";
	case "w_m60":		return "M60E3";
	case "w_magnum":	return "Magnum";
	case "w_sw500":		return "SW500 Revolver";
	case "w_s1300a":	return "S1300 Auto Shotgun";
	case "w_glock18":	return "Glock 18 Auto";
	case "w_phone":		return "Phone";
	case "maxammo":		return "Max Ammo";

	case "grav":		return "Gravity";
	case "jump":		return "Jump Height";
	case "speed":		return "Speed";
	case "time":		return "Time Scale";
	case "oneshot":		return "One-Shot Kills";
	case "headshots":	return "Headshots Only";
	case "nofall":		return "No Fall Damage";
	case "sprint":		return "Unlimited Sprint";
	case "knock":		return "Knockback";
	case "deathexplode":return "Explode On Death";
	case "roulette":	return "Weapon Roulette (30s)";

	case "quake":		return "Earthquake";
	case "boom":		return "Explosion At Aim";
	case "statue":		return "Bond Statue";
	case "nostatues":	return "Remove Statues";
	case "vision":		return "Vision";
	case "drunk":		return "Drunk Mode 10s";
	case "clone":		return "Body Double";
	case "fireworks":	return "Fireworks";
	case "launch":		return "Launch Everyone";
	case "bots":		return "Add 2 Bots";

	case "tp_to":		return "Teleport To Someone";
	case "bring":		return "Bring Everyone";
	case "swap":		return "Swap Places";
	case "freeze":		return "Freeze Others (5s)";
	case "spin":		return "Spin Others (5s)";
	case "killothers":	return "Kill Others";
	case "goldall":		return "Golden Guns For All";
	case "bondall":		return "Everyone Is Bond";
	case "nukeothers":	return "Explode Others";

	case "notime":		return "Unlimited Time";
	case "noscore":		return "No Score Limit";
	case "restart":		return "Restart Match";
	}
	return id;
}

// state of the highlighted row, shown on the status line (small fixed set of strings)
mm_status( id )
{
	switch ( id )
	{
	case "god":			return mm_tog( "God Mode", self.mm.god );
	case "ammo":		return mm_tog( "Infinite Ammo", self.mm.ammo );
	case "explo":		return mm_tog( "Explosive Bullets", self.mm.explo );
	case "thirdp":		return mm_tog( "Third Person", self.mm.thirdp );
	case "fov":			return mm_tog( "Wide FOV", self.mm.fov );
	case "hero":		return "Hero Type: ^3" + mm_heroname( self.mm.hero );
	case "grav":		return "Gravity: ^3" + level.mm_gravnames[level.mm.grav];
	case "jump":		return "Jump: ^3" + level.mm_jumpnames[level.mm.jump];
	case "speed":		return "Speed: ^3" + level.mm_speednames[level.mm.speed];
	case "time":		return "Time: ^3" + level.mm_timenames[level.mm.time];
	case "oneshot":		return mm_tog( "One-Shot Kills", level.mm.oneshot );
	case "headshots":	return mm_tog( "Headshots Only", level.mm.headshots );
	case "nofall":		return mm_tog( "No Fall Damage", level.mm.nofall );
	case "sprint":		return mm_tog( "Unlimited Sprint", level.mm.sprint );
	case "knock":		return "Knockback: ^3" + level.mm_knocknames[level.mm.knock];
	case "deathexplode":return mm_tog( "Explode On Death", level.mm.deathexplode );
	case "roulette":	return mm_tog( "Weapon Roulette", level.mm.roulette );
	case "vision":		return "Vision: ^3" + level.mm_visionnames[level.mm.vision];
	case "notime":		return mm_tog( "Unlimited Time", level.mm.notime );
	case "noscore":		return mm_tog( "No Score Limit", level.mm.noscore );
	}
	return "RT select  RB down  X up";
}

mm_tog( label, state )
{
	if ( state )
		return label + ": ^2ON";
	return label + ": ^1OFF";
}

mm_heroname( n )
{
	switch ( n )
	{
	case 1:	return "Agile";
	case 2:	return "Sneaky";
	case 3:	return "Strong";
	case 4:	return "Balanced";
	}
	return "Normal";
}


// ---------------------------------------------------------------------
//  Per player setup and input
// ---------------------------------------------------------------------

mm_connect_loop()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread mm_player();
	}
}

mm_player()
{
	self endon( "disconnect" );

	self.mm = spawnstruct();
	self.mm.open = false;
	self.mm.menu = "main";
	self.mm.idx = 0;
	self.mm.top = 0;
	self.mm.god = false;
	self.mm.ammo = false;
	self.mm.explo = false;
	self.mm.thirdp = false;
	self.mm.fov = false;
	self.mm.hero = 0;
	self.mm.lastUse = false;
	self.mm.lastAtk = false;
	self.mm.lastFrag = false;
	self.mm.useHeld = 0;
	self.mm.greeted = false;

	// client dvars persist on the console between maps; make them match the fresh OFF state
	self setClientDvar( "cg_thirdPerson", "0" );
	self setClientDvar( "cg_fov", "65" );

	self thread mm_death_watch();
	self thread mm_ammo_loop();
	self thread mm_spawn_watch();

	for ( ;; )
	{
		wait 0.05;

		if ( !isAlive( self ) || !isDefined( self.sessionstate ) || self.sessionstate != "playing" )
		{
			if ( self.mm.open )
				self mm_close();
			continue;
		}

		btnUse = self useButtonPressed();
		atk = self attackButtonPressed();
		frag = self fragButtonPressed();
		inAir = !self isOnGround();

		useP = ( btnUse && !self.mm.lastUse );
		atkP = ( atk && !self.mm.lastAtk );
		fragP = ( frag && !self.mm.lastFrag );

		self.mm.lastUse = btnUse;
		self.mm.lastAtk = atk;
		self.mm.lastFrag = frag;

		// holding X for a second also toggles the menu (works even if the jump check fails)
		if ( btnUse )
			self.mm.useHeld++;
		else
			self.mm.useHeld = 0;
		held = ( self.mm.useHeld == 20 );

		if ( !self.mm.open )
		{
			if ( ( useP && inAir ) || held )
				self mm_open();
			continue;
		}

		if ( ( useP && inAir ) || held )
		{
			self mm_close();
			continue;
		}

		if ( fragP )
		{
			self mm_move( 1 );
		}
		else if ( useP )
		{
			self mm_move( -1 );
		}
		else if ( atkP )
		{
			self mm_select();
		}
	}
}

mm_death_watch()
{
	self endon( "disconnect" );

	for ( ;; )
	{
		self waittill( "killed_player" );

		if ( self.mm.open )
			self mm_close();

		if ( level.mm.deathexplode )
			thread mm_explosion( self.origin + ( 0, 0, 30 ), 120 );
	}
}

// re-apply client view settings after every spawn in case the engine resets them
mm_spawn_watch()
{
	self endon( "disconnect" );

	for ( ;; )
	{
		self waittill( "spawned_player" );

		if ( !self.mm.greeted )
		{
			self.mm.greeted = true;
			wait 2;
			self iprintlnbold( "^3Mod menu loaded: jump + press X, or hold X" );
		}

		if ( self.mm.thirdp )
			self setClientDvar( "cg_thirdPerson", "1" );
		if ( self.mm.fov )
			self setClientDvar( "cg_fov", "90" );
	}
}

mm_ammo_loop()
{
	self endon( "disconnect" );

	for ( ;; )
	{
		wait 0.5;

		if ( !self.mm.ammo || !isAlive( self ) )
			continue;

		w = self getCurrentWeapon();
		if ( !isDefined( w ) || w == "none" )
			continue;

		self giveMaxAmmo( w );
		self setWeaponAmmoClip( w, weaponClipSize( w ) );
	}
}


// ---------------------------------------------------------------------
//  Open / close / draw
// ---------------------------------------------------------------------

mm_open()
{
	self.mm.open = true;
	self.mm.menu = "main";
	self.mm.idx = 0;
	self.mm.top = 0;

	self disableWeapons();
	self mm_create_hud();
	self mm_draw();
}

mm_close()
{
	self.mm.open = false;
	self enableWeapons();
	self mm_destroy_hud();
}

mm_goto( name )
{
	self.mm.menu = name;
	self.mm.idx = 0;
	self.mm.top = 0;
	self mm_draw();
}

mm_move( dir )
{
	m = level.mm_menus[self.mm.menu];
	n = m.ids.size;

	self.mm.idx += dir;
	if ( self.mm.idx < 0 )
		self.mm.idx = n - 1;
	if ( self.mm.idx >= n )
		self.mm.idx = 0;

	self mm_draw();
}

mm_text( x, y, scale )
{
	e = newClientHudElem( self );
	e.horzAlign = "left";
	e.vertAlign = "top";
	e.alignX = "left";
	e.alignY = "top";
	e.x = x;
	e.y = y;
	e.font = "default";
	e.fontscale = scale;
	e.sort = 2;
	e.color = ( 1, 1, 1 );
	e.alpha = 1;
	return e;
}

// Only TWO client HUD elements. A player can only carry a handful of free script
// hud element slots on the 360 (this game leaves exactly two), so the title, every
// row and the status line all live in ONE text element separated by newlines.
// The box is created first and the text second, so the text is drawn on top
// whether the engine orders by creation or by .sort.
mm_create_hud()
{
	if ( isDefined( self.mm.text ) )
		self mm_destroy_hud();

	bg = newClientHudElem( self );
	bg.horzAlign = "left";
	bg.vertAlign = "top";
	bg.alignX = "left";
	bg.alignY = "top";
	bg.x = 14;
	bg.y = 108;
	bg setShader( "white", 300, 246 );
	bg.color = ( 0, 0, 0 );
	bg.alpha = 0.65;
	bg.sort = -1;
	self.mm.bg = bg;

	// 1.6 is a text size proven to render on the 360 build
	self.mm.text = self mm_text( 24, 116, 1.6 );
	self.mm.text.sort = 5;
}

mm_destroy_hud()
{
	if ( isDefined( self.mm.bg ) )
	{
		self.mm.bg destroy();
		self.mm.bg = undefined;
	}
	if ( isDefined( self.mm.text ) )
	{
		self.mm.text destroy();
		self.mm.text = undefined;
	}
}

mm_draw()
{
	if ( !self.mm.open || !isDefined( self.mm.text ) )
		return;

	m = level.mm_menus[self.mm.menu];
	n = m.ids.size;

	if ( self.mm.idx < self.mm.top )
		self.mm.top = self.mm.idx;
	if ( self.mm.idx >= self.mm.top + 8 )
		self.mm.top = self.mm.idx - 7;

	txt = m.title + "\n\n";
	for ( i = 0; i < 8; i++ )
	{
		j = self.mm.top + i;
		if ( j >= n )
			break;
		if ( j == self.mm.idx )
			txt += "^3> " + self mm_label( m.ids[j] ) + "\n";
		else
			txt += "^7  " + self mm_label( m.ids[j] ) + "\n";
	}
	txt += "\n^7" + self mm_status( m.ids[self.mm.idx] );
	self.mm.text setText( txt );
}


// ---------------------------------------------------------------------
//  Selecting an item
// ---------------------------------------------------------------------

mm_select()
{
	m = level.mm_menus[self.mm.menu];
	id = m.ids[self.mm.idx];

	switch ( id )
	{
	case "back":
		self mm_goto( "main" );
		return;
	case "close":
		self mm_close();
		return;
	case "p_menu":
		self mm_goto( "player" );
		return;
	case "w_menu":
		self mm_goto( "weapons" );
		return;
	case "g_menu":
		self mm_goto( "game" );
		return;
	case "f_menu":
		self mm_goto( "fun" );
		return;
	case "o_menu":
		self mm_goto( "others" );
		return;
	case "m_menu":
		self mm_goto( "match" );
		return;
	}

	// everything else runs in its own thread: if an action hits a script
	// runtime error only that thread dies, the menu keeps working
	self thread mm_action( id );
}

mm_action( id )
{
	self endon( "disconnect" );

	switch ( id )
	{

	// ---- player mods ----
	case "god":
		self.mm.god = !self.mm.god;
		self mm_say( "God Mode", self.mm.god );
		break;
	case "ammo":
		self.mm.ammo = !self.mm.ammo;
		self mm_say( "Infinite Ammo", self.mm.ammo );
		break;
	case "explo":
		self.mm.explo = !self.mm.explo;
		self mm_say( "Explosive Bullets", self.mm.explo );
		break;
	case "thirdp":
		self.mm.thirdp = !self.mm.thirdp;
		if ( self.mm.thirdp )
			self setClientDvar( "cg_thirdPerson", "1" );
		else
			self setClientDvar( "cg_thirdPerson", "0" );
		self mm_say( "Third Person", self.mm.thirdp );
		break;
	case "fov":
		self.mm.fov = !self.mm.fov;
		if ( self.mm.fov )
			self setClientDvar( "cg_fov", "90" );
		else
			self setClientDvar( "cg_fov", "65" );
		self mm_say( "Wide FOV", self.mm.fov );
		break;
	case "perks":
		self setPerk( "specialty_endurance" );
		self setPerk( "specialty_exposeenemy" );
		self setPerk( "specialty_retaliation" );
		self setPerk( "specialty_flack_jacket" );
		self setPerk( "specialty_diffuse_kit" );
		self iprintlnbold( "All perks given" );
		break;
	case "bond":
		self mm_model_bond();
		self iprintlnbold( "The name's Bond." );
		break;
	case "henchman":
		self detachAll();
		self character\character_mp_quantum_generic_1::main();
		self iprintlnbold( "You are now a henchman" );
		break;
	case "hero":
		self.mm.hero++;
		if ( self.mm.hero > 4 )
			self.mm.hero = 0;
		if ( self.mm.hero == 0 )
			self setPlayerType( 1 );
		else
			self setPlayerType( 2 + self.mm.hero );
		self iprintlnbold( "Hero type: " + mm_heroname( self.mm.hero ) );
		break;
	case "heal":
		self.health = self.maxhealth;
		self iprintlnbold( "Healed" );
		break;
	case "suicide":
		self suicide();
		return;

	// ---- weapons ----
	case "w_golden":
		self mm_pick( "golden_gun_mp" );
		return;
	case "w_goldmp5":
		self mm_pick( "gold_mp5_mp" );
		return;
	case "w_goldm60":
		self mm_pick( "gold_m60e3_mp" );
		return;
	case "w_goldwa":
		self mm_pick( "gold_wa2000_mp" );
		return;
	case "w_goldm32":
		self mm_pick( "gold_m32_mp" );
		return;
	case "w_m32":
		self mm_pick( "m32_mp" );
		return;
	case "w_nail":
		self mm_pick( "nailgun_mp" );
		return;
	case "w_wa":
		self mm_pick( "wa2000_mp" );
		return;
	case "w_m60":
		self mm_pick( "m60e3_mp" );
		return;
	case "w_magnum":
		self mm_pick( "magnum_mp" );
		return;
	case "w_sw500":
		self mm_pick( "sw500_mp" );
		return;
	case "w_s1300a":
		self mm_pick( "s1300_auto_mp" );
		return;
	case "w_glock18":
		self mm_pick( "glock_18_mp" );
		return;
	case "w_phone":
		self mm_pick( "phone_mp" );
		return;
	case "maxammo":
		self mm_maxammo();
		self iprintlnbold( "Max ammo" );
		break;

	// ---- game mods (everyone) ----
	case "grav":
		level.mm.grav++;
		if ( level.mm.grav >= level.mm_gravvals.size )
			level.mm.grav = 0;
		setDvar( "g_gravity", level.mm_gravvals[level.mm.grav] );
		mm_announce( self.name + " set gravity: " + level.mm_gravnames[level.mm.grav] );
		break;
	case "jump":
		level.mm.jump++;
		if ( level.mm.jump >= level.mm_jumpvals.size )
			level.mm.jump = 0;
		setDvar( "jump_height", level.mm_jumpvals[level.mm.jump] );
		if ( level.mm.jump == 0 )
		{
			setDvar( "jump_slowdownEnable", level.mm_slowdown );
		}
		else
		{
			setDvar( "jump_slowdownEnable", 0 );
			if ( !level.mm.nofall )
			{
				level.mm.nofall = true;
				mm_apply_falldamage();
			}
		}
		mm_announce( self.name + " set jump: " + level.mm_jumpnames[level.mm.jump] );
		break;
	case "speed":
		level.mm.speed++;
		if ( level.mm.speed >= level.mm_speedvals.size )
			level.mm.speed = 0;
		setDvar( "g_speed", level.mm_speedvals[level.mm.speed] );
		mm_announce( self.name + " set speed: " + level.mm_speednames[level.mm.speed] );
		break;
	case "time":
		level.mm.time++;
		if ( level.mm.time >= level.mm_timevals.size )
			level.mm.time = 0;
		setDvar( "timescale", level.mm_timevals[level.mm.time] );
		mm_announce( self.name + " set time: " + level.mm_timenames[level.mm.time] );
		break;
	case "oneshot":
		level.mm.oneshot = !level.mm.oneshot;
		mm_announce_tog( self.name, "One-Shot Kills", level.mm.oneshot );
		break;
	case "headshots":
		level.mm.headshots = !level.mm.headshots;
		if ( isDefined( level.gameTweaks ) && isDefined( level.gameTweaks["onlyheadshots"] ) )
		{
			if ( level.mm.headshots )
				level.gameTweaks["onlyheadshots"].value = 1;
			else
				level.gameTweaks["onlyheadshots"].value = 0;
		}
		mm_announce_tog( self.name, "Headshots Only", level.mm.headshots );
		break;
	case "nofall":
		level.mm.nofall = !level.mm.nofall;
		mm_apply_falldamage();
		mm_announce_tog( self.name, "No Fall Damage", level.mm.nofall );
		break;
	case "sprint":
		level.mm.sprint = !level.mm.sprint;
		if ( level.mm.sprint )
			setDvar( "player_sprintUnlimited", 1 );
		else
			setDvar( "player_sprintUnlimited", level.mm_sprintdef );
		mm_announce_tog( self.name, "Unlimited Sprint", level.mm.sprint );
		break;
	case "knock":
		level.mm.knock++;
		if ( level.mm.knock >= level.mm_knockvals.size )
			level.mm.knock = 0;
		setDvar( "g_knockback", level.mm_knockvals[level.mm.knock] );
		mm_announce( self.name + " set knockback: " + level.mm_knocknames[level.mm.knock] );
		break;
	case "deathexplode":
		level.mm.deathexplode = !level.mm.deathexplode;
		mm_announce_tog( self.name, "Explode On Death", level.mm.deathexplode );
		break;
	case "roulette":
		level.mm.roulette = !level.mm.roulette;
		mm_announce_tog( self.name, "Weapon Roulette", level.mm.roulette );
		break;

	// ---- fun ----
	case "quake":
		earthquake( 0.6, 4, self.origin, 100000 );
		playRumbleOnPosition( "artillery_rumble", self.origin );
		mm_announce( self.name + " triggered an earthquake!" );
		break;
	case "boom":
		pos = self mm_crosshair_pos();
		thread mm_explosion( pos, 200 );
		break;
	case "statue":
		self mm_statue();
		break;
	case "nostatues":
		mm_remove_statues();
		self iprintlnbold( "Statues removed" );
		break;
	case "vision":
		level.mm.vision++;
		if ( level.mm.vision >= level.mm_visionvals.size )
			level.mm.vision = 0;
		if ( level.mm.vision == 0 )
			visionSetNaked( getDvar( "mapname" ), 1 );
		else
			visionSetNaked( level.mm_visionvals[level.mm.vision], 1 );
		mm_announce( self.name + " set vision: " + level.mm_visionnames[level.mm.vision] );
		break;
	case "drunk":
		mm_drunk_all();
		mm_announce( self.name + " says: drinks are on me!" );
		break;
	case "clone":
		self clonePlayer( 10 );
		self iprintlnbold( "Body double placed" );
		break;
	case "fireworks":
		thread mm_fireworks( self.origin );
		mm_announce( self.name + " started fireworks" );
		break;
	case "launch":
		thread mm_launch_all();
		mm_announce( self.name + " launched everyone!" );
		break;
	case "bots":
		mm_add_bots( 2 );
		break;

	// ---- other players ----
	case "tp_to":
		other = self mm_random_other();
		if ( isDefined( other ) )
		{
			self thread mm_teleport( other.origin + ( 0, 0, 8 ) );
			self iprintlnbold( "Teleported to " + other.name );
		}
		else
		{
			self iprintlnbold( "Nobody else alive" );
		}
		break;
	case "bring":
		mm_bring_all( self );
		mm_announce( self.name + " summoned everyone" );
		break;
	case "swap":
		other = self mm_random_other();
		if ( isDefined( other ) )
		{
			mine = self.origin;
			self thread mm_teleport( other.origin + ( 0, 0, 8 ) );
			other thread mm_teleport( mine + ( 0, 0, 8 ) );
			mm_announce( self.name + " swapped places with " + other.name );
		}
		else
		{
			self iprintlnbold( "Nobody else alive" );
		}
		break;
	case "freeze":
		thread mm_freeze_others( self );
		mm_announce( self.name + " froze everyone else!" );
		break;
	case "spin":
		thread mm_spin_others( self );
		mm_announce( self.name + " is spinning everyone else!" );
		break;
	case "killothers":
		mm_kill_others( self );
		mm_announce( self.name + " killed everyone else!" );
		break;
	case "goldall":
		mm_give_all( "golden_gun_mp" );
		mm_announce( "Golden guns for everyone!" );
		break;
	case "bondall":
		mm_bond_all();
		mm_announce( "Everyone is Bond now" );
		break;
	case "nukeothers":
		thread mm_nuke_others( self );
		mm_announce( self.name + " nuked everyone else!" );
		break;

	// ---- match ----
	case "notime":
		level.mm.notime = !level.mm.notime;
		if ( isDefined( level.timeLimitDvar ) )
		{
			if ( level.mm.notime )
			{
				mm_dvar_save( level.timeLimitDvar );
				setDvar( level.timeLimitDvar, 0 );
			}
			else
			{
				mm_dvar_unsave( level.timeLimitDvar );
			}
		}
		mm_announce_tog( self.name, "Unlimited Time", level.mm.notime );
		break;
	case "noscore":
		level.mm.noscore = !level.mm.noscore;
		if ( isDefined( level.scoreLimitDvar ) )
		{
			if ( level.mm.noscore )
			{
				mm_dvar_save( level.scoreLimitDvar );
				setDvar( level.scoreLimitDvar, 0 );
			}
			else
			{
				mm_dvar_unsave( level.scoreLimitDvar );
			}
		}
		mm_announce_tog( self.name, "No Score Limit", level.mm.noscore );
		break;
	case "restart":
		mm_announce( self.name + " restarted the match" );
		wait 1;
		map_restart( false );
		return;
	}

	// refresh every open menu so everyone sees the new state
	mm_redraw_all();
}

mm_say( label, state )
{
	if ( state )
		self iprintlnbold( label + " ^2ON" );
	else
		self iprintlnbold( label + " ^1OFF" );
}

mm_announce( text )
{
	iprintlnbold( text );
}

mm_announce_tog( who, label, state )
{
	if ( state )
		iprintlnbold( who + ": " + label + " ^2ON" );
	else
		iprintlnbold( who + ": " + label + " ^1OFF" );
}

mm_redraw_all()
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		p = players[i];
		if ( isDefined( p.mm ) && p.mm.open )
			p mm_draw();
	}
}


// ---------------------------------------------------------------------
//  Damage hook (called by _globallogic::Callback_PlayerDamage, self = victim)
//  Must return the damage to apply; 0 means no damage at all.
// ---------------------------------------------------------------------

mm_damage( eInflictor, eAttacker, iDamage, sMeansOfDeath, sWeapon )
{
	if ( isDefined( self.mm ) && self.mm.god )
		return 0;

	if ( isDefined( eAttacker ) && isPlayer( eAttacker ) && eAttacker != self )
	{
		bullet = ( sMeansOfDeath == "MOD_PISTOL_BULLET" || sMeansOfDeath == "MOD_RIFLE_BULLET" || sMeansOfDeath == "MOD_HEAD_SHOT" );

		if ( bullet && isDefined( eAttacker.mm ) && eAttacker.mm.explo && isDefined( self.lastHitPos ) )
			thread mm_explosion( self.lastHitPos, 150 );

		if ( level.mm.oneshot && ( bullet || sMeansOfDeath == "MOD_MELEE" ) )
			return 9999;
	}

	return iDamage;
}


// ---------------------------------------------------------------------
//  Helpers
// ---------------------------------------------------------------------

mm_vs( v, s )
{
	return ( v[0] * s, v[1] * s, v[2] * s );
}

// remember the value a dvar had when the game session started, then restore it
mm_dvar_default( name )
{
	saved = "mm_def_" + name;
	if ( getDvar( saved ) == "" )
		setDvar( saved, getDvar( name ) );
	setDvar( name, getDvar( saved ) );
}

// save a dvar's value in another dvar (survives map changes) before we change it
mm_dvar_save( name )
{
	saved = "mm_saved_" + name;
	if ( getDvar( saved ) == "" )
		setDvar( saved, getDvar( name ) );
}

// restore a dvar saved with mm_dvar_save, if there is one
mm_dvar_unsave( name )
{
	saved = "mm_saved_" + name;
	if ( getDvar( saved ) == "" )
		return;
	setDvar( name, getDvar( saved ) );
	setDvar( saved, "" );
}

mm_dvar_int( name, fallback )
{
	if ( getDvar( name ) == "" )
		return fallback;
	v = getDvarInt( name );
	if ( v <= 0 )
		return fallback;
	return v;
}

mm_dvar_str( name, fallback )
{
	if ( getDvar( name ) == "" )
		return fallback;
	return getDvar( name );
}

mm_give( w )
{
	if ( !isAlive( self ) )
		return;
	self giveWeapon( w );
	self giveMaxAmmo( w );
	self switchToWeapon( w );
}

// chosen from the Weapons menu: close the menu first so the weapon switch is not blocked
mm_pick( w )
{
	self mm_close();
	self mm_give( w );
}

mm_maxammo()
{
	if ( !isAlive( self ) )
		return;
	weps = self getWeaponsList();
	for ( i = 0; i < weps.size; i++ )
		self giveMaxAmmo( weps[i] );
}

mm_model_bond()
{
	self detachAll();
	self setModel( "mp_bond_body" );
	self attach( "mp_bond_head", "", false );
}

mm_apply_falldamage()
{
	if ( level.mm.nofall )
	{
		setDvar( "bg_fallDamageMinHeight", 9999 );
		setDvar( "bg_fallDamageMaxHeight", 9999 );
	}
	else
	{
		setDvar( "bg_fallDamageMinHeight", level.mm_fallmin );
		setDvar( "bg_fallDamageMaxHeight", level.mm_fallmax );
	}
}

mm_crosshair_pos()
{
	start = self getEye();
	dir = anglesToForward( self getPlayerAngles() );
	end = start + mm_vs( dir, 6000 );
	trace = bulletTrace( start, end, false, self );
	return trace["position"];
}

mm_explosion( pos, dmg )
{
	playfx( level.mm_fx, pos );
	radiusDamage( pos, 220, dmg, int( dmg / 4 ) );
	earthquake( 0.4, 0.8, pos, 900 );
	physicsExplosionSphere( pos, 300, 150, 1 );
}

mm_statue()
{
	pos = self mm_crosshair_pos();
	if ( distance( pos, self.origin ) > 300 )
	{
		dir = anglesToForward( self getPlayerAngles() );
		pos = self.origin + mm_vs( ( dir[0], dir[1], 0 ), 90 );
	}

	st = spawn( "script_model", pos );
	st setModel( "mp_bond_body" );
	st attach( "mp_bond_head", "", false );
	ang = self getPlayerAngles();
	st.angles = ( 0, ang[1] + 180, 0 );

	level.mm.statues[level.mm.statues.size] = st;
	self iprintlnbold( "Bond statue placed" );
}

mm_remove_statues()
{
	for ( i = 0; i < level.mm.statues.size; i++ )
	{
		if ( isDefined( level.mm.statues[i] ) )
			level.mm.statues[i] delete();
	}
	level.mm.statues = [];
}

mm_drunk_all()
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( isAlive( players[i] ) )
			players[i] shellShock( "default", 10 );
	}
}

mm_fireworks( origin )
{
	for ( i = 0; i < 14; i++ )
	{
		pos = origin + ( randomInt( 600 ) - 300, randomInt( 600 ) - 300, 250 + randomInt( 300 ) );
		playfx( level.mm_fx, pos );
		wait 0.35;
	}
}

mm_launch_all()
{
	restore = !level.mm.nofall;
	if ( restore )
	{
		setDvar( "bg_fallDamageMinHeight", 9999 );
		setDvar( "bg_fallDamageMaxHeight", 9999 );
	}

	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( isAlive( players[i] ) )
			players[i] thread mm_teleport( players[i].origin + ( 0, 0, 700 ) );
	}

	if ( restore )
	{
		wait 8;
		if ( !level.mm.nofall )
			mm_apply_falldamage();
	}
}

mm_add_bots( count )
{
	added = 0;
	for ( i = 0; i < count; i++ )
	{
		bot = addtestclient();
		if ( !isDefined( bot ) )
			continue;
		bot thread maps\mp\gametypes\_dev::TestClient( "autoassign" );
		added++;
	}
	self iprintlnbold( "Bots added: " + added );
}

// teleport a player by linking it to a moving script_origin (the same trick _dev.gsc uses)
mm_teleport( pos )
{
	if ( !isDefined( self ) || !isAlive( self ) )
		return;

	org = spawn( "script_origin", self.origin );
	self linkTo( org );
	org.origin = pos;
	wait 0.05;
	if ( isDefined( self ) )
		self unlink();
	org delete();
}

mm_random_other()
{
	players = getentarray( "player", "classname" );
	others = [];
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] != self && isAlive( players[i] ) )
			others[others.size] = players[i];
	}
	if ( others.size == 0 )
		return undefined;
	return others[randomInt( others.size )];
}

mm_bring_all( who )
{
	dir = anglesToForward( who getPlayerAngles() );
	dir = ( dir[0], dir[1], 0 );
	players = getentarray( "player", "classname" );
	n = 0;
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] == who || !isAlive( players[i] ) )
			continue;
		n++;
		players[i] thread mm_teleport( who.origin + mm_vs( dir, 70 + 50 * n ) + ( 0, 0, 8 ) );
	}
}

mm_freeze_others( who )
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] != who && isAlive( players[i] ) )
			players[i] freezeControls( true );
	}
	wait 5;
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] != who )
			players[i] freezeControls( false );
	}
}

mm_spin_others( who )
{
	for ( t = 0; t < 100; t++ )
	{
		players = getentarray( "player", "classname" );
		for ( i = 0; i < players.size; i++ )
		{
			if ( players[i] != who && isAlive( players[i] ) )
			{
				ang = players[i] getPlayerAngles();
				players[i] setPlayerAngles( ( ang[0], ang[1] + 25, 0 ) );
			}
		}
		wait 0.05;
	}
}

mm_kill_others( who )
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] != who && isAlive( players[i] ) )
			players[i] suicide();
	}
}

mm_nuke_others( who )
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( players[i] != who && isAlive( players[i] ) )
		{
			thread mm_explosion( players[i].origin + ( 0, 0, 20 ), 400 );
			wait 0.1;
		}
	}
}

mm_give_all( w )
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( isAlive( players[i] ) )
			players[i] mm_give( w );
	}
}

mm_bond_all()
{
	players = getentarray( "player", "classname" );
	for ( i = 0; i < players.size; i++ )
	{
		if ( isAlive( players[i] ) )
			players[i] mm_model_bond();
	}
}

mm_roulette_loop()
{
	for ( ;; )
	{
		wait 30;

		if ( !level.mm.roulette )
			continue;

		players = getentarray( "player", "classname" );
		for ( i = 0; i < players.size; i++ )
		{
			if ( !isAlive( players[i] ) )
				continue;
			w = level.mm_weps[randomInt( level.mm_weps.size )];
			players[i] mm_give( w );
		}
		iprintlnbold( "^3Weapon roulette!" );
	}
}
