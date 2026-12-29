local _,EL=...
local P={}
EL.WorldcorePings=P
local function tr(en,de) return GetLocale()=="deDE" and de or en end

-- Gethe/wow-ui-source ptr2 12.2.0 (71371), d5933a2b90802685e49fa74054132dffa60c145b.
-- Blizzard_PingUI.toc -> Bindings.xml. Blizzard_Game.toc -> Mainline/
-- EventImplementation.lua and Blizzard_SharedXML.toc -> BindingUtil.lua.
-- Read bindings only. Pings refer exclusively to the projected training floor.
local types={
 {"TOGGLEPINGLISTENER","Here","Hier",.36,.91,1,0,0},
 {"PINGATTACK","Attack","Angriff",1,.47,.35,0,36},
 {"PINGWARNING","Warning","Warnung",1,.81,.24,89,0},
 {"PINGONMYWAY","On my way","Unterwegs",.51,.97,.55,0,-36},
 {"PINGASSIST","Assist","Hilfe",.85,.65,1,-89,0},
}
local function title(t) return tr(t[2],t[3]) end
local function normalized(key)
 local alt,ctrl,shift=false,false,false
 while true do
  local mod,tail=key:match("^(%u+)%-(.+)$")
  if mod=="SHIFT" then shift=true elseif mod=="ALT" then alt=true
  elseif mod=="CTRL" then ctrl=true else break end
  key=tail
 end
 return (alt and "ALT-" or "")..(ctrl and "CTRL-" or "")..(shift and "SHIFT-" or "")..key
end
function P.Refresh(input)
 input.pingKeys,input.pingLabel,input.pingAlt={},nil,false
 if not GetBindingKey or InCombatLockdown() then return end
 for id,t in ipairs(types) do
  for _,key in ipairs({GetBindingKey(t[1])}) do
   if type(key)=="string" and key~="" then
    local k=normalized(key)
    input.pingKeys[k]=id
    if k:match("^ALT%-") then input.pingAlt=true end
    if id==1 and not input.pingLabel then input.pingLabel=key end
   end
  end
 end
end
function P.Board(ui,d)
 if d.id=="azhemoth" then return ui.renderer end
 local b=d.id=="archaedas" and ui.arBoard or d.id=="kethrezar" and ui.kethBoard or ui.wcSoloBoard
 return b and b.scene
end
local function allowed(input)
 local ui=input.ui
 local d,c=ui.wcDuoRun,ui.wcDuo
 return d and d.out=="p" and c and c.phase=="running" and c.epoch==d.epoch
  and input.active and not input.bindAction and input:GameplayAllowed()
  and not (GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()) and not c.env.blocked()
end
function P.Caption(ui)
 local input=ui.input
 if input.pingArmed then return tr("Click the floor","Boden anklicken") end
 local k=input.pingLabel
 return k and #k<=13 and ("Ping ["..k.."]") or "Ping"
end
function P.Cancel(input)
 input.pingArmed,input.pingDrag=nil,nil
 if input.pingWheel then input.pingWheel:Hide() end
end
function P.Arm(ui)
 local input=ui.input
 if not allowed(input) then return end
 local arm=not input.pingArmed
 P.Cancel(input)
 input.pingArmed=arm
 if arm then ui.aiming=nil end
end
local function send(input,kind,x,y)
 if allowed(input) then input.ui.wcDuo:Ping(kind,x,y) end
end
local function choice(drag)
 local x,y=GetCursorPosition()
 local dx,dy=(x-drag.x)/drag.scale,(y-drag.y)/drag.scale
 if GetTime()-drag.at<.18 or dx*dx+dy*dy<16*16 then return 1 end
 if math.abs(dx)>math.abs(dy) then return dx>0 and 3 or 5 end
 return dy>0 and 2 or 4
end
local mouse={LeftButton="BUTTON1",RightButton="BUTTON2",MiddleButton="BUTTON3"}
local function base(key)
 return mouse[key] or key:upper()
end
function P.Down(input,key)
 if not input.ui.wcDuoRun then return false end
 if key=="ESCAPE" and (input.pingDrag or input.pingArmed) then P.Cancel(input);return true end
 local button=base(key)
 local manual=input.pingArmed and button=="BUTTON1"
 if (input.pingArmed or input.pingDrag) and button=="BUTTON2" then P.Cancel(input);return true end
 local k=(IsAltKeyDown and IsAltKeyDown() and "ALT-" or "")..
  (IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "")..
  (IsShiftKeyDown and IsShiftKeyDown() and "SHIFT-" or "")..button
 local kind=manual and 1 or input.pingKeys and input.pingKeys[k]
 if not kind or not allowed(input) then return false end
 P.Cancel(input)
 local ui=input.ui
 local scene=P.Board(ui,ui.wcDuoRun)
 if not scene or not scene.projectionValid then return true end
 local cx,cy=GetCursorPosition()
 local x,y=scene:GetGroundPoint(cx,cy)
 if not x or math.abs(x)>120 or math.abs(y)>120 then
  ui:Notice(tr("Aim at the training floor.","Ziele auf den Boden der Arena."));return true
 end
 if kind~=1 or manual or button:find("MOUSEWHEEL",1,true) then send(input,kind,x,y)
 else
  input.pingDrag={button=button,x=cx,y=cy,scale=scene.scale,worldX=x,worldY=y,at=GetTime()}
 end
 return true
