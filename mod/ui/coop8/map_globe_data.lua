local AE,DA='AETHER','DARK AETHER'
local story={}
story.origins={n=1,name='ORIGINS',place='Excavation Site 64, northern France',year='1918',tl=AE,lat=50.0,lon=2.8,sign='tomb',
  text='The Great War, at the dig where Group 935 first broke into the Aether. Giant robots, elemental staffs and the four heroes later called Primis - where the whole cycle starts and is meant to end.'}
story.mob={badge='mob',n=2,name='MOB OF THE DEAD',place='Alcatraz Island, San Francisco',year='1933',tl=AE,lat=37.83,lon=-122.42,view='alcatraz',
  text='Four gangsters break out of the Rock and keep dying on the bridge, trapped in a purgatory loop the Aether built for them. The only way out is to break the cycle.'}
story.nacht={n=3,name='NACHT DER UNTOTEN',place='Airfield bunker, eastern Germany',year='1945',tl=AE,lat=50.6,lon=15.0,sign='prototype',
  text='The first night. Marines from a downed plane hold an abandoned bunker against Group 935\'s escaped test subjects.'}
story.verruckt={n=4,name='VERRUCKT',place='Wittenau Sanitarium, Berlin',year='1945',tl=AE,lat=52.9,lon=12.9,sign='asylum',
  text='Group 935 tested on the patients of this asylum. Marines fight from both wings until the power comes back on and the doors finally open.'}
story.shino={n=5,name='SHI NO NUMA',place='Rising Sun Facility, Japan',year='1945',tl=AE,lat=31.0,lon=130.6,sign='sumpf',
  text='A swamp research outpost. Dempsey, Nikolai, Takeo and Richtofen fight together for the first time after a teleport drops them in the bog.'}
story.riese={n=6,name='DER RIESE',place='Group 935 factory, Breslau',year='1945',tl=AE,lat=51.1,lon=17.0,sign='factory',
  text='Group 935\'s main factory and teleporter hub. Richtofen\'s betrayal of Maxis and Samantha here sends her into the Aether - and starts the war of wills.'}
story.kino={n=7,name='KINO DER TOTEN',place='Group 935 theatre, Berlin',year='1963',tl=AE,lat=52.1,lon=13.9,sign='theater',
  text='A teleport throws the crew from Der Riese into a ruined theatre decades later. The projection room still shows Group 935\'s old experiments.'}
story.five={n=8,name='"FIVE"',place='The Pentagon, Washington D.C.',year='1963',tl=AE,lat=38.87,lon=-77.05,sign='pentagon',
  text='Kennedy, McNamara, Nixon and Castro hold the Pentagon after a teleporter is switched on in the labs beneath it.'}
story.ascension={n=9,name='ASCENSION',place='Soviet Cosmodrome, Kazakhstan',year='1963',tl=AE,lat=45.9,lon=63.3,sign='cosmodrome',
  text='Gersh\'s Ascension Group launches rockets on Element 115. The crew free Gersh from the Aether - and turn their eyes toward the Moon.'}
story.cotd={badge='cotd',n=10,name='CALL OF THE DEAD',place='Arctic coast, Siberia',year='1963',tl=AE,lat=71.5,lon=150,
  text='A film crew on a Siberian shipwreck meet a revived director. Richtofen\'s crew, trapped nearby, guide them to the golden rod they need.'}
story.shangri={n=11,name='SHANGRI-LA',place='Lost temple, Himalayas',year='1963',tl=AE,lat=28.2,lon=86.6,sign='temple',
  text='A hidden temple of Element 115. The crew loop through time to recover the Focusing Stone - the key to Richtofen\'s plan.'}
story.moon={n=12,name='MOON',place='Griffin Station, the Moon',year='1963 - 2025',tl=AE,off='moon',sign='moon',
  text='Richtofen takes Samantha\'s place in the Moon\'s pyramid and becomes the voice of the horde. Maxis fires the rockets - and breaks the Earth.'}
story.nuketown={n=13,name='NUKETOWN ZOMBIES',place='Nevada test site, USA',year='1960s',tl=AE,lat=37.1,lon=-116.0,sign='nuketown',
  text='A mock suburb under a sky of incoming fire. The first missiles from the Moon land here - the moment the Aether war reaches the surface.'}
story.tranzit={n=14,name='TRANZIT',place='Hanford county, Washington, USA',year='c. 2025',tl=AE,lat=46.55,lon=-119.5,sign='transit',view='transit_large',
  text='The world after Moon\'s rockets. Victis ride a robot-driven bus across a ruined county while Maxis and Richtofen bargain for their help.'}
story.depot={marker='tranzit',n=15,name='BUS DEPOT',place='TranZit route, Washington, USA',year='c. 2025',tl=AE,lat=48.2,lon=-121.6,sign='transit',
  text='Where every TranZit run starts: a depot of broken buses, flickering lamps and fog full of Denizens.'}
story.diner={marker='tranzit',n=16,name='DINER',place='TranZit route, Washington, USA',year='c. 2025',tl=AE,lat=44.9,lon=-121.9,sign='transit',
  text='A roadside diner and garage on the TranZit route, a lonely stop between the tunnel and the farm.'}
story.farm={marker='tranzit',n=17,name='FARM',place='TranZit route, Washington, USA',year='c. 2025',tl=AE,lat=44.6,lon=-117.0,sign='transit',
  text='A burned-out farmstead off the TranZit route. Barns, a farmhouse and nowhere left to run.'}
story.town={marker='tranzit',n=18,name='TOWN',place='TranZit route, Washington, USA',year='c. 2025',tl=AE,lat=48.4,lon=-117.3,sign='transit',
  text='The town at the heart of the TranZit route, burning around a bank vault and a broken bar.'}
