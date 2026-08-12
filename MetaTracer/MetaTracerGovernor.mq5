//+------------------------------------------------------------------+
//|                                          MetaTracerGovernor.mq5 |
//|                     Gobernador de riesgo, PnL y proteccion de    |
//|                     capital para MetaTrader 5.                  |
//+------------------------------------------------------------------+
#property copyright "MetaTracer"
#property version   "1.00"
#property description "MetaTracer Governor - Control de PnL diario, filtros de riesgo, Breakeven y Trailing Stop."
#property strict

#include <Trade/Trade.mqh>
#include "Include\RiskManager.mqh"
#include "Include\TradeProtector.mqh"
#include "Include\ExposureManager.mqh"
#include "Include\DashboardPanel.mqh"

//===================== PARAMETROS DE ENTRADA =======================//

input group "==== Control de PnL Diario ===="
input double InpMaxDailyLossPercent  = 3.0;      // Perdida maxima diaria (%)
input double InpTargetProfitPercent  = 5.0;      // Meta de ganancia diaria (%)

input group "==== Riesgo por Operacion ===="
input double InpRiskPercent          = 1.0;      // Riesgo por operacion (%) - usado por CalculateLotSize

input group "==== Filtro de Spread ===="
input double InpMaxSpreadPips        = 3.0;      // Umbral maximo de spread (pips)

input group "==== Horario de Operacion (hora de servidor) ===="
input string InpStartTime            = "08:00";  // Hora de inicio HH:MM
input string InpEndTime              = "20:00";  // Hora de fin HH:MM

input group "==== Breakeven ===="
input bool   InpUseBreakeven         = true;     // Activar Breakeven
input double InpBETriggerPips        = 20.0;     // Distancia para activar BE (pips)
input double InpBEOffsetPips         = 2.0;      // Pips de resguardo sobre entrada

input group "==== Trailing Stop ===="
input bool   InpUseTrailing          = true;     // Activar Trailing Stop
input double InpTrailStartPips       = 30.0;     // Distancia de arranque (pips)
input double InpTrailStepPips        = 10.0;     // Distancia del SL al precio (pips)

input group "==== Exposicion Correlacionada ===="
input bool   InpUseExposureControl          = true; // Activar control de exposicion correlacionada
input double InpMaxCorrelatedExposurePercent = 5.0;  // Riesgo combinado max por grupo correlacionado (%)
input double InpCorrelationThreshold         = 0.7;  // |correlacion| minima para agrupar simbolos
input int    InpCorrelationBars              = 100;  // Barras H1 usadas para calcular correlacion
input double InpNoSLAssumedRiskPips          = 50.0; // Riesgo asumido (pips) si la posicion no tiene SL

input group "==== General ===="
input ulong  InpMagicFilter          = 0;        // Magic a gestionar (0 = todas las posiciones)

//===================== VARIABLES GLOBALES ==========================//

CRiskManager      g_risk;
CTradeProtector   g_protector;
CExposureManager  g_exposure;
CTrade            g_trade;
CDashboardPanel   g_dashboard;

double            g_dayStartBalance = 0.0;
datetime          g_currentDay      = 0;
bool              g_tradingBlocked  = false;
string            g_blockReason     = "";

//+------------------------------------------------------------------+
//| Indica si el ticket de la posicion debe ser gestionado por el    |
//| Governor, segun el filtro de Magic Number configurado.           |
//+------------------------------------------------------------------+
bool IsManagedPosition(const ulong ticket)
  {
   if(InpMagicFilter==0)
      return true;

   long magic = PositionGetInteger(POSITION_MAGIC);
   return ((ulong)magic==InpMagicFilter);
  }

//+------------------------------------------------------------------+
//| Detecta cambio de dia (hora servidor) y reinicia el baseline de  |
//| balance diario y los bloqueos de seguridad.                      |
//+------------------------------------------------------------------+
void CheckNewTradingDay(void)
  {
   MqlDateTime tm;
   TimeToStruct(TimeCurrent(),tm);

   datetime dayStamp = StringToTime(StringFormat("%04d.%02d.%02d",tm.year,tm.mon,tm.day));

   if(dayStamp!=g_currentDay)
     {
      g_currentDay      = dayStamp;
      g_dayStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      g_tradingBlocked  = false;
      g_blockReason     = "";
      PrintFormat("MetaTracer: nuevo dia de trading. Balance base = %.2f",g_dayStartBalance);
     }
  }

//+------------------------------------------------------------------+
//| Recolecta los tickets de todas las posiciones gestionadas por el |
//| Governor (segun el filtro de Magic Number configurado).          |
//+------------------------------------------------------------------+
void CollectManagedTickets(ulong &tickets[])
  {
   ArrayResize(tickets,0);

   for(int i=PositionsTotal()-1; i>=0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket==0)
         continue;
      if(!IsManagedPosition(ticket))
         continue;

      int n = ArraySize(tickets);
      ArrayResize(tickets,n+1);
      tickets[n] = ticket;
     }
  }

//+------------------------------------------------------------------+
//| Cierra todas las posiciones gestionadas (cierre masivo de        |
//| seguridad) al alcanzar un limite de PnL diario.                  |
//+------------------------------------------------------------------+
void CloseAllManagedPositions(const ulong &tickets[])
  {
   for(int i=0; i<ArraySize(tickets); i++)
     {
      if(!g_trade.PositionClose(tickets[i]))
         PrintFormat("MetaTracer: fallo al cerrar posicion ticket=%I64u err=%d",tickets[i],GetLastError());
     }
  }

