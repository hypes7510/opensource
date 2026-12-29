#namespace coop8_hud;

function prompt_background( player, y, width, height )
{
    background = NewClientHudElem( player );
    background.horzAlign = "center";
    background.vertAlign = "middle";
    background.alignX = "center";
    background.alignY = "middle";
    background.y = y;
    background.color = ( 0, 0, 0 );
    background.foreground = true;
    background.hideWhenInMenu = true;
    background.archived = false;
    background.sort = 14;
    background.alpha = 0;
    background SetShader( "white", width, height );
    return background;
}