story.dierise={n=19,name='DIE RISE',place='Shanghai, China',year='c. 2025',tl=AE,lat=31.2,lon=121.5,sign='highrise',view='highrise_large',
  text='Skyscrapers collapsed onto one another after the quakes. Victis climb the wreckage and have to pick a side: Maxis or Richtofen.'}
story.buried={n=20,name='BURIED',place='Angel\'s Crossing, the American West',year='c. 2025',tl=AE,lat=44.2,lon=-119.4,sign='buried',view='buried_large',
  text='A ghost town swallowed by the earth beneath TranZit. Victis finish the job here - and the Aether war ends with one of the doctors in control.'}
story.soe={n=21,name='SHADOWS OF EVIL',place='Morg City',year='1940s',tl=DA,lat=40.7,lon=-74.0,sign='zod',
  text='A noir city dragged into the Shadowman\'s pocket dimension. Four sinners do his bidding until the Keeper shows them who he really is.'}
story.giant={n=22,name='THE GIANT',place='Group 935 factory, Breslau',year='1945',tl=DA,lat=50.5,lon=17.9,sign='factory',
  text='Der Riese again, in a fractured timeline. Primis arrive to stop this world\'s Richtofen and take the first soul for the Summoning Key.'}
story.eisendrache={n=23,name='DER EISENDRACHE',place='Griffin Castle, Austrian Alps',year='1945',tl=DA,lat=47.3,lon=13.1,sign='castle',
  text='Group 935\'s mountain fortress, its rocket aimed at the Moon. Primis awaken the dragon bows and send the Keepers\' device skyward.'}
story.zetsubou={n=24,name='ZETSUBOU NO SHIMA',place='Division 9 island, Pacific',year='1945',tl=DA,lat=27.5,lon=142.0,sign='island',
  text='A Japanese research island overgrown with mutant plants and spiders. Primis dig through the labs for what Division 9 took.'}
story.gorod={n=25,name='GOROD KROVI',place='Stalingrad, USSR',year='1943',tl=DA,lat=48.7,lon=44.5,sign='stalingrad',
  text='A broken timeline where dragons fly over the battle of Stalingrad. Primis fight for the last piece they need to finish the Key.'}
story.revelations={n=26,name='REVELATIONS',place='Fragments of every world',year='Beyond time',tl=DA,off='rift',sign='935',
  text='Pieces of past maps drift together in the Dark Aether. Primis and Ultimis face the Shadowman and the Apothicons - and end the cycle.'}

local ids={}
ids.zm_tomb='origins'
ids.zm_prison='mob'
ids['3373649394']='mob'
ids.zm_prototype='nacht'
ids.zm_asylum='verruckt'
ids.zm_sumpf='shino'
ids.zm_factory_classic='riese'
ids['2064332663']='riese'
ids.zm_der_riese='riese'
ids['2271346839']='riese'
ids.zm_theater='kino'
ids.zm_pentagon='five'
ids['3757218836']='five'
ids.zm_five_1to1='five'
ids.zm_cosmodrome='ascension'
ids.zm_coast='cotd'
ids['2910206016']='cotd'
ids.zm_temple='shangri'
ids.zm_moon='moon'
ids.zm_nuketown='nuketown'
ids.zm_transit='tranzit'
ids.zm_transit_1to1='tranzit'
ids.zm_depot='depot'
ids['1866140702']='depot'
ids.zm_busdepot2='depot'
ids['1204282385']='depot'
ids.zm_vk_tra_sur_busdepot='depot'
ids['3167038116']='depot'
ids.zm_vk_tra_sur_diner='diner'
ids['3554157622']='diner'
ids.zm_farm_hd='farm'
ids['1406022761']='farm'
ids.zm_farmremake='farm'
ids['1116566161']='farm'
ids.zm_vk_tra_sur_farm='farm'
ids['3626955596']='farm'
ids.zm_town_hd='town'
ids['1680193042']='town'
ids.zm_highrise='dierise'
ids.zm_die='dierise'
ids['3435762796']='dierise'
ids.zm_buried='buried'
ids['3834911098']='buried'
ids.zm_wildwest='buried'
ids['3301907097']='buried'
ids.zm_zod='soe'
ids.zm_factory='giant'
ids.zm_castle='eisendrache'
ids.zm_island='zetsubou'
ids.zm_stalingrad='gorod'
ids.zm_genesis='revelations'

local src={}
src.origins={dlc='zm_tomb'}
src.mob={ws='3373649394',gb=6.0}
src.nacht={dlc='zm_prototype'}
src.verruckt={dlc='zm_asylum'}
src.shino={dlc='zm_sumpf'}
src.riese={ws='2064332663',gb=4.5}
src.kino={dlc='zm_theater'}
src.five={ws='3757218836',gb=7.2}
src.ascension={dlc='zm_cosmodrome'}
src.cotd={ws='2910206016',gb=7.4}
src.shangri={dlc='zm_temple'}
src.moon={dlc='zm_moon'}
src.tranzit={pkg='zm_transit_1to1',name='TranZit Remastered'}
src.dierise={ws='3435762796',gb=9.0}
src.buried={ws='3834911098',gb=2.4}
src.soe={dlc='zm_zod'}
src.giant={dlc='zm_factory'}
src.eisendrache={dlc='zm_castle'}
src.zetsubou={dlc='zm_island'}
src.gorod={dlc='zm_stalingrad'}
src.revelations={dlc='zm_genesis'}
return {story=story,ids=ids,src=src}
