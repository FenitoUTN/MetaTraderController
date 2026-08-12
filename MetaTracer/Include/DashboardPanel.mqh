//+------------------------------------------------------------------+
//|                                              DashboardPanel.mqh |
//|                     MetaTracer Governor - Panel visual en chart  |
//+------------------------------------------------------------------+
#property strict

//+------------------------------------------------------------------+
//| CDashboardPanel                                                   |
//| Dibuja un panel HUD (objetos de chart) con el estado del Governor:|
//| equity, PnL diario, filtros de horario/spread, exposicion y      |
//| estado de cuenta. Estilo dashboard oscuro con "chips" de estado, |
//| separadores y un banner de estado a todo el ancho.               |
//| Incluye un boton [?] que despliega una guia rapida de uso.       |
//+------------------------------------------------------------------+
class CDashboardPanel
  {
private:
   string            m_prefix;
   int               m_x;
   int               m_y;
   int               m_width;
   int               m_height;
   bool              m_created;

   int               m_tutWidth;
   bool              m_tutorialCreated;
   bool              m_tutorialVisible;
   int               m_tutorialLineCount;
   string            m_helpButtonName;

   string            m_objNames[];
   int               m_objRelX[];
   int               m_objRelY[];

   color             m_clrBg;
   color             m_clrBg2;
   color             m_clrBorder;
   color             m_clrAccent1;
   color             m_clrAccent2;
   color             m_clrText;
   color             m_clrMuted;
   color             m_clrOk;
   color             m_clrOkBg;
   color             m_clrWarn;
   color             m_clrWarnBg;
   color             m_clrBad;
   color             m_clrBadBg;

   void              EnsureRectangle(const string name,int x,int y,int w,int h,color bg,color border,int zOrder,bool selectable=false);
   void              SetRectColor(const string name,color bg,color border);
   void              EnsureLabel(const string name,int x,int y,color clr,int fontSize,const string font="Segoe UI");
   void              SetText(const string name,const string text,color clr);
   void              SetVisible(const string name,bool visible);
   void              CreateTutorialPanel(void);
   void              CreateChipRow(const string key,int x,int y,int labelW,int chipW,int chipH);
   void              UpdateChip(const string key,const string text,color fg,color bg);
   void              RegisterObject(const string name,int x,int y);
   void              RepositionAll(void);
   void              LoadSavedPosition(void);
   void              SavePosition(void);

public:
                     CDashboardPanel(void);

   void              Create(void);
   void              Update(const string serverTime,
                             const string currency,
                             double dayStartBalance,
                             double equity,
                             double dailyPnLMoney,
                             double dailyPnLPercent,
                             double targetProfitPercent,
                             double maxLossPercent,
                             bool   hoursOk,
                             const string hoursRange,
                             bool   spreadOk,
                             double spreadPips,
                             double maxSpreadPips,
                             const string symbol,
                             int    managedPositions,
                             const string exposureStatus,
                             bool   exposureReduced,
                             bool   blocked,
                             const string blockReason);
   bool              OnObjectClick(const string clickedObject);
   bool              OnObjectDrag(const string draggedObject);
   void              Destroy(void);
  };

//+------------------------------------------------------------------+
//| Constructor: paleta oscura estilo dashboard SaaS 2026            |
//+------------------------------------------------------------------+
CDashboardPanel::CDashboardPanel(void)
  {
   m_prefix   = "MTG_PANEL_";
   m_x        = 12;
   m_y        = 12;
   m_width    = 360;
   m_height   = 346;
   m_created  = false;

   m_tutWidth         = 380;
   m_tutorialCreated  = false;
   m_tutorialVisible  = false;
   m_tutorialLineCount= 0;
   m_helpButtonName   = m_prefix+"HELP_BTN";

   m_clrBg      = (color)C'14,16,22';
   m_clrBg2     = (color)C'26,29,38';
   m_clrBorder  = (color)C'42,47,58';
   m_clrAccent1 = (color)C'56,178,255';
   m_clrAccent2 = (color)C'150,110,255';
   m_clrText    = (color)C'232,235,240';
   m_clrMuted   = (color)C'132,140,153';
   m_clrOk      = (color)C'52,211,153';
   m_clrOkBg    = (color)C'20,45,38';
   m_clrWarn    = (color)C'251,191,80';
   m_clrWarnBg  = (color)C'50,40,18';
   m_clrBad     = (color)C'248,113,120';
   m_clrBadBg   = (color)C'52,22,26';
  }