end
function P.Up(input,key)
 local drag=input.pingDrag
 if not drag or drag.button~=base(key) then return false end
 P.Cancel(input)
 send(input,choice(drag),drag.worldX,drag.worldY)
 return true
end
local function label(parent,width)
 local f=CreateFrame("Frame",nil,parent)
 f:SetSize(width,23);f:EnableMouse(false)
 f.tint=EL.Theme.Panel(f,EL.Theme.colors.shell)
 local text=f:CreateFontString(nil,"OVERLAY")
 EL.Theme.Font(text,12,true);text:SetPoint("CENTER");text:SetWidth(width-5)
 f.text=text
 return f
end
local function drawWheel(input,scene,drag)
 local w=input.pingWheel
 if not w then
  w=CreateFrame("Frame",nil,input.ui.viewport)
  w:SetFrameLevel(input.frame:GetFrameLevel()+80);w:SetSize(1,1);w:EnableMouse(false)
  for i,t in ipairs(types) do
   local f=label(w,86)
   f:SetPoint("CENTER",w,"CENTER",t[7],t[8])
   f.text:SetText(title(t));f.text:SetTextColor(t[4],t[5],t[6])
   w[i]=f
  end
  input.pingWheel=w
 end
 local x,y=drag.x/scene.scale-scene.frame:GetLeft(),drag.y/scene.scale-scene.frame:GetBottom()
 w:ClearAllPoints()
 w:SetPoint("CENTER",scene.frame,"BOTTOMLEFT",EL.Clamp(x,136,scene.width-136),EL.Clamp(y,48,scene.height-48))
 local selected=choice(drag)
 if w.selected~=selected then
  for i=1,5 do w[i].tint(i==selected and EL.Theme.colors.selected or EL.Theme.colors.shell) end
  w.selected=selected
 end
 w:Show()
end
local function marker(scene)
 local f=CreateFrame("Frame",nil,scene.overlay)
 f:SetSize(1,1);f:EnableMouse(false)
 f:SetFrameLevel(scene.overlay:GetFrameLevel()+3)
 f.ring=f:CreateTexture(nil,"ARTWORK")
 f.ring:SetTexture("Interface\\AddOns\\EncounterLab\\Media\\ArchaedasRune.tga")
 f.ring:SetPoint("CENTER",f,"CENTER")
 f.stem=f:CreateTexture(nil,"OVERLAY");f.stem:SetSize(3,29)
 f.stem:SetPoint("BOTTOM",f,"CENTER",0,0)
 f.banner=label(f,117)
 f.banner:SetPoint("BOTTOM",f,"CENTER",0,29)
 return f
end
local function hideMarkers(scene)
 if scene and scene.pingMarkers then
  for _,f in ipairs(scene.pingMarkers) do f:Hide() end
 end
end
function P.Hide(ui)
 P.Cancel(ui.input)
 hideMarkers(ui.pingScene)
 ui.pingScene=nil
end
local function newest(a,b)
 if a.slot==1 or b.slot==1 then return a.slot==1 and b.slot~=1 end
 return a.at>b.at or a.at==b.at and a.slot<b.slot
end
function P.Draw(ui,c,d,now)
 local scene=P.Board(ui,d)
 if not scene or not scene.projectionValid or d.out~="p" or ui.modal and ui.modal:IsShown() then
  P.Hide(ui);return
 end
 if ui.pingScene~=scene then hideMarkers(ui.pingScene);ui.pingScene=scene end
 local drag=ui.input.pingDrag
 if drag and now-drag.at>=.18 then drawWheel(ui.input,scene,drag) end
 local list=d.visiblePings
 if not list then list={};d.visiblePings=list end
 local n=0
 for _,p in pairs(c.pings) do
  if now-p.at<EL.WorldcoreCoop.pingLifetime then n=n+1;list[n]=p end
 end
 for i=#list,n+1,-1 do list[i]=nil end
 if n>1 then table.sort(list,newest) end
 local pool=scene.pingMarkers
 if not pool and n==0 then return end
 if not pool then pool={};scene.pingMarkers=pool end
 local used=0
 for i=1,n do
  local p=list[i]
  local x,y=scene:Project(p.x,p.y,.05)
  if x and x>=0 and x<=scene.width and y>=0 and y<=scene.height then
   used=used+1
   local f=pool[used]
   if not f then f=marker(scene);pool[used]=f end
   if f.ping~=p then
    local t=types[p.kind]
    f.ping=p
    f.banner.text:SetText("P"..p.slot.."  "..title(t))
    f.banner.text:SetTextColor(t[4],t[5],t[6])
    f.ring:SetVertexColor(t[4],t[5],t[6],1)
    f.stem:SetColorTexture(t[4],t[5],t[6],.95)
   end
   f:ClearAllPoints();f:SetPoint("CENTER",scene.overlay,"BOTTOMLEFT",x,y)
   local age=now-p.at
   local size=38+13*(1+math.sin(age*7))
   f.ring:SetSize(size,size)
   f:SetAlpha(math.min(1,(EL.WorldcoreCoop.pingLifetime-age)*2))
   f:Show()
   if used==6 then break end
  end
 end
 for i=used+1,#pool do pool[i]:Hide() end
end
