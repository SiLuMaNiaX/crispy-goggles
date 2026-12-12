//+------------------------------------------------------------------+
//| StructureOTE_EA.mq5                                               |
//| Places the OTE limit order from the Structure Bias & OTE engine   |
//| on XAUUSD: entry at the 0.705 pullback of the current leg, stop   |
//| beyond the protected level, target at the leg extreme, lots from  |
//| your risk. One trade at a time.                                   |
//| Education only. Not financial advice. Test on demo first.         |
//+------------------------------------------------------------------+
#property copyright   "Structure Bias & OTE Setup"
#property version     "1.00"
#property description "OTE limit-order EA for XAUUSD built on market structure (BOS / CHoCH / protected level)."
#property description "Test in the Strategy Tester and on a demo account before any live use."

#include <Trade\Trade.mqh>
#include <StructureOTE.mqh>

enum ENUM_RISK_MODE  { RISK_PCT_BALANCE = 0, RISK_PCT_EQUITY = 1, RISK_FIXED = 2 };
enum ENUM_MIN_GRADE  { GRADE_D = 0, GRADE_C = 1, GRADE_B = 2, GRADE_A = 3 };    // D = OTE only ... A = 3+ confluences

input group "Market structure"
input int              InpSwingLen     = 5;                 // Swing length (bars each side)
input bool             InpByClose      = true;              // Break confirmed by close (false = wick)
input ENUM_TIMEFRAMES  InpHtf          = PERIOD_CURRENT;    // Higher timeframe (Current = auto)
input int              InpHistoryBars  = 1500;              // Bars the engine reads each new bar

input group "OTE setup"
input double           InpOteLo        = 0.62;              // OTE zone from
input double           InpOteHi        = 0.79;              // OTE zone to
input double           InpEntryFib     = 0.705;             // Limit entry at retracement
input double           InpStopBuf      = 0.10;              // Stop buffer beyond protected level (x ATR 14)
input ENUM_SOTE_TARGET InpTarget       = SOTE_TARGET_LEG;   // Target
input double           InpMinRR        = 1.5;               // Minimum R:R
input bool             InpNeedHtf      = true;              // Only trade with the higher-timeframe trend
input double           InpFvgMin       = 0.10;              // Minimum FVG size (x ATR 14)
input ENUM_MIN_GRADE   InpMinGrade     = GRADE_C;           // Minimum confluence grade

input group "Risk"
input ENUM_RISK_MODE   InpRiskMode     = RISK_PCT_BALANCE;  // Risk based on
input double           InpRisk         = 0.5;               // Risk per trade (% or account currency)
input double           InpMaxLots      = 2.0;               // Max lots (0 = broker max)
input double           InpMinStop      = 3.0;               // Min stop distance in price (USD on XAUUSD)
input double           InpMaxStop      = 40.0;              // Max stop distance in price (0 = off)
input double           InpMaxSpread    = 0.60;              // Max spread in price to place/modify orders
input double           InpDailyLossPct = 3.0;               // Stop for the day after this % loss (0 = off)

input group "Trade management"
input bool             InpAllowBuys    = true;              // Allow buys
input bool             InpAllowSells   = true;              // Allow sells
input double           InpBreakEvenR   = 1.0;               // Move stop to entry at this R (0 = off)
input bool             InpCloseOnChoch = true;              // Close on a CHoCH against the position
input int              InpSessionStart = 1;                 // Trading starts (server hour)
input int              InpSessionEnd   = 22;                // Trading ends (server hour)
input bool             InpCancelOffHrs = true;              // Delete the pending order outside the session

input group "General"
input ulong            InpMagic        = 260512;            // Magic number
input bool             InpGoldOnly     = true;              // Refuse to run on symbols other than gold
input bool             InpVerbose      = true;              // Print decisions to the Experts log

CTrade          g_trade;
CStructureOTE   g_eng;
CHtfTrack       g_htf;
SOteParams      g_par;
ENUM_TIMEFRAMES g_htfTf;
bool            g_htfValid = false;
datetime        g_lastBarTime = 0;
int             g_lastEv = 0;
int             g_dayKey = -1;
double          g_dayStartBal = 0;
datetime        g_legTime = 0;      // open time of the current leg's protected bar
datetime        g_tradedLeg = 0;    // leg that already produced a fill (one trade per leg)

//+------------------------------------------------------------------+
void Log(string s)
  {
   if(InpVerbose)
      Print("[SOTE ", _Symbol, " ", SoteTfName(_Period), "] ", s);
  }