//+------------------------------------------------------------------+
//| Crea (si no existe) un rectangulo de fondo/borde/acento          |
//+------------------------------------------------------------------+
void CDashboardPanel::EnsureRectangle(const string name,int x,int y,int w,int h,color bg,color border,int zOrder,bool selectable)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,selectable);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
      RegisterObject(name,x,y);
     }

   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,name,OBJPROP_COLOR,border);
   ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,name,OBJPROP_STYLE,STYLE_SOLID);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,1);
   ObjectSetInteger(0,name,OBJPROP_ZORDER,zOrder);
  }

//+------------------------------------------------------------------+
//| Cambia solo el color de un rectangulo ya creado (para "chips")   |
//+------------------------------------------------------------------+
void CDashboardPanel::SetRectColor(const string name,color bg,color border)
  {
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,name,OBJPROP_COLOR,border);
  }

//+------------------------------------------------------------------+
//| Crea (si no existe) una etiqueta de texto                        |
//+------------------------------------------------------------------+
void CDashboardPanel::EnsureLabel(const string name,int x,int y,color clr,int fontSize,const string font)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_ZORDER,6);
      RegisterObject(name,x,y);
     }

   ObjectSetString(0,name,OBJPROP_FONT,font);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
  }

//+------------------------------------------------------------------+
//| Actualiza texto y color de una etiqueta ya creada                |
//+------------------------------------------------------------------+
void CDashboardPanel::SetText(const string name,const string text,color clr)
  {
   ObjectSetString(0,name,OBJPROP_TEXT,text);
   ObjectSetInteger(0,name,OBJPROP_COLOR,clr);
  }

//+------------------------------------------------------------------+
//| Muestra u oculta un objeto sin borrarlo (via timeframes)         |
//+------------------------------------------------------------------+
void CDashboardPanel::SetVisible(const string name,bool visible)
  {
   ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,visible ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
  }

//+------------------------------------------------------------------+
//| Registra un objeto (y su offset relativo al origen del panel)    |
//| para poder reposicionar todo el panel de una sola vez al mover   |
//| el rectangulo de fondo.                                          |
//+------------------------------------------------------------------+
void CDashboardPanel::RegisterObject(const string name,int x,int y)
  {
   int n = ArraySize(m_objNames);
   ArrayResize(m_objNames,n+1);
   ArrayResize(m_objRelX,n+1);
   ArrayResize(m_objRelY,n+1);
   m_objNames[n] = name;
   m_objRelX[n]  = x-m_x;
   m_objRelY[n]  = y-m_y;
  }

//+------------------------------------------------------------------+
//| Reposiciona todos los objetos registrados segun el origen actual |
//| del panel (m_x, m_y). Se llama al arrastrar el panel.            |
//+------------------------------------------------------------------+
void CDashboardPanel::RepositionAll(void)
  {
   for(int i=0;i<ArraySize(m_objNames);i++)
     {
      ObjectSetInteger(0,m_objNames[i],OBJPROP_XDISTANCE,m_x+m_objRelX[i]);
      ObjectSetInteger(0,m_objNames[i],OBJPROP_YDISTANCE,m_y+m_objRelY[i]);
     }

   ObjectSetInteger(0,m_prefix+"BG",OBJPROP_XDISTANCE,m_x);
   ObjectSetInteger(0,m_prefix+"BG",OBJPROP_YDISTANCE,m_y);
  }

//+------------------------------------------------------------------+
//| Restaura la ultima posicion guardada del panel (si existe)       |
//+------------------------------------------------------------------+
void CDashboardPanel::LoadSavedPosition(void)
  {
   if(GlobalVariableCheck("MTG_PanelX") && GlobalVariableCheck("MTG_PanelY"))
     {
      m_x = (int)GlobalVariableGet("MTG_PanelX");
      m_y = (int)GlobalVariableGet("MTG_PanelY");
     }
  }

//+------------------------------------------------------------------+
//| Guarda la posicion actual del panel (persiste entre sesiones)    |
//+------------------------------------------------------------------+
void CDashboardPanel::SavePosition(void)
  {
   GlobalVariableSet("MTG_PanelX",(double)m_x);
   GlobalVariableSet("MTG_PanelY",(double)m_y);
  }

