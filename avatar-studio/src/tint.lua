-- Experimental selective tint. Does not require separate mask images.
-- Skin: warm chroma key; fabric/hair: grayscale luminance mapping.
local T={}
function T.new()
 return love.graphics.newShader([[
 extern vec3 target;
 extern number mode;
 vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
   vec4 p=Texel(tex,uv);
   float lum=dot(p.rgb,vec3(0.299,0.587,0.114));
   if(mode<1.5){
     float skin=smoothstep(0.025,0.12,p.r-p.g)*smoothstep(0.015,0.075,p.g-p.b)*smoothstep(0.14,0.35,lum);
     vec3 mapped=clamp(target*(lum/0.76),0.0,1.0);
     p.rgb=mix(p.rgb,mapped,skin);
   }else{
     vec3 mapped=clamp(target*(lum/0.65),0.0,1.0);
     p.rgb=mix(p.rgb,mapped,smoothstep(0.055,0.23,lum));
   }
   return p*color;
 }
 ]])
end
function T.apply(shader,category,colors)
 local skin=category=="body" or category=="nose" or category=="mouth" or category=="eyes"
 local target=skin and colors.body or colors[category]
 if not target or (target[1]==1 and target[2]==1 and target[3]==1) then love.graphics.setShader();return end
 if category=="accessory" then love.graphics.setShader();return end
 shader:send("target",target)
 shader:send("mode",skin and 1 or 2)
 love.graphics.setShader(shader)
end
return T
