//+------------------------------------------------------------------+
//|                                              ExposureManager.mqh |
//|                MetaTracer Governor - Exposicion correlacionada   |
//+------------------------------------------------------------------+
#property strict

#include <Trade/Trade.mqh>

//+------------------------------------------------------------------+
//| CExposureManager                                                  |
//| Agrupa las posiciones gestionadas por simbolos correlacionados   |
//| (usando historial de precios propio del broker, sin fuentes      |
//| externas) y reduce la exposicion cerrando posiciones cuando el   |
//| riesgo combinado de un grupo supera el limite configurado.       |
//+------------------------------------------------------------------+
class CExposureManager
  {
private:
   double            m_maxExposurePercent;
   double            m_corrThreshold;
   int               m_corrBars;
   double            m_noSLAssumedRiskPips;
   string            m_lastStatus;

   double            GetPipSize(const string symbol);
   double            EstimatePositionRisk(const ulong ticket);
   double            ComputeCorrelation(const string symbolA,const string symbolB);

public:
                     CExposureManager(void);

   void              Configure(double maxExposurePercent,double corrThreshold,int corrBars,double noSLAssumedRiskPips);
   void              Enforce(const ulong &managedTickets[],CTrade &trade);
   string            GetStatusText(void) const { return m_lastStatus; }
  };

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CExposureManager::CExposureManager(void)
  {
   m_maxExposurePercent  = 5.0;
   m_corrThreshold       = 0.7;
   m_corrBars            = 100;
   m_noSLAssumedRiskPips = 50.0;
   m_lastStatus          = "Sin evaluar";
  }

//+------------------------------------------------------------------+
//| Configura umbral de exposicion, correlacion y ventana de calculo |
//+------------------------------------------------------------------+
void CExposureManager::Configure(double maxExposurePercent,double corrThreshold,int corrBars,double noSLAssumedRiskPips)
  {
   m_maxExposurePercent  = maxExposurePercent;
   m_corrThreshold       = corrThreshold;
   m_corrBars            = MathMax(10,corrBars);
   m_noSLAssumedRiskPips = noSLAssumedRiskPips;
  }

//+------------------------------------------------------------------+
//| Tamano de un pip en precio (compensa cotizaciones de 3/5 digitos)|
//+------------------------------------------------------------------+
double CExposureManager::GetPipSize(const string symbol)
  {
   int    digits = (int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
   double point  = SymbolInfoDouble(symbol,SYMBOL_POINT);
   double multiplier = (digits==3 || digits==5) ? 10.0 : 1.0;
   return point*multiplier;
  }

//+------------------------------------------------------------------+
//| Estima el riesgo monetario de una posicion: distancia a su SL,  |
//| o una distancia asumida (InpNoSLAssumedRiskPips) si no tiene SL. |
//+------------------------------------------------------------------+
double CExposureManager::EstimatePositionRisk(const ulong ticket)
  {
   if(!PositionSelectByTicket(ticket))
      return 0.0;

   string symbol    = PositionGetString(POSITION_SYMBOL);
   double volume    = PositionGetDouble(POSITION_VOLUME);
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   double sl        = PositionGetDouble(POSITION_SL);

   double pip       = GetPipSize(symbol);
   double tickValue = SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE);
   double tickSize  = SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE);

   if(pip<=0.0 || tickValue<=0.0 || tickSize<=0.0)
      return 0.0;

   double pipValuePerLot = (pip/tickSize)*tickValue;
   double slDistancePips = (sl>0.0) ? MathAbs(openPrice-sl)/pip : m_noSLAssumedRiskPips;

   return volume*pipValuePerLot*slDistancePips;
  }

//+------------------------------------------------------------------+
//| Correlacion de Pearson entre los cierres recientes de dos        |
//| simbolos (misma cantidad de barras H1, datos propios del broker).|
//| Devuelve 0.0 si no hay suficiente historial (evita agrupar por   |
//| error ante datos insuficientes).                                  |
//+------------------------------------------------------------------+
double CExposureManager::ComputeCorrelation(const string symbolA,const string symbolB)
  {
   if(symbolA==symbolB)
      return 1.0;

   SymbolSelect(symbolA,true);
   SymbolSelect(symbolB,true);

   double closesA[];
   double closesB[];

   int gotA = CopyClose(symbolA,PERIOD_H1,0,m_corrBars,closesA);
   int gotB = CopyClose(symbolB,PERIOD_H1,0,m_corrBars,closesB);

   if(gotA<m_corrBars || gotB<m_corrBars || m_corrBars<10)
      return 0.0;

   double meanA=0.0, meanB=0.0;
   for(int i=0;i<m_corrBars;i++)
     {
      meanA += closesA[i];
      meanB += closesB[i];
     }
   meanA/=m_corrBars;
   meanB/=m_corrBars;

   double cov=0.0, varA=0.0, varB=0.0;
   for(int i=0;i<m_corrBars;i++)
     {
      double da = closesA[i]-meanA;
      double db = closesB[i]-meanB;
      cov  += da*db;
      varA += da*da;
      varB += db*db;
     }

   double denom = MathSqrt(varA*varB);
   if(denom<=0.0)
      return 0.0;

   return cov/denom;
  }

