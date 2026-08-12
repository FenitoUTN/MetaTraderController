//+------------------------------------------------------------------+
//|                                              DashboardPanel.mqh |
//|                     MetaTracer Governor - Panel visual en chart  |
//+------------------------------------------------------------------+
#property strict

//+------------------------------------------------------------------+
//| CDashboardPanel                                                   |
//| Dibuja un panel HUD (objetos de chart) con el estado del Governor:|
//| equity, PnL diario, filtros de horario/spread y estado de cuenta. |
//| Incluye un boton [?] que despliega una guia rapida de uso para   |
//| usuarios nuevos.                                                  |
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

   int               m_tutX;
   int               m_tutY;
   int               m_tutWidth;
   bool              m_tutorialCreated;
   bool              m_tutorialVisible;
   int               m_tutorialLineCount;
   string            m_helpButtonName;

   color             m_clrBg;
   color             m_clrBorder;
   color             m_clrAccent;
   color             m_clrText;
   color             m_clrMuted;
   color             m_clrOk;
   color             m_clrWarn;
   color             m_clrBad;

   void              EnsureRectangle(const string name,int x,int y,int w,int h,color bg,color border,int zOrder);
   void              EnsureLabel(const string name,int x,int y,color clr,int fontSize);
   void              SetText(const string name,const string text,color clr);
   void              SetVisible(const string name,bool visible);
   void              CreateTutorialPanel(void);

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
   void              Destroy(void);
  };

//+------------------------------------------------------------------+
//| Constructor: paleta de colores estilo panel oscuro/fintech       |
//+------------------------------------------------------------------+
CDashboardPanel::CDashboardPanel(void)
  {
   m_prefix   = "MTG_PANEL_";
   m_x        = 12;
   m_y        = 12;
   m_width    = 340;
   m_height   = 252;
   m_created  = false;

   m_tutX             = m_x+m_width+10;
   m_tutY             = m_y;
   m_tutWidth         = 360;
   m_tutorialCreated  = false;
   m_tutorialVisible  = false;
   m_tutorialLineCount= 0;
   m_helpButtonName   = m_prefix+"HELP_BTN";

   m_clrBg     = (color)C'18,22,30';
   m_clrBorder = (color)C'60,70,85';
   m_clrAccent = (color)C'0,180,230';
   m_clrText   = (color)C'225,230,235';
   m_clrMuted  = (color)C'140,150,160';
   m_clrOk     = (color)C'50,200,120';
   m_clrWarn   = (color)C'240,170,50';
   m_clrBad    = (color)C'235,70,80';
  }