//+------------------------------------------------------------------+
//| Aplica Breakeven y Trailing Stop a cada posicion gestionada.     |
//+------------------------------------------------------------------+
void ManageOpenPositions(const ulong &tickets[])
  {
   for(int i=0; i<ArraySize(tickets); i++)
     {
      if(InpUseBreakeven)
         g_protector.ApplyBreakeven(tickets[i],InpBETriggerPips,InpBEOffsetPips);

      if(InpUseTrailing)
         g_protector.ApplyTrailingStop(tickets[i],InpTrailStartPips,InpTrailStepPips);
     }
  }

//+------------------------------------------------------------------+
//| Evalua el PnL diario. Si se alcanza la meta de ganancia o la     |
//| perdida maxima, ejecuta cierre masivo y bloquea nuevas           |
//| operaciones hasta el proximo dia de trading.                     |
//+------------------------------------------------------------------+
void EnforceDailyEquityControl(const double dailyPnLPercent,const ulong &tickets[])
  {
   if(g_tradingBlocked)
      return;

   if(dailyPnLPercent>=InpTargetProfitPercent)
     {
      CloseAllManagedPositions(tickets);
      g_tradingBlocked = true;
      g_blockReason     = "Meta de ganancia diaria alcanzada";
      PrintFormat("MetaTracer: %s (%.2f%%). Cuenta bloqueada hasta el proximo dia.",g_blockReason,dailyPnLPercent);
     }
   else if(dailyPnLPercent<=-InpMaxDailyLossPercent)
     {
      CloseAllManagedPositions(tickets);
      g_tradingBlocked = true;
      g_blockReason     = "Perdida maxima diaria alcanzada";
      PrintFormat("MetaTracer: %s (%.2f%%). Cuenta bloqueada hasta el proximo dia.",g_blockReason,dailyPnLPercent);
     }
  }

//+------------------------------------------------------------------+
//| Dibuja el dashboard de estado en pantalla (panel de objetos).    |
//+------------------------------------------------------------------+
void UpdateDashboard(const double dailyPnLMoney,const double dailyPnLPercent,const int managedCount)
  {
   bool   hoursOk    = g_risk.IsWithinTradingHours();
   bool   spreadOk   = g_risk.IsSpreadAcceptable(_Symbol);
   double spreadPips = g_risk.GetCurrentSpreadPips(_Symbol);
   string hoursRange = StringFormat("%s-%s",InpStartTime,InpEndTime);
   string exposureStatus = InpUseExposureControl ? g_exposure.GetStatusText() : "desactivado";
   bool   exposureReduced = (StringFind(exposureStatus,"REDUCIDA")>=0);

   g_dashboard.Update(TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),
                       AccountInfoString(ACCOUNT_CURRENCY),
                       g_dayStartBalance,
                       AccountInfoDouble(ACCOUNT_EQUITY),
                       dailyPnLMoney,
                       dailyPnLPercent,
                       InpTargetProfitPercent,
                       InpMaxDailyLossPercent,
                       hoursOk,
                       hoursRange,
                       spreadOk,
                       spreadPips,
                       InpMaxSpreadPips,
                       _Symbol,
                       managedCount,
                       exposureStatus,
                       exposureReduced,
                       g_tradingBlocked,
                       g_blockReason);
  }

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   g_risk.Configure(InpMaxSpreadPips,InpStartTime,InpEndTime);
   g_protector.SetMagicNumber((long)InpMagicFilter);
   g_exposure.Configure(InpMaxCorrelatedExposurePercent,InpCorrelationThreshold,InpCorrelationBars,InpNoSLAssumedRiskPips);
   g_trade.SetExpertMagicNumber((long)InpMagicFilter);

   g_currentDay = 0; // fuerza el calculo del baseline diario en el primer tick
   CheckNewTradingDay();

   g_dashboard.Create();

   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   g_dashboard.Destroy();
  }

//+------------------------------------------------------------------+
//| Maneja eventos del chart: click en el boton [?] de ayuda, y      |
//| arrastre del panel para reposicionarlo.                          |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_OBJECT_CLICK)
      g_dashboard.OnObjectClick(sparam);
   else if(id==CHARTEVENT_OBJECT_DRAG)
      g_dashboard.OnObjectDrag(sparam);
  }

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   CheckNewTradingDay();

   ulong managedTickets[];
   CollectManagedTickets(managedTickets);

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double dailyPnLMoney = equity-g_dayStartBalance;
   double dailyPnLPercent = (g_dayStartBalance>0.0) ? (dailyPnLMoney/g_dayStartBalance*100.0) : 0.0;

   // Control estricto de equidad: cierre masivo y bloqueo si se tocan los limites diarios
   EnforceDailyEquityControl(dailyPnLPercent,managedTickets);

   // Gestion de Breakeven / Trailing sobre posiciones abiertas
   ManageOpenPositions(managedTickets);

   // Control de exposicion combinada en simbolos correlacionados
   if(InpUseExposureControl)
      g_exposure.Enforce(managedTickets,g_trade);

   UpdateDashboard(dailyPnLMoney,dailyPnLPercent,ArraySize(managedTickets));
  }
//+------------------------------------------------------------------+