//+------------------------------------------------------------------+
//| Crea una fila "etiqueta + chip de estado" (fondo + texto blanco) |
//+------------------------------------------------------------------+
void CDashboardPanel::CreateChipRow(const string key,int x,int y,int labelW,int chipW,int chipH)
  {
   EnsureLabel(m_prefix+key+"_LBL",x,y+3,m_clrMuted,9);
   EnsureRectangle(m_prefix+key+"_CHIPBG",x+labelW,y,chipW,chipH,m_clrBg2,m_clrBorder,2);
   EnsureLabel(m_prefix+key+"_CHIPTXT",x+labelW+10,y+3,m_clrText,8);
  }

//+------------------------------------------------------------------+
//| Actualiza texto y colores de una fila tipo "chip"                |
//+------------------------------------------------------------------+
void CDashboardPanel::UpdateChip(const string key,const string text,color fg,color bg)
  {
   SetRectColor(m_prefix+key+"_CHIPBG",bg,bg);
   SetText(m_prefix+key+"_CHIPTXT",text,fg);
  }

//+------------------------------------------------------------------+
//| Construye la estructura fija del panel principal + boton ayuda   |
//+------------------------------------------------------------------+
void CDashboardPanel::Create(void)
  {
   LoadSavedPosition();

   // Sombra sutil (profundidad) + fondo principal (arrastrable: agarra y mueve todo el panel)
   EnsureRectangle(m_prefix+"SHADOW",m_x+3,m_y+3,m_width,m_height,(color)C'0,0,0',(color)C'0,0,0',-1);
   EnsureRectangle(m_prefix+"BG",m_x,m_y,m_width,m_height,m_clrBg,m_clrBorder,0,true);

   // Barra de acento en degradado (dos tonos)
   EnsureRectangle(m_prefix+"ACCENT1",m_x,m_y,m_width/2,3,m_clrAccent1,m_clrAccent1,2);
   EnsureRectangle(m_prefix+"ACCENT2",m_x+m_width/2,m_y,m_width-m_width/2,3,m_clrAccent2,m_clrAccent2,2);

   int px = m_x+16;
   int pw = m_width-32;

   int y = m_y+18;
   EnsureLabel(m_prefix+"TITLE",px,y,m_clrText,13,"Segoe UI Semibold");
   y += 24;
   EnsureLabel(m_prefix+"TIME",px,y,m_clrMuted,8);
   y += 20;
   EnsureRectangle(m_prefix+"DIV1",px,y,pw,1,m_clrBorder,m_clrBorder,2);
   y += 14;

   EnsureLabel(m_prefix+"BALANCE_LBL",px,y,m_clrMuted,9);
   EnsureLabel(m_prefix+"BALANCE_VAL",px+150,y,m_clrText,9);
   y += 20;
   EnsureLabel(m_prefix+"EQUITY_LBL",px,y,m_clrMuted,9);
   EnsureLabel(m_prefix+"EQUITY_VAL",px+150,y,m_clrText,9);
   y += 20;
   EnsureLabel(m_prefix+"PNL_LBL",px,y,m_clrMuted,9);
   EnsureLabel(m_prefix+"PNL_VAL",px+150,y,m_clrOk,9);
   y += 22;

   EnsureRectangle(m_prefix+"DIV2",px,y,pw,1,m_clrBorder,m_clrBorder,2);
   y += 14;
   EnsureLabel(m_prefix+"LIMITS",px,y,m_clrMuted,8);
   y += 22;

   EnsureRectangle(m_prefix+"DIV3",px,y,pw,1,m_clrBorder,m_clrBorder,2);
   y += 12;
   CreateChipRow("HOURS",px,y,110,90,18);
   y += 24;
   CreateChipRow("SPREAD",px,y,110,90,18);
   y += 24;
   CreateChipRow("EXPOSURE",px,y,110,150,18);
   y += 26;

   EnsureRectangle(m_prefix+"DIV4",px,y,pw,1,m_clrBorder,m_clrBorder,2);
   y += 14;
   EnsureLabel(m_prefix+"POS",px,y,m_clrMuted,9);
   y += 24;

   EnsureRectangle(m_prefix+"STATUS_BG",px,y,pw,32,m_clrOkBg,m_clrOk,2);
   EnsureLabel(m_prefix+"STATUS_TXT",px+12,y+8,m_clrOk,10,"Segoe UI Semibold");

   SetText(m_prefix+"TITLE","MetaTracer Governor",m_clrText);

   // Boton de ayuda [?] en la esquina superior derecha del panel
   if(ObjectFind(0,m_helpButtonName)<0)
     {
      ObjectCreate(0,m_helpButtonName,OBJ_BUTTON,0,0,0);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_XSIZE,22);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_YSIZE,20);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_XDISTANCE,m_x+m_width-32);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_YDISTANCE,m_y+10);
      ObjectSetString(0,m_helpButtonName,OBJPROP_TEXT,"?");
      ObjectSetString(0,m_helpButtonName,OBJPROP_FONT,"Segoe UI Semibold");
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_FONTSIZE,9);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_COLOR,m_clrText);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_BGCOLOR,m_clrBg2);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_BORDER_COLOR,m_clrAccent1);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_ZORDER,10);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_STATE,false);
      RegisterObject(m_helpButtonName,m_x+m_width-32,m_y+10);
     }

   ChartRedraw(0);
   m_created = true;
  }

