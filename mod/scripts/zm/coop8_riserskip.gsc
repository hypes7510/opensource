#using scripts\shared\array_shared;
#insert scripts\shared\shared.gsh;

#namespace coop8_riserskip;

#define RS_MAP "zm_prototype"

function install()
{
    if ( !IsDefined( level.script ) || level.script != RS_MAP )
        return;
    if ( IsDefined( level.zm_custom_spawn_location_selection ) )
        return;
    level.coop8_riserskip_avoided = 0;
    level.zm_custom_spawn_location_selection = &pick_spot;
}

function pick_spot( spots )
{
    pick = array::random( spots );
    if ( IS_TRUE( level.coop8_riserskip_off ) || !is_bad( pick ) )
        return pick;
    ok = [];
    foreach ( s in spots )
    {
        if ( !is_bad( s ) )
            ok[ ok.size ] = s;
    }
    if ( !ok.size )
        return pick;
    level.coop8_riserskip_avoided++;
    return array::random( ok );
}

function is_bad( s )
{
    if ( !IsDefined( s.coop8_rs_bad ) )
    {
        s.coop8_rs_bad = IsDefined( s.origin ) && ( Distance2DSquared( s.origin, ( -1317.6, -947.4, 0 ) ) < 16 ||
            Distance2DSquared( s.origin, ( -738.4, -249, 0 ) ) < 16 );
    }
    return s.coop8_rs_bad;
}