//+------------------------------------------------------------------+
//| Agrupa las posiciones gestionadas por correlacion y, si el       |
//| riesgo neto combinado de un grupo supera el limite configurado, |
//| cierra las posiciones mas pequenas del grupo hasta volver a      |
//| estar dentro del limite.                                          |
//+------------------------------------------------------------------+
void CExposureManager::Enforce(const ulong &managedTickets[],CTrade &trade)
  {
   int total = ArraySize(managedTickets);
   if(total<2)
     {
      m_lastStatus = "OK (menos de 2 posiciones, sin riesgo combinado)";
      return;
     }

   string symbols[];
   double risks[];
   int    signs[];      // +1 = compra, -1 = venta
   int    cluster[];    // indice de grupo asignado, -1 = sin asignar

   ArrayResize(symbols,total);
   ArrayResize(risks,total);
   ArrayResize(signs,total);
   ArrayResize(cluster,total);

   for(int i=0;i<total;i++)
     {
      if(!PositionSelectByTicket(managedTickets[i]))
        {
         symbols[i]="";
         risks[i]=0.0;
         signs[i]=1;
         cluster[i]=-2; // invalido, se ignora
         continue;
        }

      symbols[i] = PositionGetString(POSITION_SYMBOL);
      risks[i]   = EstimatePositionRisk(managedTickets[i]);
      signs[i]   = (PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY) ? 1 : -1;
      cluster[i] = -1;
     }

   double worstUsedPercent = 0.0;
   int    totalClosed      = 0;
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double maxRiskMoney = balance*(m_maxExposurePercent/100.0);

   int nextCluster = 0;

   for(int i=0;i<total;i++)
     {
      if(cluster[i]!=-1)
         continue; // ya asignado o invalido

      cluster[i] = nextCluster;
      double corrSign[]; // signo de correlacion de cada miembro respecto a la referencia i
      ArrayResize(corrSign,total);
      corrSign[i] = 1.0;

      for(int j=i+1;j<total;j++)
        {
         if(cluster[j]!=-1)
            continue;

         double corr = ComputeCorrelation(symbols[i],symbols[j]);
         if(MathAbs(corr)>=m_corrThreshold)
           {
            cluster[j]   = nextCluster;
            corrSign[j]  = (corr>=0.0) ? 1.0 : -1.0;
           }
        }

      // Riesgo neto del grupo (positivo = mismo lado del mercado)
      double netRisk = 0.0;
      int membersCount = 0;
      for(int k=0;k<total;k++)
        {
         if(cluster[k]!=nextCluster)
            continue;
         netRisk += signs[k]*corrSign[k]*risks[k];
         membersCount++;
        }

      if(membersCount>=2)
        {
         double usedPercent = (balance>0.0) ? (MathAbs(netRisk)/balance*100.0) : 0.0;
         if(usedPercent>worstUsedPercent)
            worstUsedPercent = usedPercent;

         if(MathAbs(netRisk)>maxRiskMoney)
           {
            // Cierra primero las posiciones con menor riesgo individual del grupo,
            // hasta volver a estar dentro del limite configurado.
            bool removed = true;
            while(MathAbs(netRisk)>maxRiskMoney && removed)
              {
               removed = false;
               int smallestIdx = -1;
               double smallestRisk = -1.0;

               for(int k=0;k<total;k++)
                 {
                  if(cluster[k]!=nextCluster)
                     continue;
                  if(risks[k]<=0.0)
                     continue;
                  if(smallestIdx==-1 || risks[k]<smallestRisk)
                    {
                     smallestIdx  = k;
                     smallestRisk = risks[k];
                    }
                 }

               if(smallestIdx!=-1)
                 {
                  if(trade.PositionClose(managedTickets[smallestIdx]))
                    {
                     PrintFormat("MetaTracer: exposicion correlacionada excedida, cerrada posicion ticket=%I64u (%s)",
                                 managedTickets[smallestIdx],symbols[smallestIdx]);
                     netRisk -= signs[smallestIdx]*corrSign[smallestIdx]*risks[smallestIdx];
                     risks[smallestIdx] = 0.0; // ya cerrada, no volver a contarla
                     totalClosed++;
                     removed = true;
                    }
                  else
                     PrintFormat("MetaTracer: fallo al reducir exposicion, ticket=%I64u err=%d",
                                 managedTickets[smallestIdx],GetLastError());
                 }
              }
           }
        }

      nextCluster++;
     }

   if(totalClosed>0)
      m_lastStatus = StringFormat("REDUCIDA: %d posicion(es) cerrada(s) por exceso de exposicion correlacionada",totalClosed);
   else
      m_lastStatus = StringFormat("OK (%.2f%% de %.2f%% max)",worstUsedPercent,m_maxExposurePercent);
  }
//+------------------------------------------------------------------+
