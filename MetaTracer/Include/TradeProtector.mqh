//+------------------------------------------------------------------+
//|                                               TradeProtector.mqh |
//|                          MetaTracer Governor - Proteccion Trade  |
//+------------------------------------------------------------------+
#property strict

#include <Trade/Trade.mqh>

//+------------------------------------------------------------------+
//| CTradeProtector                                                   |
//| Aplica Breakeven y Trailing Stop dinamico sobre posiciones        |
//| abiertas, identificadas por su ticket.                           |
//+------------------------------------------------------------------+
class CTradeProtector
  {
private:
   CTrade            m_trade;

   double            GetPipSize(const string symbol);

public:
                     CTradeProtector(void);

   void              SetMagicNumber(const long magic);

   bool              ApplyBreakeven(const ulong ticket,double triggerPips,double offsetPips);
   bool              ApplyTrailingStop(const ulong ticket,double startPips,double stepPips);
  };

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CTradeProtector::CTradeProtector(void)
  {
   m_trade.SetTypeFillingBySymbol(_Symbol);
  }

//+------------------------------------------------------------------+
//| Fija el Magic Number usado por CTrade al modificar posiciones    |
//+------------------------------------------------------------------+
void CTradeProtector::SetMagicNumber(const long magic)
  {
   m_trade.SetExpertMagicNumber(magic);
  }

//+------------------------------------------------------------------+
//| Tamano de un pip en precio (compensa cotizaciones de 3/5 digitos)|
//+------------------------------------------------------------------+
double CTradeProtector::GetPipSize(const string symbol)
  {
   int    digits = (int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
   double point  = SymbolInfoDouble(symbol,SYMBOL_POINT);

   double multiplier = (digits==3 || digits==5) ? 10.0 : 1.0;
   return point*multiplier;
  }

//+------------------------------------------------------------------+
//| Mueve el Stop Loss al precio de entrada + pips de resguardo      |
//| una vez que la posicion alcanza la distancia objetivo (trigger). |
//| No hace nada si el Breakeven ya fue aplicado previamente.        |
//+------------------------------------------------------------------+
bool CTradeProtector::ApplyBreakeven(const ulong ticket,double triggerPips,double offsetPips)
  {
   if(!PositionSelectByTicket(ticket))
      return false;

   string symbol    = PositionGetString(POSITION_SYMBOL);
   long   posType   = PositionGetInteger(POSITION_TYPE);
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   double currentSL = PositionGetDouble(POSITION_SL);
   double tp        = PositionGetDouble(POSITION_TP);
   int    digits    = (int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);

   double pip = GetPipSize(symbol);
   if(pip<=0.0)
      return false;

   if(posType==POSITION_TYPE_BUY)
     {
      double bid        = SymbolInfoDouble(symbol,SYMBOL_BID);
      double profitPips = (bid-openPrice)/pip;
      if(profitPips<triggerPips)
         return false;

      double beSL = NormalizeDouble(openPrice+offsetPips*pip,digits);
      if(currentSL>=beSL) // ya esta en breakeven o mejor
         return false;

      if(!m_trade.PositionModify(ticket,beSL,tp))
        {
         PrintFormat("MetaTracer: fallo Breakeven BUY ticket=%I64u err=%d",ticket,GetLastError());
         return false;
        }
      return true;
     }

   if(posType==POSITION_TYPE_SELL)
     {
      double ask        = SymbolInfoDouble(symbol,SYMBOL_ASK);
      double profitPips  = (openPrice-ask)/pip;
      if(profitPips<triggerPips)
         return false;

      double beSL = NormalizeDouble(openPrice-offsetPips*pip,digits);
      if(currentSL>0.0 && currentSL<=beSL) // ya esta en breakeven o mejor
         return false;

      if(!m_trade.PositionModify(ticket,beSL,tp))
        {
         PrintFormat("MetaTracer: fallo Breakeven SELL ticket=%I64u err=%d",ticket,GetLastError());
         return false;
        }
      return true;
     }

   return false;
  }

//+------------------------------------------------------------------+
//| Ajusta el Stop Loss a una distancia fija (stepPips) detras del   |
//| precio actual, una vez superada la distancia de arranque         |
//| (startPips). El SL solo se mueve a favor de la operacion.        |
//+------------------------------------------------------------------+
bool CTradeProtector::ApplyTrailingStop(const ulong ticket,double startPips,double stepPips)
  {
   if(stepPips<=0.0)
      return false;

   if(!PositionSelectByTicket(ticket))
      return false;

   string symbol    = PositionGetString(POSITION_SYMBOL);
   long   posType   = PositionGetInteger(POSITION_TYPE);
   double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
   double currentSL = PositionGetDouble(POSITION_SL);
   double tp        = PositionGetDouble(POSITION_TP);
   int    digits    = (int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);

   double pip = GetPipSize(symbol);
   if(pip<=0.0)
      return false;

   if(posType==POSITION_TYPE_BUY)
     {
      double bid        = SymbolInfoDouble(symbol,SYMBOL_BID);
      double profitPips  = (bid-openPrice)/pip;
      if(profitPips<startPips)
         return false;

      double newSL = NormalizeDouble(bid-stepPips*pip,digits);
      if(newSL<=openPrice)          // la fase de Breakeven se encarga de este tramo
         return false;
      if(currentSL>0.0 && newSL<=currentSL) // solo avanzar, nunca retroceder
         return false;

      if(!m_trade.PositionModify(ticket,newSL,tp))
        {
         PrintFormat("MetaTracer: fallo Trailing BUY ticket=%I64u err=%d",ticket,GetLastError());
         return false;
        }
      return true;
     }

   if(posType==POSITION_TYPE_SELL)
     {
      double ask        = SymbolInfoDouble(symbol,SYMBOL_ASK);
      double profitPips  = (openPrice-ask)/pip;
      if(profitPips<startPips)
         return false;

      double newSL = NormalizeDouble(ask+stepPips*pip,digits);
      if(newSL>=openPrice)
         return false;
      if(currentSL>0.0 && newSL>=currentSL)
         return false;

      if(!m_trade.PositionModify(ticket,newSL,tp))
        {
         PrintFormat("MetaTracer: fallo Trailing SELL ticket=%I64u err=%d",ticket,GetLastError());
         return false;
        }
      return true;
     }

   return false;
  }
//+------------------------------------------------------------------+
