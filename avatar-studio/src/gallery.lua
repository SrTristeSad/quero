-- Pure Lua pagination and filtering for the avatar gallery.
local G={}
G.__index=G
G.filters={"all","baby","child","teen","adult","senior"}
function G.new(people,stageOf,pageSize)
 assert(type(people)=="table" and type(stageOf)=="function")
 pageSize=pageSize or 8
 assert(type(pageSize)=="number" and pageSize%1==0 and pageSize>0)
 return setmetatable({people=people,stageOf=stageOf,pageSize=pageSize,filter=1,page=1},G)
end
function G:filtered()
 local result={}
 local filter=G.filters[self.filter]
 for _,p in ipairs(self.people) do
  if filter=="all" or self.stageOf(p.age)==filter then result[#result+1]=p end
 end
 return result
end
function G:pages()
 return math.max(1,math.ceil(#self:filtered()/self.pageSize))
end
function G:move(delta)
 self.page=math.max(1,math.min(self:pages(),self.page+delta))
end
function G:cycle()
 self.filter=self.filter%#G.filters+1
 self.page=1
end
function G:visible()
 local all=self:filtered()
 local result={}
 local first=(self.page-1)*self.pageSize+1
 for i=first,math.min(#all,first+self.pageSize-1) do result[#result+1]=all[i] end
 return result
end
return G
