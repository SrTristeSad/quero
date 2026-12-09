-- Membership is stored by stable guild ID; characters have unique names in this prototype.
local M={foundingFee=250,maxMembers=6,maxAllies=2}
function M.new()
    return {nextId=3,list={{id=1,name="Aurora",leader="Conselho",npc=true},{id=2,name="Vanguarda",leader="Conselho",npc=true}}}
end
function M.find(state,id)
    for _,g in ipairs(state.list) do if g.id==id then return g end end
end
function M.members(g,people)
    local out={}
    for _,p in ipairs(people) do if p.guildId==g.id then out[#out+1]=p end end
    return out
end
function M.join(state,p,id,people)
    local g=M.find(state,id)
    if not g or not p.awakened or not p.rank or p.guildId then return false,"Inscricao indisponivel." end
    if #M.members(g,people)>=M.maxMembers then return false,"Guilda lotada." end
    p.guildId=id
    return true,"Entrou em "..g.name
end
function M.isLeader(g,p)
    return g and (g.leaderId and g.leaderId==p.socialId or not g.leaderId and not g.npc and g.leader==p.name)
end
function M.found(state,p,name)
    if not p.awakened or not p.rank or p.guildId or p.money<M.foundingFee then return false,"Requer rank, 250 creditos e nenhuma guilda." end
    if type(name)~="string" or name:match("^%s*$") then return false,"Nome invalido." end
    for _,g in ipairs(state.list) do if g.name==name then return false,"Nome ja utilizado." end end
    local g={id=state.nextId,name=name,leader=p.name,leaderId=p.socialId}
    state.nextId=state.nextId+1
    state.list[#state.list+1]=g;p.guildId=g.id;p.money=p.money-M.foundingFee
    return true,"Fundou "..name
end
function M.leave(state,p,people)
    local g=M.find(state,p.guildId)
    if not g then return false,"Sem guilda." end
    p.guildId=nil
    if M.isLeader(g,p) then
        local members=M.members(g,people)
        if #members>0 then g.leader=members[1].name;g.leaderId=members[1].socialId
        else for i,v in ipairs(state.list) do if v==g then table.remove(state.list,i);break end end end
    end
    return true,"Saiu de "..g.name
end
function M.recruit(state,leader,target,people,rng)
    local g=M.find(state,leader.guildId)
    if not M.isLeader(g,leader) or not target or target==leader then return false,"Apenas lideres podem recrutar." end
    if target.guildId or not target.awakened or not target.rank then return false,"Candidato indisponivel." end
    if #M.members(g,people)>=M.maxMembers then return false,"Guilda lotada." end
    if (rng or math.random)(1,100)>75 then return false,"Convite recusado." end
    return M.join(state,target,g.id,people)
end
function M.team(p,people,allowed,used)
    local out={}
    if not p.guildId then return out end
    for _,other in ipairs(people) do
        if other~=p and other.guildId==p.guildId and not (used and used[other]) and allowed(other) then
            out[#out+1]=other
            if #out>=M.maxAllies then break end
        end
    end
    return out
end
return M
