-- Visual-only motion controller. Simulation actions are committed separately.
local M={}
M.rooms={
 {name='Quarto',objects={{label='Cama',action='rest',pose='rest',x=286,y=102,w=126,h=88,tx=325,ty=205},{label='Mesa',action='study',pose='study',x=12,y=99,w=126,h=77,tx=105,ty=194}}},
 {name='Sala',objects={{label='Sofá',action='relax',pose='rest',x=15,y=104,w=166,h=89,tx=99,ty=209},{label='Tapete',action='exercise',pose='exercise',x=249,y=171,w=161,h=67,tx=326,ty=219}}},
 {name='Cozinha',objects={{label='Mesa',action='relax',pose='rest',x=15,y=132,w=146,h=70,tx=119,ty=218}}}
}
function M.new() return {room=1,x=215,y=222,tx=215,ty=222,pose='idle',nextPose='idle',phase=0,facing=1,timer=0} end
function M.select(v,i)
 if not M.rooms[i] then return false end
 v.room=i; v.x=215; v.y=222; v.tx=v.x; v.ty=v.y; v.pose='idle'; v.nextPose='idle'; v.timer=0
 return true
end
function M.start(v,i)
 local o=M.rooms[v.room].objects[i]; if not o then return false end
 v.tx,v.ty=o.tx,o.ty; v.nextPose=o.pose; v.pose='walk'; v.timer=0
 if v.tx~=v.x then v.facing=v.tx>v.x and 1 or -1 end
 return true
end
function M.update(v,dt)
 dt=math.max(0,math.min(.1,dt)); v.phase=(v.phase+dt*6)%1000
 if v.pose=='walk' then
  local dx,dy=v.tx-v.x,v.ty-v.y; local d=math.sqrt(dx*dx+dy*dy)
  if d<=120*dt then v.x,v.y=v.tx,v.ty; v.pose=v.nextPose; v.timer=1.6
  elseif d>0 then v.x=v.x+dx/d*120*dt; v.y=v.y+dy/d*120*dt end
 elseif v.timer>0 then v.timer=math.max(0,v.timer-dt); if v.timer==0 then v.pose='idle' end end
end
return M
