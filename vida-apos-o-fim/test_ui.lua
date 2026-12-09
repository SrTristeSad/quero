local U=require('ui')
local s={day=1,trade={untilDay=0,nextDay=3},settlement={founded=0},dead=0,infected=0,story={active=0},pending=0,health=100,thirst=100,hunger=100,energy=100,climate={body=370,illness=0}}
local actions={}
for _,id in ipairs(U.tabs[1].actions) do actions[#actions+1]={id,id,'test'} end
local count={10,5,6,5}
local seen={}
for tab=1,4 do
    local cards=U.cards(tab,actions,s)
    assert(#cards==count[tab])
    for i,c in ipairs(cards) do
        assert(not seen[c.id]); seen[c.id]=true
        local x,y,w,h=U.layout(i)
        assert(x>=22 and x+w<=698 and y>=365 and y+h<=610)
        for j=1,i-1 do
            local a,b,cw,ch=U.layout(j)
            assert(x>=a+cw or a>=x+w or y>=b+ch or b>=y+h)
        end
    end
end
assert(U.cards(4,actions,s)[3].sub=='Próxima chegada: dia 3')
s.trade.untilDay=4
assert(U.cards(4,actions,s)[3].sub=='Caravana presente')
assert(U.cards(4,actions,s)[4].sub=='Requer assentamento fundado')
s.settlement.founded=1
assert(U.cards(4,actions,s)[4].sub=='Eleições e liderança')
assert(select(2,U.alert(s))=='accent')
s.climate.body=355; assert(select(2,U.alert(s))=='danger')
s.story.active=1; assert(select(2,U.alert(s))=='gold')
s.infected=1; assert(U.alert(s)=='Infecção ativa')
s.dead=1; assert(U.alert(s)=='Fim de uma vida')
print('PASS: 26 cards, layout boundaries, no overlaps, dynamic state and alerts')
