#namespace coop8_rounds;

#define COOP8_ROUND_EXTRA 1.07

#define COOP8_EARLY_LAST 10
#define COOP8_EARLY_START 0.60
#define COOP8_EARLY_STEP 0.04

#define COOP8_OVER8_PCT_DEFAULT 25
#define COOP8_PARTY_MAX 16

function scale_count( baseline, players, n_round )
{
    if ( players < 1 ) players = 1;
    if ( players > COOP8_PARTY_MAX ) players = COOP8_PARTY_MAX;
    party = players;
    extra = 0;
    if ( party > 8 )
    {
        pct = GetDvarInt( "coop8_round_over8_pct", COOP8_OVER8_PCT_DEFAULT );
        if ( pct < 0 ) pct = 0;
        if ( pct > 100 ) pct = 100;
        extra = ( party - 8 ) * pct / 100.0;
        party = 8;
    }
    scaled = baseline;
    if ( party > 2 )
        scaled = baseline * party / 2.0;
    scaled = scaled + baseline * extra;
    scaled = scaled * COOP8_ROUND_EXTRA;
    if ( isdefined( n_round ) && n_round >= 1 && n_round <= COOP8_EARLY_LAST )
        scaled = scaled * ( COOP8_EARLY_START + COOP8_EARLY_STEP * ( n_round - 1 ) );
    count = int( scaled );
    if ( count < scaled ) count++;
    if ( count < 1 ) count = 1;
    SetDvar( "coop8_round_players", players );
    SetDvar( "coop8_round_baseline", baseline );
    SetDvar( "coop8_round_zombies", count );
    return count;
}
