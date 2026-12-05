// Stage 1 test: proves the hook, the script slot and the padding work before the full menu goes in.
init()
{
	level thread mm_test_connect();
}

mm_test_connect()
{
	for ( ;; )
	{
		level waittill( "connected", player );
		player thread mm_test_player();
	}
}

mm_test_player()
{
	self endon( "disconnect" );

	self waittill( "spawned_player" );
	wait 2;
	self iprintlnbold( "^3Mod hook OK - stage 1 works" );
}