//+------------------------------------------------------------------+
//| Crea (una sola vez) el panel de guia rapida, inicialmente oculto |
//+------------------------------------------------------------------+
void CDashboardPanel::CreateTutorialPanel(void)
  {
   static const string lines[] =
     {
      "GUIA RAPIDA DE USO",
      "",
      "Este EA NO abre operaciones solo:",
      "administra las que tu abras (manual",
      "o de otro bot) en esta cuenta.",
      "",
      "BREAKEVEN: al superar el gatillo",
      "configurado, mueve el SL a tu",
      "precio de entrada + pips de resguardo.",
      "",
      "TRAILING: sigue el precio a una",
      "distancia fija, protegiendo ganancias",
      "a medida que avanza a tu favor.",
      "",
      "LIMITE DIARIO: si el PnL del dia",
      "llega a la Meta o a la Perdida Max,",
      "cierra TODAS las posiciones y bloquea",
      "nuevas operaciones hasta el dia",
      "siguiente (hora de servidor).",
      "",
      "EXPOSICION CORRELACIONADA: si tienes",
      "varias posiciones en simbolos que se",
      "mueven parecido (ej. EURUSD y GBPUSD),",
      "el riesgo combinado se vigila; si supera",
      "el limite, cierra las mas chicas de ese",
      "grupo para volver a un riesgo seguro.",
      "",
      "Horario/Spread en el panel son solo",
      "informativos: avisan si conviene",
      "operar ahora, no bloquean por si solos.",
      "",
      "Click [?] de nuevo para cerrar esta guia."
     };

   int n = ArraySize(lines);
   m_tutorialLineCount = n;
   int h = 30+n*14;

   int tutX = m_x+m_width+10;
   int tutY = m_y;

   EnsureRectangle(m_prefix+"TUT_BG",tutX,tutY,m_tutWidth,h,m_clrBg,m_clrAccent1,0);

   int cx = tutX+14;
   int cy = tutY+14;

   for(int i=0;i<n;i++)
     {
      string name = StringFormat("%sTUT_%d",m_prefix,i);
      color  clr  = (i==0) ? m_clrAccent1 : m_clrText;
      int    size = (i==0) ? 10 : 9;
      EnsureLabel(name,cx,cy+i*14,clr,size);
      SetText(name,lines[i],clr);
     }
  }

