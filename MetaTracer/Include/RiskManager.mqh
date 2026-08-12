//+------------------------------------------------------------------+
//|                                                 RiskManager.mqh |
//|                                   MetaTracer Governor - Riesgo  |
//+------------------------------------------------------------------+
#property strict

//+------------------------------------------------------------------+
//| CRiskManager                                                     |
//| Calcula lotaje por riesgo, y valida filtros de horario y spread. |
//+------------------------------------------------------------------+
class CRiskManager
  {
private:
   double            m_maxSpreadPips;
   int               m_startHour;
   int               m_startMin;
   int               m_endHour;
   int               m_endMin;

   void              ParseTimeString(const string timeStr,int &hour,int &minute);

public:
                     CRiskManager(void);

   void              Configure(double maxSpreadPips,const string startTime,const string endTime);

   double            GetPipSize(const string symbol);
   double            GetCurrentSpreadPips(const string symbol);

   double            CalculateLotSize(const string symbol,double riskPercent,double slPips);
   bool              IsWithinTradingHours(void);
   bool              IsSpreadAcceptable(const string symbol);
  };

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CRiskManager::CRiskManager(void)
  {
   m_maxSpreadPips = 3.0;
   m_startHour     = 0;
   m_startMin      = 0;
   m_endHour       = 23;
   m_endMin        = 59;
  }

//+------------------------------------------------------------------+
//| Configura umbral de spread y ventana horaria de operacion        |
//+------------------------------------------------------------------+
void CRiskManager::Configure(double maxSpreadPips,const string startTime,const string endTime)
  {
   m_maxSpreadPips = maxSpreadPips;
   ParseTimeString(startTime,m_startHour,m_startMin);
   ParseTimeString(endTime,m_endHour,m_endMin);
  }

//+------------------------------------------------------------------+
//| Convierte "HH:MM" en horas/minutos, con limites seguros          |
//+------------------------------------------------------------------+
void CRiskManager::ParseTimeString(const string timeStr,int &hour,int &minute)
  {
   hour   = 0;
   minute = 0;

   string parts[];
   int n = StringSplit(timeStr,':',parts);

   if(n>=1)
      hour = (int)StringToInteger(parts[0]);
   if(n>=2)
      minute = (int)StringToInteger(parts[1]);

   hour   = (int)MathMax(0.0,MathMin(23.0,(double)hour));
   minute = (int)MathMax(0.0,MathMin(59.0,(double)minute));
  }

//+------------------------------------------------------------------+
//| Tamano de un pip en precio (compensa cotizaciones de 3/5 digitos)|
//+------------------------------------------------------------------+
double CRiskManager::GetPipSize(const string symbol)
  {
   int    digits = (int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
   double point  = SymbolInfoDouble(symbol,SYMBOL_POINT);

   double multiplier = (digits==3 || digits==5) ? 10.0 : 1.0;
   return point*multiplier;
  }

//+------------------------------------------------------------------+
//| Spread actual del simbolo expresado en pips                      |
//+------------------------------------------------------------------+
double CRiskManager::GetCurrentSpreadPips(const string symbol)
  {
   double ask = SymbolInfoDouble(symbol,SYMBOL_ASK);
   double bid = SymbolInfoDouble(symbol,SYMBOL_BID);
   double pip = GetPipSize(symbol);

   if(pip<=0.0)
      return 0.0;

   return (ask-bid)/pip;
  }

//+------------------------------------------------------------------+
//| Calcula el lotaje segun riesgo (%), balance y distancia de SL.   |
//| Se ajusta al SYMBOL_VOLUME_STEP y a los limites min/max del      |
//| broker para el simbolo indicado.                                  |
//+------------------------------------------------------------------+
double CRiskManager::CalculateLotSize(const string symbol,double riskPercent,double slPips)
  {
   if(riskPercent<=0.0 || slPips<=0.0)
      return 0.0;

   double balance   = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskMoney = balance*(riskPercent/100.0);

   double tickValue = SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE);
   double tickSize  = SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE);
   double pipSize   = GetPipSize(symbol);

   if(tickValue<=0.0 || tickSize<=0.0 || pipSize<=0.0)
      return 0.0;

   // Valor monetario de un pip para 1.0 lote
   double pipValuePerLot = (pipSize/tickSize)*tickValue;
   if(pipValuePerLot<=0.0)
      return 0.0;

   double rawLots = riskMoney/(slPips*pipValuePerLot);

   double volMin  = SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN);
   double volMax  = SymbolInfoDouble(symbol,SYMBOL_VOLUME_MAX);
   double volStep = SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP);
   if(volStep<=0.0)
      volStep = 0.01;

   // Redondeo hacia abajo al paso de volumen del broker (nunca sobre-arriesgar)
   double lots = MathFloor(rawLots/volStep)*volStep;
   lots = MathMax(lots,volMin);
   lots = MathMin(lots,volMax);
   lots = NormalizeDouble(lots,2);

   return lots;
  }

//+------------------------------------------------------------------+
//| Valida si la hora de servidor esta dentro de la ventana operativa|
//| Soporta ventanas que cruzan medianoche (ej: 22:00 -> 06:00).     |
//+------------------------------------------------------------------+
bool CRiskManager::IsWithinTradingHours(void)
  {
   MqlDateTime tm;
   TimeToStruct(TimeCurrent(),tm);

   int nowMinutes   = tm.hour*60+tm.min;
   int startMinutes = m_startHour*60+m_startMin;
   int endMinutes   = m_endHour*60+m_endMin;

   if(startMinutes==endMinutes)
      return true; // ventana de 24hs

   if(startMinutes<endMinutes)
      return (nowMinutes>=startMinutes && nowMinutes<endMinutes);

   // ventana nocturna que cruza medianoche
   return (nowMinutes>=startMinutes || nowMinutes<endMinutes);
  }

//+------------------------------------------------------------------+
//| Valida que el spread actual no supere el umbral configurado     |
//+------------------------------------------------------------------+
bool CRiskManager::IsSpreadAcceptable(const string symbol)
  {
   return (GetCurrentSpreadPips(symbol)<=m_maxSpreadPips);
  }
//+------------------------------------------------------------------+
