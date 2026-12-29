#using scripts\shared\array_shared;
#using scripts\shared\flag_shared;
#using scripts\zm\_zm_utility;
#insert scripts\shared\shared.gsh;

#namespace coop8_spawnweight;

#define SW_SKIP_MAP			"zm_transit_1to1"
#define SW_FLOOR			0.15
#define SW_ADJ				0.5
#define SW_REFRESH			0.5
#define SW_PLAYERS_PER_FRAME	16
#define SW_ZONESCAN_FRESH_MS	2000

function install()
{
	if ( IsDefined( level.script ) && level.script == SW_SKIP_MAP )
	{
		return;
	}
	if ( IS_TRUE( level.coop8_spawnweight_installed ) )
	{
		return;
	}
	level endon( "end_game" );

	while ( !IsDefined( level.zones ) || !IsDefined( level.zone_keys ) || !IsDefined( level.zm_loc_types ) )
	{
		wait 0.5;
	}
	level flag::wait_till( "zones_initialized" );

	if ( IS_TRUE( level.coop8_spawnweight_installed ) )
	{
		return;
	}
	level.coop8_spawnweight_installed = true;
	level.coop8_spawnweight_picks = 0;
	level.coop8_spawnweight_fallbacks = 0;
	level.coop8_spawnweight_w = [];

	level.coop8_spawnweight_prev = level.zm_custom_spawn_location_selection;
	level.zm_custom_spawn_location_selection = &pick_spot;
	level thread refresh_loop();
}

function refresh_loop()
{
	level endon( "end_game" );
	n_last_pass = -1;
	while ( true )
	{
		if ( GetDvarInt( "coop8_spawn_weight", 1 ) != 0 )
		{
			b_zonescan = IS_TRUE( level.coop8_zonescan_on ) && IsDefined( level.coop8_zonescan_pass ) &&
				IsDefined( level.coop8_zonescan_humans ) && IsDefined( level.coop8_zonescan_time ) &&
				( GetTime() - level.coop8_zonescan_time ) < SW_ZONESCAN_FRESH_MS;
			if ( b_zonescan )
			{
				if ( level.coop8_zonescan_pass != n_last_pass )
				{
					n_last_pass = level.coop8_zonescan_pass;
					level.coop8_spawnweight_w = build_weights( level.coop8_zonescan_humans );
				}
			}
			else
			{
				n_last_pass = -1;
				a_humans = walk_humans();
				level.coop8_spawnweight_w = build_weights( a_humans );
			}
		}
		wait SW_REFRESH;
	}
}

function walk_humans()
{
	a_humans = [];
	players = GetPlayers();
	n_choke = 0;
	for ( i = 0; i < players.size; i++ )
	{
		if ( n_choke >= SW_PLAYERS_PER_FRAME )
		{
			n_choke = 0;
			WAIT_SERVER_FRAME;
		}
		player = players[i];
		if ( !IsDefined( player ) || player.sessionstate == "spectator" || player IsTestClient() )
		{
			continue;
		}
		n_choke++;
		str_zone = player zm_utility::get_current_zone();
		if ( !IsDefined( str_zone ) )
		{
			continue;
		}
		if ( IsDefined( a_humans[ str_zone ] ) )
		{
			a_humans[ str_zone ]++;
		}
		else
		{
			a_humans[ str_zone ] = 1;
		}
	}
	return a_humans;
}

function build_weights( a_humans )
{
	a_w = [];
	if ( !IsDefined( level.zone_keys ) )
	{
		return a_w;
	}
	foreach ( str_zone in level.zone_keys )
	{
		zone = level.zones[ str_zone ];
		if ( !IsDefined( zone ) || !IS_TRUE( zone.is_enabled ) )
		{
			continue;
		}
		f_w = SW_FLOOR;
		if ( IsDefined( a_humans[ str_zone ] ) )
		{
			f_w += a_humans[ str_zone ];
		}
		if ( IsDefined( zone.adjacent_zones ) )
		{
			foreach ( str_adj, s_adj in zone.adjacent_zones )
			{
				if ( !IS_TRUE( s_adj.is_connected ) )
				{
					continue;
				}
				if ( IsDefined( a_humans[ str_adj ] ) )
				{
					f_w += SW_ADJ * a_humans[ str_adj ];
				}
			}
		}
		a_w[ str_zone ] = f_w;
	}
	return a_w;
}

function pick_spot( spots )
{
	if ( GetDvarInt( "coop8_spawn_weight", 1 ) == 0 )
	{
		return pick_prev( spots );
	}
	if ( !IsDefined( spots ) || spots.size < 1 || !IsDefined( level.coop8_spawnweight_w ) || level.coop8_spawnweight_w.size < 1 )
	{
		level.coop8_spawnweight_fallbacks++;
		return pick_prev( spots );
	}

	a_w = level.coop8_spawnweight_w;
	a_zone_seen = [];
	a_zone_list = [];
	n_nozone = 0;
	foreach ( s in spots )
	{
		if ( !IsDefined( s ) )
		{
			continue;
		}
		if ( !IsDefined( s.zone_name ) )
		{
			n_nozone++;
			continue;
		}
		if ( !IsDefined( a_zone_seen[ s.zone_name ] ) )
		{
			a_zone_seen[ s.zone_name ] = true;
			a_zone_list[ a_zone_list.size ] = s.zone_name;
		}
	}

	if ( n_nozone > 0 && ( !a_zone_list.size || RandomInt( spots.size ) < n_nozone ) )
	{
		a_cand = [];
		foreach ( s in spots )
		{
			if ( IsDefined( s ) && !IsDefined( s.zone_name ) )
			{
				a_cand[ a_cand.size ] = s;
			}
		}
		return pick_from( a_cand, spots );
	}
	if ( !a_zone_list.size )
	{
		level.coop8_spawnweight_fallbacks++;
		return pick_prev( spots );
	}

	f_total = 0;
	foreach ( str_zone in a_zone_list )
	{
		f_total += zone_weight( a_w, str_zone );
	}
	if ( f_total <= 0 )
	{
		level.coop8_spawnweight_fallbacks++;
		return pick_prev( spots );
	}

	f_r = RandomFloat( f_total );
	str_pick = a_zone_list[ a_zone_list.size - 1 ];
	foreach ( str_zone in a_zone_list )
	{
		f_zw = zone_weight( a_w, str_zone );
		if ( f_r < f_zw )
		{
			str_pick = str_zone;
			break;
		}
		f_r -= f_zw;
	}

	a_cand = [];
	foreach ( s in spots )
	{
		if ( IsDefined( s ) && IsDefined( s.zone_name ) && s.zone_name == str_pick )
		{
			a_cand[ a_cand.size ] = s;
		}
	}
	return pick_from( a_cand, spots );
}

function zone_weight( a_w, str_zone )
{
	if ( IsDefined( a_w[ str_zone ] ) )
	{
		return a_w[ str_zone ];
	}
	return SW_FLOOR;
}

function pick_from( a_cand, spots )
{
	if ( !a_cand.size )
	{
		level.coop8_spawnweight_fallbacks++;
		return pick_prev( spots );
	}
	level.coop8_spawnweight_picks++;
	if ( IsDefined( level.coop8_spawnweight_prev ) )
	{
		spot = [[ level.coop8_spawnweight_prev ]]( a_cand );
		if ( IsDefined( spot ) )
		{
			return spot;
		}
	}
	return array::random( a_cand );
}

function pick_prev( spots )
{
	if ( IsDefined( level.coop8_spawnweight_prev ) )
	{
		return [[ level.coop8_spawnweight_prev ]]( spots );
	}
	return array::random( spots );
}