//+------------------------------------------------------------------+
//| Refresca los valores dinamicos del panel (llamar en cada tick)   |
//+------------------------------------------------------------------+
void CDashboardPanel::Update(const string serverTime,
                              const string currency,
                              double dayStartBalance,
                              double equity,
                              double dailyPnLMoney,
                              double dailyPnLPercent,
                              double targetProfitPercent,
                              double maxLossPercent,
                              bool   hoursOk,
                              const string hoursRange,
                              bool   spreadOk,
                              double spreadPips,
                              double maxSpreadPips,
                              const string symbol,
                              int    managedPositions,
                              const string exposureStatus,
                              bool   exposureReduced,
                              bool   blocked,
                              const string blockReason)
  {
   if(!m_created)
      Create();

   color pnlColor = (dailyPnLMoney>0.0) ? m_clrOk : (dailyPnLMoney<0.0 ? m_clrBad : m_clrMuted);

   SetText(m_prefix+"TIME",StringFormat("Servidor: %s",serverTime),m_clrMuted);
   SetText(m_prefix+"BALANCE_LBL","Balance base",m_clrMuted);
   SetText(m_prefix+"BALANCE_VAL",StringFormat("%.2f %s",dayStartBalance,currency),m_clrText);
   SetText(m_prefix+"EQUITY_LBL","Equity",m_clrMuted);
   SetText(m_prefix+"EQUITY_VAL",StringFormat("%.2f %s",equity,currency),m_clrText);
   SetText(m_prefix+"PNL_LBL","PnL diario",m_clrMuted);
   SetText(m_prefix+"PNL_VAL",StringFormat("%.2f %s (%.2f%%)",dailyPnLMoney,currency,dailyPnLPercent),pnlColor);
   SetText(m_prefix+"LIMITS",StringFormat("Meta +%.2f%%   |   Perdida max -%.2f%%",targetProfitPercent,maxLossPercent),m_clrMuted);

   SetText(m_prefix+"HOURS_LBL","Horario "+hoursRange,m_clrMuted);
   UpdateChip("HOURS",hoursOk?"OK":"FUERA",hoursOk?m_clrOk:m_clrWarn,hoursOk?m_clrOkBg:m_clrWarnBg);

   SetText(m_prefix+"SPREAD_LBL","Spread "+symbol,m_clrMuted);
   UpdateChip("SPREAD",StringFormat("%.1f / %.1f",spreadPips,maxSpreadPips),spreadOk?m_clrOk:m_clrWarn,spreadOk?m_clrOkBg:m_clrWarnBg);

   SetText(m_prefix+"EXPOSURE_LBL","Exposicion",m_clrMuted);
   UpdateChip("EXPOSURE",exposureStatus,exposureReduced?m_clrBad:m_clrOk,exposureReduced?m_clrBadBg:m_clrOkBg);

   SetText(m_prefix+"POS",StringFormat("Posiciones gestionadas: %d",managedPositions),m_clrMuted);

   if(blocked)
     {
      SetRectColor(m_prefix+"STATUS_BG",m_clrBadBg,m_clrBad);
      SetText(m_prefix+"STATUS_TXT",StringFormat("BLOQUEADA  -  %s",blockReason),m_clrBad);
     }
   else
     {
      SetRectColor(m_prefix+"STATUS_BG",m_clrOkBg,m_clrOk);
      SetText(m_prefix+"STATUS_TXT","OPERATIVA",m_clrOk);
     }

   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Procesa clicks de chart; devuelve true si el click era del boton |
//| de ayuda y fue manejado (abre/cierra la guia rapida).            |
//+------------------------------------------------------------------+
bool CDashboardPanel::OnObjectClick(const string clickedObject)
  {
   if(clickedObject!=m_helpButtonName)
      return false;

   if(!m_tutorialCreated)
     {
      CreateTutorialPanel();
      m_tutorialCreated = true;
     }

   m_tutorialVisible = !m_tutorialVisible;

   SetVisible(m_prefix+"TUT_BG",m_tutorialVisible);
   for(int i=0;i<m_tutorialLineCount;i++)
      SetVisible(StringFormat("%sTUT_%d",m_prefix,i),m_tutorialVisible);

   ObjectSetInteger(0,m_helpButtonName,OBJPROP_STATE,false);
   ChartRedraw(0);

   return true;
  }

//+------------------------------------------------------------------+
//| Procesa el arrastre del panel: al mover el fondo (BG), reubica   |
//| todos los demas objetos registrados y guarda la nueva posicion.  |
//+------------------------------------------------------------------+
bool CDashboardPanel::OnObjectDrag(const string draggedObject)
  {
   if(draggedObject!=m_prefix+"BG")
      return false;

   m_x = (int)ObjectGetInteger(0,m_prefix+"BG",OBJPROP_XDISTANCE);
   m_y = (int)ObjectGetInteger(0,m_prefix+"BG",OBJPROP_YDISTANCE);

   RepositionAll();
   SavePosition();
   ChartRedraw(0);

   return true;
  }

//+------------------------------------------------------------------+
//| Elimina todos los objetos del panel (llamar en OnDeinit)         |
//+------------------------------------------------------------------+
void CDashboardPanel::Destroy(void)
  {
   ObjectsDeleteAll(0,m_prefix);
   ArrayResize(m_objNames,0);
   ArrayResize(m_objRelX,0);
   ArrayResize(m_objRelY,0);
   m_created = false;
   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
