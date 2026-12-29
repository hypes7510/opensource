#insert scripts\zm\coop8_build.gsh;
#namespace coop8_viewhands;

function resolve( player )
{
    if ( IsDefined( level.player_viewmodel ) && compatible( level.player_viewmodel ) )
    {
        trace_selection( player, "map_viewmodel_override", undefined, level.player_viewmodel );
        return level.player_viewmodel;
    }
    body = player GetCharacterBodyModel();

    current_body = IsDefined( body ) && IsString( body ) &&
        ( !IsDefined( player.model ) || !IsString( player.model ) || player.model == "" || player.model == body );

    candidate = player GetCharacterBodyModel( 1 );
    if ( current_body && compatible( candidate ) )
    {
        trace_selection( player, "validated_current_character_candidate", candidate, candidate );
        return candidate;
    }
    model = undefined;
    if ( current_body ) model = from_body( body );
    if ( compatible( model ) )
    {
        trace_selection( player, "character_body_mapping", candidate, model );
        return model;
    }
    trace_selection( player, "native_viewmodel_unmatched_arms", candidate, undefined );
    return undefined;
}

function trace_selection( player, reason, candidate, selected )
{
    if ( !COOP8_DEVELOPMENT_BUILD ) return;
    candidate_name = "unavailable";
    selected_name = "native_viewmodel";
    if ( IsDefined( candidate ) && IsString( candidate ) ) candidate_name = candidate;
    if ( IsDefined( selected ) && IsString( selected ) ) selected_name = selected;
    player.coop8_box_hands_trace = reason + ";candidate=" + candidate_name + ";selected=" + selected_name;
    SetDvar( "coop8_box_hands_trace", player.coop8_box_hands_trace );
}

function from_body( body )
{
    if ( !IsDefined( body ) || !IsString( body ) ) return undefined;
    switch ( body )
    {
        case "c_t7_mp_warrior_mpc_body1": return "c_t7_mp_warrior_viewarms1";
        case "c_t7_mp_warrior_mpc_body1_skin1": return "c_t7_mp_warrior_viewarms1_skin1";
        case "c_t7_mp_warrior_mpc_body1_skin2": return "c_t7_mp_warrior_viewarms1_skin2";
        case "c_t7_mp_warrior_mpc_body1_skin3": return "c_t7_mp_warrior_viewarms1_skin3";
        case "c_t7_mp_warrior_mpc_body1_skin4": return "c_t7_mp_warrior_viewarms1_skin4";
        case "c_t7_mp_warrior_mpc_body1_skin5": return "c_t7_mp_warrior_viewarms1_skin5";
        case "c_t7_mp_warrior_mpc_body2": return "c_t7_mp_warrior_viewarms2";
        case "c_t7_mp_warrior_mpc_body2_skin1": return "c_t7_mp_warrior_viewarms2_skin1";
        case "c_t7_mp_warrior_mpc_body2_skin2": return "c_t7_mp_warrior_viewarms2_skin2";
        case "c_t7_mp_warrior_mpc_body2_skin3": return "c_t7_mp_warrior_viewarms2_skin3";
        case "c_t7_mp_warrior_mpc_body2_skin4": return "c_t7_mp_warrior_viewarms2_skin4";
        case "c_t7_mp_warrior_mpc_body2_skin5": return "c_t7_mp_warrior_viewarms2_skin5";
    }
    return undefined;
}

function compatible( model )
{
    if ( !IsDefined( model ) || !IsString( model ) || model == "" ) return false;
    count = GetNumParts( model );
    if ( !IsDefined( count ) || count < 30 ) return false;
    parts = [];
    for ( i = 0; i < count; i++ )
    {
        part = ToLower( GetPartName( model, i ) );
        parts[part] = true;
    }

    if ( IsDefined( parts["j_hip_le"] ) ) return false;
    if ( IsDefined( parts["j_hip_ri"] ) ) return false;
    if ( IsDefined( parts["j_knee_le"] ) ) return false;
    if ( IsDefined( parts["j_knee_ri"] ) ) return false;
    if ( IsDefined( parts["j_ankle_le"] ) ) return false;
    if ( IsDefined( parts["j_ankle_ri"] ) ) return false;
    if ( IsDefined( parts["j_spinelower"] ) ) return false;
    if ( IsDefined( parts["j_spineupper"] ) ) return false;
    if ( IsDefined( parts["j_neck"] ) ) return false;
    if ( IsDefined( parts["j_head"] ) ) return false;
    if ( !IsDefined( parts["j_elbow_le"] ) ) return false;
    if ( !IsDefined( parts["j_elbow_ri"] ) ) return false;
    if ( !IsDefined( parts["j_index_le_1"] ) ) return false;
    if ( !IsDefined( parts["j_index_le_2"] ) ) return false;
    if ( !IsDefined( parts["j_index_le_3"] ) ) return false;
    if ( !IsDefined( parts["j_index_ri_1"] ) ) return false;
    if ( !IsDefined( parts["j_index_ri_2"] ) ) return false;
    if ( !IsDefined( parts["j_index_ri_3"] ) ) return false;
    if ( !IsDefined( parts["j_mid_le_1"] ) ) return false;
    if ( !IsDefined( parts["j_mid_le_2"] ) ) return false;
    if ( !IsDefined( parts["j_mid_le_3"] ) ) return false;
    if ( !IsDefined( parts["j_mid_ri_1"] ) ) return false;
    if ( !IsDefined( parts["j_mid_ri_2"] ) ) return false;
    if ( !IsDefined( parts["j_mid_ri_3"] ) ) return false;

    if ( !IsDefined( parts["j_shoulder_le"] ) ) return false;
    if ( !IsDefined( parts["j_shoulder_ri"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_le_1"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_le_2"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_le_3"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_ri_1"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_ri_2"] ) ) return false;
    if ( !IsDefined( parts["j_thumb_ri_3"] ) ) return false;
    if ( !IsDefined( parts["j_wrist_le"] ) ) return false;
    if ( !IsDefined( parts["j_wrist_ri"] ) ) return false;
    return true;
}
