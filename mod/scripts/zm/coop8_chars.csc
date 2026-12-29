#using scripts\shared\callbacks_shared;
#using scripts\shared\clientfield_shared;
#using scripts\shared\system_shared;
#insert scripts\shared\shared.gsh;
#insert scripts\shared\version.gsh;

#namespace coop8_chars;

#define C8C_NO_EXERTS 40

REGISTER_SYSTEM( "coop8_chars", &__init__, undefined )

function __init__()
{
    clientfield::register( "allplayers", "coop8_char", VERSION_SHIP, 6, "int", &char_changed, !CF_HOST_ONLY, !CF_CALLBACK_ZERO_ON_NEW_ENT );
    callback::on_localclient_connect( &five_report );
}

function five_report( localClientNum )
{
    level notify( "c8_five_report" + localClientNum );
    level endon( "c8_five_report" + localClientNum );
    model = CreateUIModel( GetUIModelForController( localClientNum ), "coop8FiveRows" );
    SetUIModelValue( model, "" );
    while ( true )
    {
        body = GetCharacterBodyModel( 43, 0, CurrentSessionMode() );
        yes = "";
        if ( IsDefined( body ) && body == "c8_five_castro_body_fix2" )
            yes = GetDvarString( "mapname" );
        SetUIModelValue( model, yes );
        wait 1;
    }
}

function portrait( id )
{
    switch ( id )
    {
        case 1: return "uie_t7_zm_hud_score_char3_old";
        case 2: return "uie_t7_zm_hud_score_char1_old";
        case 3: return "uie_t7_zm_hud_score_char4_old";
        case 4: return "uie_t7_zm_hud_score_char2_old";
        case 5: return "uie_t7_zm_hud_score_char3";
        case 6: return "uie_t7_zm_hud_score_char1";
        case 7: return "uie_t7_zm_hud_score_char4";
        case 8: return "uie_t7_zm_hud_score_char2";
        case 9: return "uie_t7_zm_hud_score_char3";
        case 10: return "uie_t7_zm_hud_score_char1";
        case 11: return "uie_t7_zm_hud_score_char2";
        case 12: return "uie_t7_zm_hud_score_char1";
        case 13: return "uie_t7_zm_hud_score_char2";
        case 14: return "uie_t7_zm_hud_score_char8";
        case 15: return "uie_t7_zm_hud_score_char6";
        case 16: return "uie_t7_zm_hud_score_char5";
        case 17: return "uie_t7_zm_hud_score_char7";
        case 26: return "c8_five_score_jfk";
        case 27: return "c8_five_score_nixon";
        case 28: return "c8_five_score_mcnamara";
        case 29: return "c8_five_score_castro";
    }
    return undefined;
}

function char_changed( localClientNum, oldVal, newVal, bNewEnt, bInitialSnap, fieldName, bWasTimeJump )
{

    self thread five_exerts( newVal >= 26 && newVal <= 29 );
    pick = "";
    if ( newVal >= 26 && newVal <= 29 )
        pick = portrait( newVal );
    SetUIModelValue( CreateUIModel( GetUIModelForController( localClientNum ), "coop8PortraitPick." + self GetEntityNumber() ), pick );
    if ( pick != "" )
        return;
    if ( IsDefined( oldVal ) && oldVal >= 26 && oldVal <= 29 && newVal == 0 )
        return;
    image = portrait( newVal );
    if ( !IsDefined( image ) )
    {

        if ( !IsDefined( oldVal ) || !IsDefined( portrait( oldVal ) ) )
            return;
        image = "";
    }
    model = CreateUIModel( GetUIModelForController( localClientNum ), "coop8Portrait." + self GetEntityNumber() );
    SetUIModelValue( model, image );
}

function five_exerts( worn )
{
    self notify( "c8_five_exerts" );
    self endon( "c8_five_exerts" );
    self endon( "entityshutdown" );
    if ( !worn )
    {
        if ( IsDefined( self.coop8_exert_was ) )
            self.player_exert_id = self.coop8_exert_was;
        self.coop8_exert_was = undefined;
        return;
    }
    self notify( "trnz_exert_voice" );
    if ( !IsDefined( level.exert_sounds ) )
        level.exert_sounds = [];
    if ( !IsDefined( level.exert_sounds[C8C_NO_EXERTS] ) )
        level.exert_sounds[C8C_NO_EXERTS] = [];
    while ( true )
    {
        if ( !IsDefined( self.player_exert_id ) || self.player_exert_id != C8C_NO_EXERTS )
        {
            if ( IsDefined( self.player_exert_id ) )
                self.coop8_exert_was = self.player_exert_id;
            self.player_exert_id = C8C_NO_EXERTS;
        }
        wait 0.25;
    }
}
