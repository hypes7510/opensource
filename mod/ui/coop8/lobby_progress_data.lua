CoD.Coop8Progress=CoD.Coop8Progress or {}
local P=CoD.Coop8Progress
if P.PERKS then return P end

P.PERKS={
    {key='board',name='BOARDS',rgb={0.69,0.52,0.33},
     earn='Rebuild 74 boards in round 10+ (over matches)',lose='A round with no rebuilds',does='Your boards come back metal and last longer'},
    {key='revive',name='QUICK REVIVE',rgb={0.27,0.59,1},
     earn='17 revives in one match',lose='One failed revive',does='You revive twice as fast'},
    {key='multikill_headshots',name='HEADSHOTS',rgb={0.9,0.24,0.24},
     earn='5 times: 2 headshot kills at once',lose='25 kills without a headshot',does='Double headshot damage, heads pop'},
    {key='cash_back',name='CASH BACK',rgb={0.24,0.78,0.35},
     earn='50 perks, then prone after 15 drinks',lose='Not going prone after a drink',does='+1000 points every perk you drink'},
    {key='insta_kill',name='INSTA-KILL',rgb={0.94,0.94,0.94},
     earn='Twice: no kills during an Insta-Kill',lose='A zombie hits you during one',does='Zombies die on touch during Insta-Kill'},
    {key='jugg',name='JUGGERNOG +',rgb={0.92,0.31,0.16},
     earn='Go down in round 1 or 2, three times',lose='Reaching round 15',does='+90 max health'},
    {key='carpenter',name='CARPENTER',rgb={0.84,0.69,0.39},
     earn='Kill a zombie outside during a Carpenter',lose='A Carpenter with no outside kill',does='Carpenter puts back metal boards'},
    {key='perk_lose',name='PERK KEEPER',rgb={0.67,0.35,0.9},
     earn='4 perks by round 6, in 3 matches',lose='Buying a perk the round you got it',does='Keep your perks when you go down'},
    {key='pistol_points',name='PISTOL POINTS',rgb={0.94,0.75,0.16},
     earn='After 8 kills, a kill at 25% accuracy or less',lose='A kill with accuracy over 25%',does='Double points for pistol kills'},
    {key='double_points',name='HALF PRICE',rgb={1,0.86,0.24},
     earn='Earn 2500 points in one Double Points',lose='Earning points during Double Points',does='Everything half price during Double Points'},
    {key='sniper',name='SNIPER POINTS',rgb={0.16,0.78,0.78},
     earn='5 sniper kills from 800+ in one round',lose='3 sniper misses in a row',does='+300 points per sniper kill'},
    {key='box_weapon',name='TEDDY BOX',rgb={0.94,0.47,0.71},
     earn='5 box weapons in a row before round 10',lose='Round 10',does='Your own teddy; better box weapons'},
    {key='nube',name='NUBE',rgb={0.35,0.9,1},
     earn='Under round 10: 5 plain kills, buy the Olympia',lose='Round 10',does='Olympia (or cheapest wall gun) gives a Ray Gun'},
}

local GOLD={1,0.78,0.25}

local function one(id,name,short,key,steps)
    return {id=id,name=name,short=short,on='img_viiiplay_ee_'..key..'_on',off='img_viiiplay_ee_'..key..'_off',
        sides={{bit=1,name='DONE',rgb=GOLD,steps=steps}}}
end
P.EE={
    {id='zm_transit_1to1',name='TRANZIT',short='TRANZIT',on='img_viiiplay_ee_tranzit_on',off='img_viiiplay_ee_tranzit_off',
     sides={{bit=1,name='MAXIS',short='MAXIS',rgb={0.27,0.59,1},steps=3},{bit=2,name='RICHTOFEN',short='RICH',rgb={1,0.55,0.12},steps=3}}},
    one('zm_zod','SHADOWS OF EVIL','SHADOWS','zod',14),
    one('zm_castle','DER EISENDRACHE','EISENDRACHE','castle',13),
    one('zm_island','ZETSUBOU NO SHIMA','ZETSUBOU','island',10),
    one('zm_stalingrad','GOROD KROVI','GOROD KROVI','stalingrad',10),
    one('zm_genesis','REVELATIONS','REVELATIONS','genesis',13),
    one('zm_cosmodrome','ASCENSION','ASCENSION','cosmodrome',6),
    one('zm_temple','SHANGRI-LA','SHANGRI-LA','temple',9),
    one('zm_moon','MOON','MOON','moon',12),
    one('zm_tomb','ORIGINS','ORIGINS','tomb',8),
}

local function bit(n,i) return math.floor((tonumber(n) or 0)/(2^i))%2==1 end
P.bit=bit

function P.sideState(r,ee,k)
    local side=ee.sides[k]
    local bits=(r and r.ee and r.ee[ee.id]) or 0
    local done=bit(bits,math.floor(math.log(side.bit)/math.log(2)+0.5))
    if done then return true,1 end
    local st=r and r.step and r.step[ee.id]
    local n=0
    if st then
        local a,b=string.match(st,'^(%d+)%.?(%d*)$')
        n=tonumber(k==2 and b or a) or 0
    end
    local total=side.steps or 1
    if n>=total then n=total-1 end
    return false,(total>0) and (n/total) or 0
end

function P.pulseFor(frac)
    local f=math.max(0,math.min(1,frac or 0))
    return 0.10+0.35*f,0.45+0.55*f,math.floor(1600-1150*f)
end

function P.parse(rec)
    if type(rec)~='string' or string.sub(rec,1,3)~='v1|' then return nil end
    local r={aw=0,ee={},step={},rev=0}
    for k,v in string.gmatch(rec,'(%w+)=([^|]*)') do
        if k=='aw' then r.aw=tonumber(v) or 0
        elseif k=='rev' then r.rev=tonumber(v) or 0
        elseif k=='ee' then

            for entry in string.gmatch(v,'[^,]+') do
                local id,b,st=string.match(entry,'^([%w_]+):(%d+):?([%d%.]*)$')
                if id then
                    r.ee[id]=tonumber(b)
                    if st and st~='' then r.step[id]=st end
                end
            end
        end
    end
    return r
end

function P.active(r,i) return r~=nil and bit(r.aw,i-1) end
function P.count(r)
    local n=0
    for i=1,#P.PERKS do if P.active(r,i) then n=n+1 end end
    return n
end
return P
