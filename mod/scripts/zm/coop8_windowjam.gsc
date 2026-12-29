#insert scripts\shared\shared.gsh;

#namespace coop8_windowjam;

#define WJ_MAP "zm_moon"
#define WJ_STUCK_MS 4000
#define WJ_PROGRESS 16
#define WJ_AT_SPOT 24
#define WJ_ENTRANCE_RADIUS 128
#define WJ_SPOT_RADIUS 8

function install()
{
    if ( !IsDefined( level.script ) || level.script != WJ_MAP )
        return;
    level.coop8_windowjam_swaps = 0;
    level thread watch();
}

function watch()
{
    level endon( "end_game" );
    while ( true )
    {
        wait 1;
        if ( IS_TRUE( level.coop8_windowjam_off ) || !IsDefined( level.zombie_team ) )
            continue;
        zombies = GetAITeamArray( level.zombie_team );
        foreach ( z in zombies )
        {
            if ( !is_stuck_holder( z ) )
                continue;
            give_spot_away( z, zombies );
        }
    }
}

function is_stuck_holder( z )
{
    if ( !IsDefined( z ) || !IsAlive( z ) || IS_TRUE( z.completed_emerging_into_playable_area ) )
        return false;
    if ( !IsDefined( z.attacking_node ) || !IsDefined( z.attacking_spot_index ) || !IsDefined( z.attacking_spot ) )
    {
        z.coop8_wj_t = undefined;
        return false;
    }
    if ( IS_TRUE( z.at_entrance_tear_spot ) || IS_TRUE( z.isInMantleAction ) || IS_TRUE( z.barricade_enter ) )
    {
        z.coop8_wj_t = undefined;
        return false;
    }
    d = Distance( z.origin, z.attacking_spot );
    if ( d <= WJ_AT_SPOT )
    {
        z.coop8_wj_t = undefined;
        return false;
    }
    if ( !IsDefined( z.coop8_wj_t ) || z.coop8_wj_n !== z.attacking_node || z.coop8_wj_i !== z.attacking_spot_index || d < z.coop8_wj_d - WJ_PROGRESS )
    {
        z.coop8_wj_t = GetTime();
        z.coop8_wj_d = d;
        z.coop8_wj_n = z.attacking_node;
        z.coop8_wj_i = z.attacking_spot_index;
        return false;
    }
    return GetTime() - z.coop8_wj_t >= WJ_STUCK_MS;
}

function give_spot_away( z, zombies )
{
    node = z.attacking_node;
    idx = z.attacking_spot_index;
    spot = z.attacking_spot;
    best = undefined;
    bd = Distance( z.origin, spot ) - WJ_PROGRESS;
    foreach ( w in zombies )
    {
        if ( !IsDefined( w ) || !IsAlive( w ) || w == z || IS_TRUE( w.completed_emerging_into_playable_area ) )
            continue;
        if ( w.first_node !== node || IsDefined( w.attacking_spot_index ) || !IS_TRUE( w.got_to_entrance ) || IS_TRUE( w.isInMantleAction ) )
            continue;
        wd = Distance( w.origin, spot );
        if ( wd < bd )
        {
            best = w;
            bd = wd;
        }
    }
    if ( !IsDefined( best ) )
    {
        z.coop8_wj_t = GetTime();
        return;
    }

    z.attacking_node = undefined;
    z.attacking_spot_index = undefined;
    z.attacking_spot = undefined;
    z.at_entrance_tear_spot = false;
    z.coop8_wj_t = undefined;
    z.goalradius = WJ_ENTRANCE_RADIUS;
    z SetGoal( node.origin );

    node.attack_spots_taken[ idx ] = true;
    best.attacking_node = node;
    best.attacking_spot_index = idx;
    best.attacking_spot = spot;
    best.at_entrance_tear_spot = false;
    best.coop8_wj_t = undefined;
    best.goalradius = WJ_SPOT_RADIUS;
    best SetGoal( spot );
    level.coop8_windowjam_swaps++;
}
