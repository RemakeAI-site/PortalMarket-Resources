from chart import OUT,RING,BOUND,ROUTES
import json
f=OUT/'amg_terrain.gd'
src=f.read_text().split('## Generated field notes')[0].rstrip()
src+='\n\n## Generated field notes · tools/update_routes.py\n'
src+='const RING := ['+', '.join('Vector2(%g,%g)'%(x,z) for x,z in BOUND)+']\n'
src+='const ROUTES := {\n'+''.join('\t"%s":%s,\n'%(key,json.dumps(route,separators=(',',':'))) for key,route in ROUTES.items())+'}\n'
f.write_text(src)
