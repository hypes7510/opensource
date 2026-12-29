#using scripts\shared\clientfield_shared;
#using scripts\shared\system_shared;
#insert scripts\shared\shared.gsh;
#insert scripts\shared\version.gsh;

#namespace coop8_gums;

REGISTER_SYSTEM( "coop8_gums", &__init__, undefined )

#define GUM_COUNT 7

function __init__()
{
    for ( k = 0; k < GUM_COUNT; k++ )
        clientfield::register( "world", "coop8_gum_idx" + k, VERSION_SHIP, 8, "int", &idx_changed, !CF_HOST_ONLY, !CF_CALLBACK_ZERO_ON_NEW_ENT );
}

function slot_kind( slot )
{
    switch ( slot )
    {
        case 1: return "activated";
        case 3: return "activated";
        case 4: return "activated";
    }
    return "time";
}

function slot_rarity( slot )
{
    switch ( slot )
    {
        case 0: return 4;
        case 1: return 4;
        case 3: return 1;
        case 4: return 1;
        case 5: return 3;
    }
    return 2;
}

function idx_changed( localClientNum, oldVal, newVal, bNewEnt, bInitialSnap, fieldName, bWasTimeJump )
{
    slot = Int( GetSubStr( fieldName, 13 ) );
    model = CreateUIModel( GetUIModelForController( localClientNum ), "hudItems.coop8GumIdx" + slot );
    SetUIModelValue( model, newVal );
    if ( newVal > 0 )
        level thread map_row( newVal, slot );
}

function map_row( index, slot )
{
    while ( !IsDefined( level.bgb_item_index_to_name ) || !IsDefined( level.bgb ) )
        wait 0.1;
    if ( !IsDefined( level.coop8_gum_mapped ) )
        level.coop8_gum_mapped = [];

    if ( IsDefined( level.bgb_item_index_to_name[index] ) && !IS_TRUE( level.coop8_gum_mapped[index] ) )
        return;
    limit_type = slot_kind( slot );
    rarity = slot_rarity( slot );
    best = undefined;
    foreach ( name in GetArrayKeys( level.bgb ) )
    {
        gum = level.bgb[name];
        if ( !IsDefined( gum.limit_type ) || gum.limit_type != limit_type )
            continue;
        if ( !IsDefined( best ) )
            best = name;
        if ( IsDefined( gum.rarity ) && gum.rarity == rarity )
        {
            best = name;
            break;
        }
    }
    if ( !IsDefined( best ) )
    {
        keys = GetArrayKeys( level.bgb );
        if ( keys.size )
            best = keys[0];
    }
    if ( IsDefined( best ) )
    {
        level.bgb_item_index_to_name[index] = best;
        level.coop8_gum_mapped[index] = true;
    }
}