//+------------------------------------------------------------------+
//| Crea (si no existe) un rectangulo de fondo/borde/acento          |
//+------------------------------------------------------------------+
void CDashboardPanel::EnsureRectangle(const string name,int x,int y,int w,int h,color bg,color border,int zOrder)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_BACK,false);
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
//| Crea (si no existe) una etiqueta de texto monoespaciada          |
//+------------------------------------------------------------------+
void CDashboardPanel::EnsureLabel(const string name,int x,int y,color clr,int fontSize)
  {
   if(ObjectFind(0,name)<0)
     {
      ObjectCreate(0,name,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
      ObjectSetString(0,name,OBJPROP_FONT,"Consolas");
      ObjectSetInteger(0,name,OBJPROP_ZORDER,5);
     }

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
//| Muestra u oculta un objeto sin borrarlo (trucode  timeframes)    |
//+------------------------------------------------------------------+
void CDashboardPanel::SetVisible(const string name,bool visible)
  {
   ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,visible ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS);
  }

//+------------------------------------------------------------------+
//| Construye la estructura fija del panel principal + boton ayuda   |
//+------------------------------------------------------------------+
void CDashboardPanel::Create(void)
  {
   EnsureRectangle(m_prefix+"BG",m_x,m_y,m_width,m_height,m_clrBg,m_clrBorder,0);
   EnsureRectangle(m_prefix+"ACCENT",m_x,m_y,m_width,3,m_clrAccent,m_clrAccent,1);

   int cx = m_x+14;
   int cy = m_y+14;

   EnsureLabel(m_prefix+"TITLE"   ,cx,cy      ,m_clrAccent,11);
   EnsureLabel(m_prefix+"TIME"    ,cx,cy+20   ,m_clrMuted ,8);
   EnsureLabel(m_prefix+"BALANCE" ,cx,cy+42   ,m_clrText  ,9);
   EnsureLabel(m_prefix+"EQUITY"  ,cx,cy+60   ,m_clrText  ,9);
   EnsureLabel(m_prefix+"PNL"     ,cx,cy+78   ,m_clrText  ,9);
   EnsureLabel(m_prefix+"LIMITS"  ,cx,cy+100  ,m_clrMuted ,9);
   EnsureLabel(m_prefix+"HOURS"   ,cx,cy+120  ,m_clrText  ,9);
   EnsureLabel(m_prefix+"SPREAD"  ,cx,cy+138  ,m_clrText  ,9);
   EnsureLabel(m_prefix+"POS"     ,cx,cy+156  ,m_clrMuted ,9);
   EnsureLabel(m_prefix+"EXPOSURE",cx,cy+174  ,m_clrText  ,9);
   EnsureLabel(m_prefix+"STATUS"  ,cx,cy+202  ,m_clrOk    ,11);

   SetText(m_prefix+"TITLE","METATRACER GOVERNOR",m_clrAccent);

   // Boton de ayuda [?] en la esquina superior derecha del panel
   if(ObjectFind(0,m_helpButtonName)<0)
     {
      ObjectCreate(0,m_helpButtonName,OBJ_BUTTON,0,0,0);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_XSIZE,24);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_YSIZE,20);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_XDISTANCE,m_x+m_width-34);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_YDISTANCE,m_y+8);
      ObjectSetString(0,m_helpButtonName,OBJPROP_TEXT,"?");
      ObjectSetString(0,m_helpButtonName,OBJPROP_FONT,"Consolas");
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_FONTSIZE,9);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_COLOR,m_clrText);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_BGCOLOR,(color)C'35,42,55');
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_BORDER_COLOR,m_clrAccent);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_ZORDER,10);
      ObjectSetInteger(0,m_helpButtonName,OBJPROP_STATE,false);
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

   EnsureRectangle(m_prefix+"TUT_BG",m_tutX,m_tutY,m_tutWidth,h,m_clrBg,m_clrAccent,0);

   int cx = m_tutX+14;
   int cy = m_tutY+14;

   for(int i=0;i<n;i++)
     {
      string name = StringFormat("%sTUT_%d",m_prefix,i);
      color  clr  = (i==0) ? m_clrAccent : m_clrText;
      int    size = (i==0) ? 10 : 9;
      EnsureLabel(name,cx,cy+i*14,clr,size);
      SetText(name,lines[i],clr);
     }

   m_tutorialCreated = true;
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

   color pnlColor      = (dailyPnLMoney>0.0) ? m_clrOk : (dailyPnLMoney<0.0 ? m_clrBad : m_clrMuted);
   color hoursColor    = hoursOk  ? m_clrOk : m_clrWarn;
   color spreadColor   = spreadOk ? m_clrOk : m_clrWarn;
   color exposureColor = exposureReduced ? m_clrBad : m_clrOk;
   color statusColor   = blocked  ? m_clrBad : m_clrOk;

   SetText(m_prefix+"TIME"   ,StringFormat("Servidor: %s",serverTime),m_clrMuted);
   SetText(m_prefix+"BALANCE",StringFormat("%-16s %.2f %s","Balance base:",dayStartBalance,currency),m_clrText);
   SetText(m_prefix+"EQUITY" ,StringFormat("%-16s %.2f %s","Equity:",equity,currency),m_clrText);
   SetText(m_prefix+"PNL"    ,StringFormat("%-16s %.2f %s (%.2f%%)","PnL diario:",dailyPnLMoney,currency,dailyPnLPercent),pnlColor);
   SetText(m_prefix+"LIMITS" ,StringFormat("Meta +%.2f%%  |  Perdida max -%.2f%%",targetProfitPercent,maxLossPercent),m_clrMuted);
   SetText(m_prefix+"HOURS"  ,StringFormat("%-16s %s [%s]","Horario:",hoursOk?"OK":"FUERA",hoursRange),hoursColor);
   SetText(m_prefix+"SPREAD" ,StringFormat("%-16s %.1f pips [max %.1f] %s","Spread "+symbol+":",spreadPips,maxSpreadPips,spreadOk?"OK":"ALTO"),spreadColor);
   SetText(m_prefix+"POS"    ,StringFormat("Posiciones gestionadas: %d",managedPositions),m_clrMuted);
   SetText(m_prefix+"EXPOSURE",StringFormat("%-16s %s","Exposicion:",exposureStatus),exposureColor);
   SetText(m_prefix+"STATUS" ,blocked ? StringFormat("[ BLOQUEADA ] %s",blockReason) : "[ OPERATIVA ]",statusColor);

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
      CreateTutorialPanel();

   m_tutorialVisible = !m_tutorialVisible;

   SetVisible(m_prefix+"TUT_BG",m_tutorialVisible);
   int n = m_tutorialLineCount;
   for(int i=0;i<n;i++)
      SetVisible(StringFormat("%sTUT_%d",m_prefix,i),m_tutorialVisible);

   ObjectSetInteger(0,m_helpButtonName,OBJPROP_STATE,false);
   ChartRedraw(0);

   return true;
  }

//+------------------------------------------------------------------+
//| Elimina todos los objetos del panel (llamar en OnDeinit)         |
//+------------------------------------------------------------------+
void CDashboardPanel::Destroy(void)
  {
   ObjectsDeleteAll(0,m_prefix);
   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
