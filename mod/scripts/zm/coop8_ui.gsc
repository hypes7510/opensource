#using scripts\shared\callbacks_shared;
#using scripts\shared\util_shared;
#namespace coop8_ui;

function register()
{
    if ( IsDefined( level.coop8_ui_registered ) ) return level.coop8_ui_registered;
    level.coop8_ui_registered = false;
    if ( IsDefined( level._clientSys ) && level._clientSys.size >= 32 )
    {
        IPrintLn( "VIIIPlay UI unavailable: all 32 client systems are in use." );
        return false;
    }
    if ( IsDefined( level._clientSys ) && IsDefined( level._clientSys["coop8_ui"] ) )
    {
        IPrintLn( "VIIIPlay UI unavailable: client system name already registered." );
        return false;
    }
    util::registerClientSys( "coop8_ui" );
    if ( !IsDefined( level._clientSys ) || !IsDefined( level._clientSys["coop8_ui"] ) ||
        !IsDefined( level._clientSys["coop8_ui"].sysID ) ) return false;
    level.coop8_ui_registered = true;
    callback::on_connect( &replay );
    callback::on_spawned( &replay );
    return true;
}

function channel_index( name )
{
    if ( name == "coop8_perk_mask" ) return 0;
    if ( name == "coop8_box_qte" ) return 1;
    if ( name == "coop8_box_tier_roll" ) return 2;
    if ( name == "coop8_picker_request" ) return 3;
    if ( name == "coop8_pap_rank" ) return 3;
    return -1;
}

function channel_limit( index )
{
    if ( index == 0 ) return 65535;
    if ( index == 1 ) return 16383;
    if ( index == 2 ) return 31;
    if ( index == 3 ) return 31;
    return -1;
}

function initialize_owner()
{
    if ( IsDefined( self.coop8_ui_values ) ) return;
    self.coop8_ui_values = [];
    for ( i = 0; i < 4; i++ ) self.coop8_ui_values[i] = 0;
}

function set( name, value )
{
    index = channel_index( name );
    if ( !IsDefined( self ) || !IsPlayer( self ) || index < 0 || !IsInt( value ) ||
        value < 0 || value > channel_limit( index ) ) return false;
    if ( !IsDefined( level.coop8_ui_registered ) || !level.coop8_ui_registered ) return false;
    self initialize_owner();
    if ( name == "coop8_picker_request" )
    {
        if ( value > 7 ) return false;
        value += Int( self.coop8_ui_values[3] / 8 ) * 8;
    }
    else if ( name == "coop8_pap_rank" )
    {
        if ( value > 3 ) return false;
        value = self.coop8_ui_values[3] % 8 + value * 8;
    }
    self.coop8_ui_values[index] = value;
    return self publish( false );
}

function publish( force )
{
    if ( !IsDefined( self ) || !IsPlayer( self ) ||
        !IsDefined( level.coop8_ui_registered ) || !level.coop8_ui_registered ) return false;
    self initialize_owner();
    values = self.coop8_ui_values;
    encoded = values[0] + "," + values[1] + "," + values[2] + "," + values[3];
    if ( !force && IsDefined( self.coop8_ui_last_sent ) && self.coop8_ui_last_sent == encoded ) return true;

    util::setClientSysState( "coop8_ui", encoded, self );
    self.coop8_ui_last_sent = encoded;
    return true;
}

function replay()
{

    self publish( true );
}