//+------------------------------------------------------------------+
int OnInit()
  {
   string up = _Symbol;
   StringToUpper(up);
   if(InpGoldOnly && StringFind(up, "XAU") < 0 && StringFind(up, "GOLD") < 0)
     {
      Print("StructureOTE_EA is set up for XAUUSD. Attach it to a gold chart, or set 'Refuse to run on symbols other than gold' to false.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpSwingLen < 2 || InpOteLo >= InpOteHi || InpEntryFib <= 0 || InpEntryFib >= 1 || InpRisk <= 0)
     {
      Print("StructureOTE_EA: check the inputs (swing length >= 2, OTE from < to, entry between 0 and 1, risk > 0).");
      return INIT_PARAMETERS_INCORRECT;
     }
   g_par.swingLen   = InpSwingLen;
   g_par.byClose    = InpByClose;
   g_par.oteLo      = InpOteLo;
   g_par.oteHi      = InpOteHi;
   g_par.entryFib   = InpEntryFib;
   g_par.stopBufAtr = InpStopBuf;
   g_par.targetMode = InpTarget;
   g_par.minRR      = InpMinRR;
   g_par.needHtf    = InpNeedHtf;
   g_par.fvgMinAtr  = InpFvgMin;
   g_eng.P = g_par;
   g_htfTf = (InpHtf == PERIOD_CURRENT) ? SoteAutoHtf(_Period) : InpHtf;
   g_htfValid = PeriodSeconds(g_htfTf) > PeriodSeconds(_Period);

   g_trade.SetExpertMagicNumber(InpMagic);
   g_trade.SetTypeFillingBySymbol(_Symbol);
   g_trade.SetDeviationInPoints(30);
   Log("started. Higher TF " + SoteTfName(g_htfTf) + (g_htfValid ? "" : " (not higher than chart: HTF filter off)"));
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason) {}

//+------------------------------------------------------------------+
//| Helpers                                                           |
//+------------------------------------------------------------------+
double NormPrice(double p)
  {
   double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(ts <= 0)
      ts = _Point;
   return NormalizeDouble(MathRound(p / ts) * ts, _Digits);
  }

double RiskMoney(void)
  {
   if(InpRiskMode == RISK_FIXED)
      return InpRisk;
   double base = (InpRiskMode == RISK_PCT_EQUITY) ? AccountInfoDouble(ACCOUNT_EQUITY) : AccountInfoDouble(ACCOUNT_BALANCE);
   return base * InpRisk / 100.0;
  }

bool InSession(void)
  {
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(InpSessionStart == InpSessionEnd)
      return true;
   if(InpSessionStart < InpSessionEnd)
      return dt.hour >= InpSessionStart && dt.hour < InpSessionEnd;
   return dt.hour >= InpSessionStart || dt.hour < InpSessionEnd;      // session over midnight
  }

double SpreadPrice(void)
  {
   return SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
  }

int GradeRank(string g)
  {
   if(g == "A") return 3;
   if(g == "B") return 2;
   if(g == "C") return 1;
   return 0;
  }

//--- daily loss guard: realised + floating loss since the day's first tick
bool DailyLossHit(void)
  {
   if(InpDailyLossPct <= 0)
      return false;
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int key = dt.year * 1000 + dt.day_of_year;
   if(key != g_dayKey)
     {
      g_dayKey = key;
      g_dayStartBal = AccountInfoDouble(ACCOUNT_BALANCE);
     }
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   return g_dayStartBal > 0 && (g_dayStartBal - eq) >= g_dayStartBal * InpDailyLossPct / 100.0;
  }

bool FindPosition(ulong &ticket)
  {
   for(int k = PositionsTotal() - 1; k >= 0; k--)
     {
      ulong t = PositionGetTicket(k);
      if(t == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) == _Symbol && (ulong)PositionGetInteger(POSITION_MAGIC) == InpMagic)
        {
         ticket = t;
         return true;
        }
     }
   return false;
  }

bool FindPending(ulong &ticket)
  {
   for(int k = OrdersTotal() - 1; k >= 0; k--)
     {
      ulong t = OrderGetTicket(k);
      if(t == 0)
         continue;
      if(OrderGetString(ORDER_SYMBOL) == _Symbol && (ulong)OrderGetInteger(ORDER_MAGIC) == InpMagic)
        {
         ENUM_ORDER_TYPE ty = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
         if(ty == ORDER_TYPE_BUY_LIMIT || ty == ORDER_TYPE_SELL_LIMIT)
           {
            ticket = t;
            return true;
           }
        }
     }
   return false;
  }

void DeletePending(string why)
  {
   ulong t;
   while(FindPending(t))
     {
      if(!g_trade.OrderDelete(t))
        {
         Log("could not delete order #" + IntegerToString((long)t) + ": " + g_trade.ResultRetcodeDescription());
         return;
        }
      Log("deleted pending order #" + IntegerToString((long)t) + " (" + why + ")");
     }
  }

//+------------------------------------------------------------------+
//| Run the engine over recent closed bars                            |
//+------------------------------------------------------------------+
bool Recalc(SOteConf &cf)
  {
   MqlRates r[];
   ArraySetAsSeries(r, false);
   int got = CopyRates(_Symbol, _Period, 0, InpHistoryBars + 1, r);
   if(got < InpSwingLen * 2 + 30)
      return false;
   int m = got - 1;                                 // closed bars only
   double o[], h[], l[], c[];
   ArrayResize(o, m); ArrayResize(h, m); ArrayResize(l, m); ArrayResize(c, m);
   for(int i = 0; i < m; i++)
     {
      o[i] = r[i].open; h[i] = r[i].high; l[i] = r[i].low; c[i] = r[i].close;
     }
   bool htfOk = g_htfValid && g_htf.Build(_Symbol, g_htfTf, 1500, g_par);
   int ps = PeriodSeconds();
   g_eng.Reset();
   for(int i = 0; i < m; i++)
     {
      int ht = htfOk ? g_htf.TrendAt(r[i].time + (datetime)ps) : 0;
      g_eng.Step(o, h, l, c, i, ht, htfOk);
     }
   g_lastEv = g_eng.ev;
   g_legTime = (g_eng.sLegBar >= 0 && g_eng.sLegBar < m) ? r[g_eng.sLegBar].time : 0;
   string keyName = (ps >= 86400) ? "PW" : "PD";
   ENUM_TIMEFRAMES keyTf = (ps >= 86400) ? PERIOD_W1 : PERIOD_D1;
   g_eng.Confluence(o, h, l, c, iHigh(_Symbol, keyTf, 1), iLow(_Symbol, keyTf, 1), keyName, cf);
   return true;
  }

//+------------------------------------------------------------------+
//| Break-even and close-on-CHoCH                                     |
//+------------------------------------------------------------------+
void ManagePosition(bool newBar)
  {
   ulong t;
   if(!FindPosition(t) || !PositionSelectByTicket(t))
      return;
   long   type = PositionGetInteger(POSITION_TYPE);
   double open = PositionGetDouble(POSITION_PRICE_OPEN);
   double sl   = PositionGetDouble(POSITION_SL);
   double tp   = PositionGetDouble(POSITION_TP);
   bool   isBuy = (type == POSITION_TYPE_BUY);

   if(newBar && InpCloseOnChoch && ((isBuy && g_lastEv == -2) || (!isBuy && g_lastEv == 2)))
     {
      if(g_trade.PositionClose(t))
         Log("closed position #" + IntegerToString((long)t) + " on a CHoCH against it");
      return;
     }
   if(InpBreakEvenR <= 0 || sl <= 0)
      return;
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double lvl = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   if(isBuy && sl < open)
     {
      double risk = open - sl;
      if(bid - open >= InpBreakEvenR * risk && bid - open > lvl)
         if(g_trade.PositionModify(t, NormPrice(open), tp))
            Log("moved stop to entry on #" + IntegerToString((long)t));
     }
   if(!isBuy && sl > open)
     {
      double risk = sl - open;
      if(open - ask >= InpBreakEvenR * risk && open - ask > lvl)
         if(g_trade.PositionModify(t, NormPrice(open), tp))
            Log("moved stop to entry on #" + IntegerToString((long)t));
     }
  }

//+------------------------------------------------------------------+
//| Keep the pending order in line with the engine's plan             |
//+------------------------------------------------------------------+
void SyncOrder(const SOteConf &cf)
  {
   ulong pos;
   if(FindPosition(pos))
     {
      DeletePending("position already open");
      return;
     }

   int    s   = g_eng.sState;
   int    d   = g_eng.sDir;
   ulong  pend = 0;
   bool   havePend = FindPending(pend);

//--- reasons the plan is gone or not good enough
   string why = "";
   if(s != SOTE_LIMIT && s != SOTE_FILLED)        why = (s == SOTE_WATCH) ? "watch only: " + g_eng.sNote : "no live setup";
   else if(d == 1 && !InpAllowBuys)                why = "buys disabled";
   else if(d == -1 && !InpAllowSells)              why = "sells disabled";
   else if(GradeRank(cf.grade) < (int)InpMinGrade) why = "grade " + cf.grade + " below minimum";
   else if(g_legTime != 0 && g_legTime == g_tradedLeg) why = "this leg was already traded";
   else if(DailyLossHit())                         why = "daily loss limit reached";
   else if(InpCancelOffHrs && !InSession())        why = "outside session";
   if(why != "")
     {
      if(havePend)
         DeletePending(why);
      return;
     }

//--- the engine thinks the limit was reached: leave a working order alone, place nothing new
   if(s == SOTE_FILLED)
      return;

   if(!InSession() || SpreadPrice() > InpMaxSpread)
      return;                                   // don't place or move orders now

   double entry = NormPrice(g_eng.sEntry);
   double stop  = NormPrice(g_eng.sStop);
   double tgt   = NormPrice(g_eng.sTarget);
   double dist  = MathAbs(entry - stop);
   if(dist < InpMinStop || (InpMaxStop > 0 && dist > InpMaxStop))
     {
      if(havePend)
         DeletePending("stop distance " + DoubleToString(dist, _Digits) + " outside limits");
      return;
     }
   double lots = SoteLots(_Symbol, RiskMoney(), SoteLossPerLot(_Symbol, d, entry, stop), InpMaxLots);
   if(lots <= 0)
     {
      if(havePend)
         DeletePending("risk too small for the minimum lot");
      Log("skip: risk amount is below one minimum lot for this stop");
      return;
     }

//--- the limit must sit on the right side of price, beyond the stops level
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double lvl = MathMax(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL), SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL)) * _Point;
   bool valid = (d == -1) ? (entry - bid > lvl) : (ask - entry > lvl);
   if(!valid)
      return;                                   // price is already at or through the entry

   ENUM_ORDER_TYPE want = (d == -1) ? ORDER_TYPE_SELL_LIMIT : ORDER_TYPE_BUY_LIMIT;
   string comment = "SOTE " + cf.grade + " " + DoubleToString(g_eng.RR(), 1) + "R";

   if(havePend && OrderSelect(pend))
     {
      ENUM_ORDER_TYPE ty = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      double oPrice = OrderGetDouble(ORDER_PRICE_OPEN);
      double oSl    = OrderGetDouble(ORDER_SL);
      double oTp    = OrderGetDouble(ORDER_TP);
      double oVol   = OrderGetDouble(ORDER_VOLUME_CURRENT);
      double ts     = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      if(ty == want && MathAbs(oVol - lots) < step / 2)
        {
         if(MathAbs(oPrice - entry) > ts / 2 || MathAbs(oSl - stop) > ts / 2 || MathAbs(oTp - tgt) > ts / 2)
           {
            if(g_trade.OrderModify(pend, entry, stop, tgt, ORDER_TIME_GTC, 0))
               Log("moved limit to " + DoubleToString(entry, _Digits) + " sl " + DoubleToString(stop, _Digits) + " tp " + DoubleToString(tgt, _Digits));
            else
               Log("modify failed: " + g_trade.ResultRetcodeDescription());
           }
         return;
        }
      DeletePending("direction or size changed");
     }

   bool ok = (d == -1) ? g_trade.SellLimit(lots, entry, _Symbol, stop, tgt, ORDER_TIME_GTC, 0, comment)
                       : g_trade.BuyLimit(lots, entry, _Symbol, stop, tgt, ORDER_TIME_GTC, 0, comment);
   if(ok)
      Log(StringFormat("placed %s %.2f lots @ %s sl %s tp %s (%s, %s)", (d == -1) ? "SELL LIMIT" : "BUY LIMIT", lots,
                       DoubleToString(entry, _Digits), DoubleToString(stop, _Digits), DoubleToString(tgt, _Digits), cf.text, comment));
   else
      Log("order failed: " + g_trade.ResultRetcodeDescription());
  }

//+------------------------------------------------------------------+
//| Remember the leg once one of our orders fills                     |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans, const MqlTradeRequest &request, const MqlTradeResult &result)
  {
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD || !HistoryDealSelect(trans.deal))
      return;
   if((ulong)HistoryDealGetInteger(trans.deal, DEAL_MAGIC) != InpMagic || HistoryDealGetString(trans.deal, DEAL_SYMBOL) != _Symbol)
      return;
   if(HistoryDealGetInteger(trans.deal, DEAL_ENTRY) == DEAL_ENTRY_IN)
     {
      g_tradedLeg = g_legTime;
      Log("filled: deal #" + IntegerToString((long)trans.deal) + " at " + DoubleToString(HistoryDealGetDouble(trans.deal, DEAL_PRICE), _Digits));
     }
  }

//+------------------------------------------------------------------+
void OnTick()
  {
   datetime bt = iTime(_Symbol, _Period, 0);
   bool newBar = (bt != 0 && bt != g_lastBarTime);
   SOteConf cf;
   if(newBar)
     {
      if(!Recalc(cf))
         return;
      g_lastBarTime = bt;
     }
   ManagePosition(newBar);
   if(newBar)
      SyncOrder(cf);
  }
//+------------------------------------------------------------------+
