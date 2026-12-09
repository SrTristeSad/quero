local U={}
U.palette={bg={.055,.071,.078},panel={.091,.119,.128},border={.22,.28,.29},text={.94,.95,.91},muted={.65,.72,.71},accent={.76,.84,.53},danger={.98,.53,.43},blue={.46,.73,.88},gold={.93,.74,.43},hover={.17,.23,.22}}
U.tabs={
    {name='Sobreviver',subtitle='Ações do dia a dia',actions={'market','pharmacy','house','eat','drink','sleep','heal','train','build','talk'}},
    {name='Pessoas',subtitle='Vínculos e gerações',links={{'people','Sobreviventes','Conhecer e conversar'},{'family','Família','Filhos e legado'},{'profile','Personagem','Atributos e experiência'},{'storylog','Histórico','Escolhas e consequências'},{'school','Escola','Educação e formação das gerações'}}},
    {name='Abrigo',subtitle='Produção e infraestrutura',links={{'farm','Agricultura','Horta e captação de água'},{'animals','Pecuária','Criação de animais'},{'tech','Tecnologia','Pesquisa e eletricidade'},{'settlement','Assentamento','Moradias, tarefas e defesas'},{'gear','Equipamentos','Inventário e proteção'},{'health','Saúde','Higiene e temperatura'}}},
    {name='Mundo',subtitle='Relações regionais',links={{'factions','Comunidades','Contato e diplomacia'},{'territory','Territórios','Tensões e administração'},{'trade','Escambo','Comércio com caravanas'},{'politics','Governo','Eleições e liderança'},{'routine','Avançar tempo','Rotina automática'},{'transport','Viagens','Veículos e exploração regional'}}}
}
function U.cards(tab,actions,s)
    local t=U.tabs[tab] or U.tabs[1]
    local out={}
    if t.actions then
        local map={}
        for _,a in ipairs(actions) do map[a[1]]=a end
        for _,id in ipairs(t.actions) do
            local a=map[id]
            if a then out[#out+1]={kind='action',id=id,title=a[2],sub=a[3]} end
        end
    else
        for _,a in ipairs(t.links) do
            local subtitle=a[3]
            if a[1]=='trade' then subtitle=s.trade.untilDay>s.day and 'Caravana presente' or 'Próxima chegada: dia '..s.trade.nextDay end
            if a[1]=='politics' and s.settlement.founded==0 then subtitle='Requer assentamento fundado' end
            out[#out+1]={kind='screen',id=a[1],title=a[2],sub=subtitle}
        end
    end
    return out
end
function U.layout(index)
    return 22+((index-1)%2)*344,365+math.floor((index-1)/2)*49,332,45
end
function U.alert(s)
    if s.dead==1 then return 'Fim de uma vida','danger' end
    if s.infected==1 then return 'Infecção ativa','danger' end
    if s.story.active~=0 or s.pending~=0 then return 'Decisão pendente','gold' end
    if s.health<50 then return 'Saúde crítica','danger' end
    if s.thirst<30 then return 'Hidratação baixa','gold' end
    if s.hunger<30 then return 'Saciedade baixa','gold' end
    if s.energy<25 then return 'Energia baixa','gold' end
    if s.climate.body<=355 or s.climate.body>=390 then return 'Temperatura perigosa','danger' end
    if s.climate.illness>0 then return 'Mal-estar ativo','gold' end
    return 'Condição estável','accent'
end
return U
