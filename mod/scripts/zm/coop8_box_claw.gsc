#using scripts\shared\clientfield_shared;

#precache( "xanim", "coop8_box_claw" );
#precache( "xanim", "coop8_box_zombie_hold" );
#precache( "xanim", "coop8_box_zombie_struggle" );
#precache( "xanim", "coop8_box_zombie_strain" );
#precache( "xanim", "coop8_box_zombie_yank" );
#precache( "xanim", "coop8_box_zombie_letgo" );
#precache( "xanim", "coop8_box_reach" );
#precache( "xanim", "coop8_box_player_hold" );
#precache( "xanim", "coop8_box_player_tug" );
#using_animtree( "coop8_box" );
#namespace coop8_box_claw;

function play()
{

    zombie_emerge = %coop8_box_claw;
    zombie_hold = %coop8_box_zombie_hold;
    zombie_struggle = %coop8_box_zombie_struggle;
    zombie_strain = %coop8_box_zombie_strain;
    zombie_yank = %coop8_box_zombie_yank;
    zombie_release = %coop8_box_zombie_letgo;
    client_reach = %coop8_box_reach;
    client_hold = %coop8_box_player_hold;
    client_tug = %coop8_box_player_tug;
    set_state( 1 );
}

function hold()
{
    set_state( 2 );
}

function release()
{
    set_state( 3 );
}

function struggle()
{
    set_state( 4 );
}

function yank()
{
    set_state( 5 );
    self endon( "coop8_box_claw_state" );
    self endon( "death" );
    wait 0.35;
    self clientfield::set( "coop8_box_claw_state", 4 );
}

function drag()
{
    set_state( 5 );
}

function set_state( state )
{

    self notify( "coop8_box_claw_state" );
    self clientfield::set( "coop8_box_claw_state", state );
}
