local E={}
E.jobs={
 {name="Atendente",salary=420,xp=0},
 {name="Auxiliar administrativo",salary=580,xp=4},
 {name="Técnico",salary=850,xp=10},
 {name="Gerente",salary=1250,xp=22},
 {name="Consultor",salary=1800,xp=40}
}
local function entry(s,label,amount)
 table.insert(s.finance.history,1,{week=s.week,label=label,amount=amount})
 if #s.finance.history>30 then table.remove(s.finance.history) end
end
function E.init(s)
 s.finance={job=0,xp=0,debt=0,history={},earned=0,spent=0}
end
function E.credit(s,label,amount)
 s.money=s.money+amount;s.finance.earned=s.finance.earned+amount;entry(s,label,amount)
end
function E.charge(s,label,amount)
 local paid=math.min(s.money,amount)
 s.money=s.money-paid;s.finance.debt=s.finance.debt+amount-paid
 s.finance.spent=s.finance.spent+amount;entry(s,label,-amount)
 return paid
end
function E.act(s,id,arg,log)
 local f=s.finance
 if id~="work" and id~="apply" and id~="train" and id~="resign" and id~="repay" then return nil end
 if id=="repay" then
  local amount=math.min(200,s.money,f.debt)
  if amount<=0 then return false,"Não há dinheiro ou dívida para pagar." end
  s.money=s.money-amount;f.debt=f.debt-amount;entry(s,"Pagamento de dívida",-amount);log(s,"Você pagou R$ "..amount.." de dívida.");return true
 end
 if s.energy<=0 then return false,"Avance a semana." end
 if id=="work" then
  if f.job~=0 then return false,"Seu salário é pago ao avançar a semana." end
  E.credit(s,"Trabalho avulso",250);f.xp=f.xp+1;log(s,"Você recebeu R$ 250.")
 elseif id=="apply" then
  local j=E.jobs[arg]
  if not j or f.job==arg or f.xp<j.xp then return false,"Vaga indisponível ou experiência insuficiente." end
  f.job=arg;log(s,"Você começou a trabalhar como "..j.name..".")
 elseif id=="train" then
  if s.money<100 then return false,"Treinamento custa R$ 100." end
  E.charge(s,"Treinamento",100);f.xp=f.xp+3;log(s,"Você ganhou 3 pontos de experiência.")
 elseif id=="resign" then
  if f.job==0 then return false,"Você não tem emprego." end
  f.job=0;log(s,"Você pediu demissão.")
 end
 s.energy=s.energy-1;return true
end
function E.week(s,log,livingCost)
 livingCost=livingCost or 200
 local f=s.finance
 if f.job>0 then
  local j=E.jobs[f.job];E.credit(s,"Salário: "..j.name,j.salary);f.xp=f.xp+1
  log(s,"Salário semanal: R$ "..j.salary..".")
  s.energy=2
 end
 E.charge(s,"Moradia e alimentação",livingCost)
 log(s,"Despesas básicas: R$ "..livingCost.."."..(f.debt>0 and " Dívida atual: R$ "..f.debt.."." or ""))
end
return E
