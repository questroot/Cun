shader_type canvas_item;
render_mode unshaded;

uniform float shutter;
uniform float lamp;
uniform vec2 bulb;
// Screen-aligned linear data, one mask per plate. R routes direct lamp
// response; G routes soft bounce. Neither channel modifies unlit RGB or alpha.
uniform bool has_lamp_mask = false;
uniform bool spatial_grade = false;
uniform float roof_wetness = 0.0;
uniform sampler2D lamp_mask : filter_linear, repeat_disable;

float cell(vec2 v){vec3 p=fract(vec3(v.xyx)*0.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float nm(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(cell(i),cell(i+vec2(1,0)),f.x),mix(cell(i+vec2(0,1)),cell(i+vec2(1)),f.x),f.y);}
#include "res://aperture.gdshaderinc"
varying vec2 plane;
void vertex(){plane=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;}
void fragment(){
    vec2 p=plane;
    vec4 src=COLOR;
    float roof=(1.0-smoothstep(348.0,363.0,p.y));
    float boards=smoothstep(387.0,415.0,p.y)*(1.0-smoothstep(453.0,470.0,p.y));
    float rough=nm(p*0.105)-0.5;
    float grit=nm(p*0.71)-0.5;
    float streak=nm(p*vec2(0.25,.018))-0.5;
    float flecks=nm(p*vec2(.192,.087));
    float oxid=smoothstep(.58,.87,nm(p*vec2(.10,.025))+.17*grit);
    float wear=roof*(.19*rough+.19*grit)+boards*(.24*streak+.22*rough)+.035*grit;
    vec3 color=src.rgb*(1.0+wear);
    vec3 patina=mix(vec3(.24,.30,.29),vec3(.25,.19,.14),flecks);
    color=mix(color,patina,oxid*(roof*.30+boards*.19));
    color*=mix(1.08,.83,roof*smoothstep(256.0,368.0,p.y));
    vec2 q=p-bulb;
    float d=length(q*vec2(.91,1.0));
    float amb=(1.0-smoothstep(11.0,113.0,d))*boards*lamp;
    // Approximate the finite lamp and broad bounce of old paint. The center
    // still obeys the same aperture as the floor, with a soft hem on the wall.
    vec2 wall_edge=vec2(mix(4.0,14.0,smoothstep(18.0,112.0,q.y)),0.0);
    float direct=station_spill(p,bulb,shutter,lamp)*0.42;
    direct+=0.20*(station_spill(p-wall_edge,bulb,shutter,lamp)+station_spill(p+wall_edge,bulb,shutter,lamp));
    direct+=0.09*(station_spill(p-wall_edge*2.0,bulb,shutter,lamp)+station_spill(p+wall_edge*2.0,bulb,shutter,lamp));
    // Warm light modulates the actual plank/shaded edge, not a smooth additive decal.
    float value=dot(src.rgb,vec3(.2126,.7152,.0722));
    // Painted face, darker groove and bevel respond differently to the same lamp.
    // The footing and plank shadow remain legible even at full aperture.
    float face=smoothstep(.15,.40,value);
    float grain=1.0+0.53*streak+0.24*rough;
    float raking=direct*boards*grain*mix(.24,1.0,face);
    if(has_lamp_mask){
        // Authored plates carry their own texture and receiver shapes. The
        // legacy wall strip, noise and patina belong only to procedural scenery.
        vec4 mask=texture(lamp_mask,p/vec2(1152.0,648.0));
        color=src.rgb;
        if(spatial_grade){
            // Cool open roof, deeper painted timber under the overhang. Leave
            // the authored plank texture intact and don't dim the lamp itself.
            float canopy=smoothstep(371.0,386.0,p.y)*(1.0-smoothstep(448.0,475.0,p.y));
            float brightness=dot(src.rgb,vec3(.2126,.7152,.0722));
            color=mix(color,vec3(brightness)*vec3(.79,.94,1.0),roof*.23)*mix(1.0,.85,roof);
            float recess=canopy*(1.0-smoothstep(.23,.48,brightness));
            color*=1.0-.12*recess;
            // Reflected sky stays cool with the lantern off. Roof highlights
            // follow the authored raised metal, not the plank/wall mask.
            float face_up=smoothstep(.24,.56,brightness);
            float downhill=smoothstep(246.0,351.0,p.y);
            float runoff=0.96+0.12*nm(vec2((p.x+p.y*.57)*.083,p.y*.018));
            // Sky pixels are transparent here; also exclude antenna and siding.
            float wet_roof=roof_wetness*roof*smoothstep(240.0,251.0,p.y);
            color*=1.0-wet_roof*mix(.22,.075,face_up)*runoff;
            color+=wet_roof*vec3(.025,.048,.066)*face_up*(.42+.58*downhill)*runoff;
        }
        // The original grade left the vertical receiver much darker than
        // the floor pool. Lift only authored receiver pixels, without changing
        // lamp-off color, aperture direction, or the legacy procedural grade.
        raking=direct*mask.r*mask.a*1.48;
        amb=(1.0-smoothstep(11.0,113.0,d))*lamp*mask.g*mask.a;
        color+=vec3(.036,.016,.004)*amb;
    }
    color*=1.0+vec3(1.25,.73,.29)*raking;
    color+=vec3(.017,.013,.009)*amb;
    COLOR=vec4(color,src.a);
}
