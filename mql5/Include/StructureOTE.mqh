//+------------------------------------------------------------------+
//| StructureOTE.mqh                                                  |
//| Shared engine: market structure (swings, BOS, CHoCH, protected    |
//| level), OTE limit plan, liquidity / FVG / OB confluence, sizing.  |
//| Used by Indicators\StructureOTE.mq5 and Experts\StructureOTE_EA.  |
//| Education only. Not financial advice.                             |
//+------------------------------------------------------------------+
#ifndef STRUCTURE_OTE_MQH
#define STRUCTURE_OTE_MQH

#define SOTE_NA EMPTY_VALUE

enum ENUM_SOTE_TARGET
  {
   SOTE_TARGET_LEG   = 0, // Leg extreme
   SOTE_TARGET_027   = 1, // Extension -0.27
   SOTE_TARGET_062   = 2  // Extension -0.62
  };

enum ENUM_SOTE_STATE
  {
   SOTE_NONE   = 0, // no setup
   SOTE_LIMIT  = 1, // limit set, waiting
   SOTE_FILLED = 2, // limit reached
   SOTE_WON    = 3, // target hit
   SOTE_LOST   = 4, // stopped out
   SOTE_WATCH  = 5  // watch only (against HTF or R:R too low)
  };

struct SOteParams
  {
   int               swingLen;
   bool              byClose;
   double            oteLo;
   double            oteHi;
   double            entryFib;
   double            stopBufAtr;
   ENUM_SOTE_TARGET  targetMode;
   double            minRR;
   bool              needHtf;
   double            fvgMinAtr;
  };

struct SOteConf
  {
   bool              hasFvg;
   double            fTop;
   double            fBot;
   int               fBar;
   bool              hasLiq;
   double            lP;
   int               lB;
   bool              hasOb;
   double            oTop;
   double            oBot;
   int               oBar;
   bool              hasKH;
   bool              hasKL;
   int               count;
   string            text;
   string            grade;
  };

//--- small array helpers
template<typename T>
void SotePush(T &a[], T v)
  {
   int n = ArraySize(a);
   ArrayResize(a, n + 1, 64);
   a[n] = v;
  }

//+------------------------------------------------------------------+
//| Engine. Feed it closed bars in time order, oldest first.          |
//| Bar numbers are indexes into the arrays you pass to Step().       |
//+------------------------------------------------------------------+
class CStructureOTE
  {
public:
   SOteParams        P;
   //--- structure
   double            sh, sl;
   int               shBar, slBar;
   bool              shDone, slDone;
   int               trend;          // 1 up, -1 down, 0 unknown
   double            prot;           // protected level
   int               protBar;
   double            ext;            // leg extreme
   int               extBar;
   //--- outputs of the last Step()
   int               ev;             // 1/-1 BOS, 2/-2 CHoCH, 3/-3 weak CHoCH
   double            evLvl;
   int               evFrom;
   bool              newSH, newSL;
   int               lastBar;
   double            atr;
   //--- liquidity (internal swings not yet traded through) and unfilled FVGs
   double            liqHP[];
   int               liqHB[];
   double            liqLP[];
   int               liqLB[];
   double            fvgTop[];
   double            fvgBot[];
   int               fvgBar[];
   int               fvgDir[];
   //--- OTE setup
   int               sDir;
   int               sState;
   string            sNote;
   double            sEntry, sStop, sTarget, sZ1, sZ2, sLegA, sLegB;
   int               sLegBar, sExtBar, fillBar;
   bool              zoneHit;
   bool              justFilled, justWon, justLost, justFlip, touchZone;

                     CStructureOTE(void) { Reset(); }
   void              Reset(void);
   void              Step(const double &o[], const double &h[], const double &l[], const double &c[], int i, int htfTrend, bool htfValid);
   double            RR(void) const;
   double            ZoneLo(void) const { return (sZ1 == SOTE_NA) ? SOTE_NA : MathMin(sZ1, sZ2); }
   double            ZoneHi(void) const { return (sZ1 == SOTE_NA) ? SOTE_NA : MathMax(sZ1, sZ2); }
   void              Confluence(const double &o[], const double &h[], const double &l[], const double &c[],
                                double keyHi, double keyLo, string keyName, SOteConf &cf) const;
   //--- 0 at the leg extreme, 1 at the protected level
   static double     Retrace(int t, double p, double e, double price);

private:
   int               m_count;
   double            m_atrSum;
   bool              IsPivot(const double &a[], int i, int len, bool wantHigh) const;
   double            ExtremeSince(const double &h[], const double &l[], int fromBar, int i, bool wantHigh, int &vb) const;
   void              UpdateLiquidity(const double &h[], const double &l[], int i);
   void              UpdateFvg(const double &h[], const double &l[], int i);
  };

//+------------------------------------------------------------------+
void CStructureOTE::Reset(void)
  {
   sh = SOTE_NA; sl = SOTE_NA; shBar = -1; slBar = -1; shDone = true; slDone = true;
   trend = 0; prot = SOTE_NA; protBar = -1; ext = SOTE_NA; extBar = -1;
   ev = 0; evLvl = SOTE_NA; evFrom = -1; newSH = false; newSL = false; lastBar = -1; atr = 0;
   ArrayFree(liqHP); ArrayFree(liqHB); ArrayFree(liqLP); ArrayFree(liqLB);
   ArrayFree(fvgTop); ArrayFree(fvgBot); ArrayFree(fvgBar); ArrayFree(fvgDir);
   sDir = 0; sState = SOTE_NONE; sNote = "";
   sEntry = SOTE_NA; sStop = SOTE_NA; sTarget = SOTE_NA; sZ1 = SOTE_NA; sZ2 = SOTE_NA; sLegA = SOTE_NA; sLegB = SOTE_NA;
   sLegBar = -1; sExtBar = -1; fillBar = -1; zoneHit = false;
   justFilled = false; justWon = false; justLost = false; justFlip = false; touchZone = false;
   m_count = 0; m_atrSum = 0;
  }

//+------------------------------------------------------------------+
//| Pivot at bar i-len: higher/lower than `len` bars on each side.    |
//+------------------------------------------------------------------+
bool CStructureOTE::IsPivot(const double &a[], int i, int len, bool wantHigh) const
  {
   int j = i - len;
   if(j - len < 0)
      return false;
   double v = a[j];
   for(int k = j - len; k < j; k++)
      if(wantHigh ? (a[k] > v) : (a[k] < v))
         return false;
   for(int k = j + 1; k <= i; k++)
      if(wantHigh ? (a[k] >= v) : (a[k] <= v))
         return false;
   return true;
  }

//+------------------------------------------------------------------+
double CStructureOTE::ExtremeSince(const double &h[], const double &l[], int fromBar, int i, bool wantHigh, int &vb) const
  {
   int start = MathMax(MathMax(fromBar, i - 999), 0);
   double v = wantHigh ? h[i] : l[i];
   vb = i;
   for(int k = i; k >= start; k--)
     {
      double x = wantHigh ? h[k] : l[k];
      if((wantHigh && x > v) || (!wantHigh && x < v))
        {
         v = x;
         vb = k;
        }
     }
   return v;
  }

//+------------------------------------------------------------------+
void CStructureOTE::UpdateLiquidity(const double &h[], const double &l[], int i)
  {
   for(int k = ArraySize(liqHP) - 1; k >= 0; k--)
      if(h[i] > liqHP[k])
        {
         ArrayRemove(liqHP, k, 1);
         ArrayRemove(liqHB, k, 1);
        }
   for(int k = ArraySize(liqLP) - 1; k >= 0; k--)
      if(l[i] < liqLP[k])
        {
         ArrayRemove(liqLP, k, 1);
         ArrayRemove(liqLB, k, 1);
        }
   if(IsPivot(h, i, 2, true))
     {
      SotePush(liqHP, h[i - 2]);
      SotePush(liqHB, i - 2);
      if(ArraySize(liqHP) > 60)
        {
         ArrayRemove(liqHP, 0, 1);
         ArrayRemove(liqHB, 0, 1);
        }
     }
   if(IsPivot(l, i, 2, false))
     {
      SotePush(liqLP, l[i - 2]);
      SotePush(liqLB, i - 2);
      if(ArraySize(liqLP) > 60)
        {
         ArrayRemove(liqLP, 0, 1);
         ArrayRemove(liqLB, 0, 1);
        }
     }
  }

//+------------------------------------------------------------------+
void CStructureOTE::UpdateFvg(const double &h[], const double &l[], int i)
  {
   for(int k = ArraySize(fvgTop) - 1; k >= 0; k--)
     {
      bool filled = (fvgDir[k] == -1) ? (h[i] >= fvgTop[k]) : (l[i] <= fvgBot[k]);
      if(filled)
        {
         ArrayRemove(fvgTop, k, 1);
         ArrayRemove(fvgBot, k, 1);
         ArrayRemove(fvgBar, k, 1);
         ArrayRemove(fvgDir, k, 1);
        }
     }
   if(i < 2)
      return;
   double minGap = P.fvgMinAtr * atr;
   if(h[i] < l[i - 2] && (l[i - 2] - h[i]) >= minGap)
     {
      SotePush(fvgTop, l[i - 2]);
      SotePush(fvgBot, h[i]);
      SotePush(fvgBar, i - 1);
      SotePush(fvgDir, -1);
     }
   if(l[i] > h[i - 2] && (l[i] - h[i - 2]) >= minGap)
     {
      SotePush(fvgTop, l[i]);
      SotePush(fvgBot, h[i - 2]);
      SotePush(fvgBar, i - 1);
      SotePush(fvgDir, 1);
     }
   if(ArraySize(fvgTop) > 60)
     {
      ArrayRemove(fvgTop, 0, 1);
      ArrayRemove(fvgBot, 0, 1);
      ArrayRemove(fvgBar, 0, 1);
      ArrayRemove(fvgDir, 0, 1);
     }
  }

//+------------------------------------------------------------------+
//| Process one closed bar.                                           |
//+------------------------------------------------------------------+
void CStructureOTE::Step(const double &o[], const double &h[], const double &l[], const double &c[], int i, int htfTrend, bool htfValid)
  {
   int L = P.swingLen;
   ev = 0; evLvl = SOTE_NA; evFrom = -1; newSH = false; newSL = false;
   justFilled = false; justWon = false; justLost = false; justFlip = false; touchZone = false;
   lastBar = i;

//--- ATR 14 (Wilder)
   double tr = (m_count == 0 || i == 0) ? h[i] - l[i]
               : MathMax(h[i] - l[i], MathMax(MathAbs(h[i] - c[i - 1]), MathAbs(l[i] - c[i - 1])));
   if(m_count < 14)
     {
      m_atrSum += tr;
      atr = m_atrSum / (m_count + 1);
     }
   else
      atr = (atr * 13.0 + tr) / 14.0;
   m_count++;

//--- swings
   if(IsPivot(h, i, L, true))
     {
      sh = h[i - L]; shBar = i - L; shDone = false; newSH = true;
     }
   if(IsPivot(l, i, L, false))
     {
      sl = l[i - L]; slBar = i - L; slDone = false; newSL = true;
     }

//--- the leg keeps extending while price makes new extremes
   if(trend == 1 && h[i] > ext)
     {
      ext = h[i]; extBar = i;
     }
   if(trend == -1 && l[i] < ext)
     {
      ext = l[i]; extBar = i;
     }

   double up = P.byClose ? c[i] : h[i];
   double dn = P.byClose ? c[i] : l[i];
   int vb = 0;
   double v = 0;

//--- upside breaks
   if(trend == -1 && prot != SOTE_NA && up > prot)
     {
      ev = 2; evLvl = prot; evFrom = protBar;
      trend = 1; prot = ext; protBar = extBar; ext = h[i]; extBar = i;
      if(sh != SOTE_NA && up > sh)
         shDone = true;
     }
   else
      if(!shDone && sh != SOTE_NA && up > sh)
        {
         shDone = true; evLvl = sh; evFrom = shBar;
         if(trend == -1)
            ev = 3;
         else
           {
            ev = 1;
            v = ExtremeSince(h, l, shBar, i, false, vb);
            trend = 1; prot = v; protBar = vb; ext = h[i]; extBar = i;
           }
        }

//--- downside breaks
   if(ev == 0)
     {
      if(trend == 1 && prot != SOTE_NA && dn < prot)
        {
         ev = -2; evLvl = prot; evFrom = protBar;
         trend = -1; prot = ext; protBar = extBar; ext = l[i]; extBar = i;
         if(sl != SOTE_NA && dn < sl)
            slDone = true;
        }
      else
         if(!slDone && sl != SOTE_NA && dn < sl)
           {
            slDone = true; evLvl = sl; evFrom = slBar;
            if(trend == 1)
               ev = -3;
            else
              {
               ev = -1;
               v = ExtremeSince(h, l, slBar, i, true, vb);
               trend = -1; prot = v; protBar = vb; ext = l[i]; extBar = i;
              }
           }
     }

   UpdateLiquidity(h, l, i);
   UpdateFvg(h, l, i);

//--- 1) did this bar reach the zone, limit, stop or target set on the previous bar?
   if(sState == SOTE_LIMIT && !zoneHit && sZ1 != SOTE_NA)
     {
      touchZone = (sDir == -1) ? (h[i] >= ZoneLo()) : (l[i] <= ZoneHi());
      if(touchZone)
         zoneHit = true;
     }
   if(sState == SOTE_LIMIT)
     {
      if((sDir == -1 && h[i] >= sEntry) || (sDir == 1 && l[i] <= sEntry))
        {
         sState = SOTE_FILLED; fillBar = i; justFilled = true;
        }
     }
   if(sState == SOTE_FILLED)
     {
      bool stopHit = (sDir == -1) ? (h[i] >= sStop) : (l[i] <= sStop);
      bool tgtHit  = (i > fillBar) && ((sDir == -1) ? (l[i] <= sTarget) : (h[i] >= sTarget));
      if(stopHit)
        {
         sState = SOTE_LOST; justLost = true;
        }
      else
         if(tgtHit)
           {
            sState = SOTE_WON; justWon = true;
           }
     }

//--- 2) a new BOS or CHoCH starts a fresh leg
   bool majorEv = (ev == 1 || ev == -1 || ev == 2 || ev == -2);
   if(majorEv)
     {
      if(sState == SOTE_FILLED && trend != sDir)
        {
         justFlip = true; sState = SOTE_NONE;
        }
      if(sState != SOTE_FILLED)
        {
         sState = SOTE_LIMIT; sDir = trend; zoneHit = false;
        }
     }

//--- 3) while waiting, the plan follows the leg
   if((sState == SOTE_LIMIT || sState == SOTE_WATCH) && trend == sDir && trend != 0 && prot != SOTE_NA)
     {
      double rng = MathAbs(prot - ext);
      double k   = (P.targetMode == SOTE_TARGET_027) ? 0.27 : (P.targetMode == SOTE_TARGET_062) ? 0.62 : 0.0;
      sLegA = prot; sLegB = ext; sLegBar = protBar; sExtBar = extBar;
      sEntry  = ext - sDir * rng * P.entryFib;
      sZ1     = ext - sDir * rng * P.oteLo;
      sZ2     = ext - sDir * rng * P.oteHi;
      sStop   = prot - sDir * P.stopBufAtr * atr;
      sTarget = ext + sDir * k * rng;
      double rrNow = RR();
      bool htfOk = !P.needHtf || !htfValid || htfTrend == 0 || htfTrend == sDir;
      sState = (htfOk && rrNow >= P.minRR) ? SOTE_LIMIT : SOTE_WATCH;
      sNote  = !htfOk ? "against the higher timeframe" : (rrNow < P.minRR ? "R:R below minimum" : "");
     }
  }

//+------------------------------------------------------------------+
double CStructureOTE::RR(void) const
  {
   if(sEntry == SOTE_NA || sStop == SOTE_NA || sTarget == SOTE_NA)
      return 0;
   double risk = MathAbs(sEntry - sStop);
   if(risk <= 0)
      return 0;
   return MathAbs(sTarget - sEntry) / risk;
  }

//+------------------------------------------------------------------+
double CStructureOTE::Retrace(int t, double p, double e, double price)
  {
   if(t == 0 || p == SOTE_NA || e == SOTE_NA || p == e)
      return SOTE_NA;
   return (price - e) / (p - e);
  }

//+------------------------------------------------------------------+
//| Extra reasons inside the OTE zone.                                |
//+------------------------------------------------------------------+
void CStructureOTE::Confluence(const double &o[], const double &h[], const double &l[], const double &c[],
                               double keyHi, double keyLo, string keyName, SOteConf &cf) const
  {
   cf.hasFvg = false; cf.fTop = SOTE_NA; cf.fBot = SOTE_NA; cf.fBar = -1;
   cf.hasLiq = false; cf.lP = SOTE_NA; cf.lB = -1;
   cf.hasOb  = false; cf.oTop = SOTE_NA; cf.oBot = SOTE_NA; cf.oBar = -1;
   cf.hasKH  = false; cf.hasKL = false; cf.count = 0; cf.text = "OTE"; cf.grade = "D";
   if(sState == SOTE_NONE || sZ1 == SOTE_NA || sLegBar < 0)
      return;
   double lo = ZoneLo(), hi = ZoneHi();
   double rng = MathAbs(sLegA - sLegB);

//--- FVG left by the impulse leg
   for(int k = ArraySize(fvgTop) - 1; k >= 0; k--)
      if(fvgDir[k] == sDir && fvgBar[k] >= sLegBar && fvgTop[k] >= lo && fvgBot[k] <= hi)
        {
         cf.hasFvg = true; cf.fTop = fvgTop[k]; cf.fBot = fvgBot[k]; cf.fBar = fvgBar[k];
         break;
        }
//--- resting liquidity inside, or just before, the zone
   if(sDir == -1)
     {
      for(int k = ArraySize(liqHP) - 1; k >= 0; k--)
         if(liqHB[k] > sLegBar && liqHP[k] >= lo - 0.15 * rng && liqHP[k] <= hi)
           {
            cf.hasLiq = true; cf.lP = liqHP[k]; cf.lB = liqHB[k];
            break;
           }
     }
   else
     {
      for(int k = ArraySize(liqLP) - 1; k >= 0; k--)
         if(liqLB[k] > sLegBar && liqLP[k] <= hi + 0.15 * rng && liqLP[k] >= lo)
           {
            cf.hasLiq = true; cf.lP = liqLP[k]; cf.lB = liqLB[k];
            break;
           }
     }
//--- order block: last opposite candle at or just before the protected swing
   for(int m = 0; m <= 10; m++)
     {
      int b = sLegBar - m;
      if(b < 0)
         break;
      bool opp = (sDir == -1) ? (c[b] > o[b]) : (c[b] < o[b]);
      if(opp)
        {
         cf.oTop = h[b]; cf.oBot = l[b]; cf.oBar = b;
         cf.hasOb = (cf.oTop >= lo && cf.oBot <= hi);
         break;
        }
     }
//--- previous day / week high or low
   cf.hasKH = (keyHi > 0 && keyHi != SOTE_NA && keyHi >= lo && keyHi <= hi);
   cf.hasKL = (keyLo > 0 && keyLo != SOTE_NA && keyLo >= lo && keyLo <= hi);

   cf.count = (cf.hasLiq ? 1 : 0) + (cf.hasFvg ? 1 : 0) + (cf.hasOb ? 1 : 0) + ((cf.hasKH || cf.hasKL) ? 1 : 0);
   if(cf.hasLiq) cf.text += " + $$";
   if(cf.hasFvg) cf.text += " + FVG";
   if(cf.hasOb)  cf.text += " + OB";
   if(cf.hasKH)  cf.text += " + " + keyName + "H";
   if(cf.hasKL)  cf.text += " + " + keyName + "L";
   cf.grade = (cf.count >= 3) ? "A" : (cf.count == 2) ? "B" : (cf.count == 1) ? "C" : "D";
  }

//+------------------------------------------------------------------+
//| Higher-timeframe track: structure of each CLOSED higher-TF bar,   |
//| looked up by time so history never sees an unfinished HTF bar.    |
//+------------------------------------------------------------------+
class CHtfTrack
  {
public:
   ENUM_TIMEFRAMES   tf;
   datetime          closeT[];
   int               trendA[];
   double            protA[];
   double            extA[];
   int               n;

                     CHtfTrack(void) : tf(PERIOD_CURRENT), n(0) {}
   bool              Build(string sym, ENUM_TIMEFRAMES htf, int count, const SOteParams &p);
   int               IndexAt(datetime t) const;
   int               TrendAt(datetime t) const { int k = IndexAt(t); return (k < 0) ? 0 : trendA[k]; }
  };

//+------------------------------------------------------------------+
bool CHtfTrack::Build(string sym, ENUM_TIMEFRAMES htf, int count, const SOteParams &p)
  {
   tf = htf;
   n = 0;
   MqlRates r[];
   ArraySetAsSeries(r, false);
   int got = CopyRates(sym, htf, 0, count, r);
   if(got < p.swingLen * 2 + 5)
      return false;
   int m = got - 1;                       // drop the forming HTF bar
   double o[], h[], l[], c[];
   ArrayResize(o, m); ArrayResize(h, m); ArrayResize(l, m); ArrayResize(c, m);
   for(int i = 0; i < m; i++)
     {
      o[i] = r[i].open; h[i] = r[i].high; l[i] = r[i].low; c[i] = r[i].close;
     }
   ArrayResize(closeT, m); ArrayResize(trendA, m); ArrayResize(protA, m); ArrayResize(extA, m);
   CStructureOTE e;
   e.P = p;
   e.P.needHtf = false;
   e.Reset();
   int secs = PeriodSeconds(htf);
   for(int i = 0; i < m; i++)
     {
      e.Step(o, h, l, c, i, 0, false);
      closeT[i] = r[i].time + secs;
      trendA[i] = e.trend;
      protA[i]  = e.prot;
      extA[i]   = e.ext;
     }
   n = m;
   return true;
  }

//+------------------------------------------------------------------+
//| Last HTF bar that had closed by time t (binary search).           |
//+------------------------------------------------------------------+
int CHtfTrack::IndexAt(datetime t) const
  {
   if(n == 0 || closeT[0] > t)
      return -1;
   int lo = 0, hi = n - 1;
   while(lo < hi)
     {
      int mid = (lo + hi + 1) / 2;
      if(closeT[mid] <= t)
         lo = mid;
      else
         hi = mid - 1;
     }
   return lo;
  }

//+------------------------------------------------------------------+
//| Helpers                                                           |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES SoteAutoHtf(ENUM_TIMEFRAMES chartTf)
  {
   int s = PeriodSeconds(chartTf);
   if(s <= 60)    return PERIOD_M15;
   if(s <= 900)   return PERIOD_H1;
   if(s <= 3600)  return PERIOD_H4;
   if(s <= 14400) return PERIOD_D1;
   if(s <= 86400) return PERIOD_W1;
   return PERIOD_MN1;
  }

string SoteTfName(ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);            // PERIOD_H4
   return StringSubstr(s, 7);              // H4
  }

//--- loss in account currency for 1.00 lot from entry to stop
double SoteLossPerLot(string sym, int dir, double entry, double stop)
  {
   double p = 0;
   ENUM_ORDER_TYPE t = (dir == -1) ? ORDER_TYPE_SELL : ORDER_TYPE_BUY;
   if(OrderCalcProfit(t, sym, 1.0, entry, stop, p) && p < 0)
      return -p;
   double tv = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tv <= 0)
      tv = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE);
   double ts = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_SIZE);
   if(tv <= 0 || ts <= 0)
      return 0;
   return MathAbs(entry - stop) / ts * tv;
  }

//--- lots for a risk amount, rounded DOWN to the volume step; 0 if under the minimum lot
double SoteLots(string sym, double riskMoney, double lossPerLot, double maxLots)
  {
   if(lossPerLot <= 0 || riskMoney <= 0)
      return 0;
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   if(step <= 0)
      step = 0.01;
   double lots = MathFloor(riskMoney / lossPerLot / step + 1e-9) * step;
   if(maxLots > 0)
      lots = MathMin(lots, maxLots);
   if(vmax > 0)
      lots = MathMin(lots, vmax);
   if(lots < vmin)
      return 0;
   int d = (int)MathMax(0, MathCeil(-MathLog10(step) - 1e-9));
   return NormalizeDouble(lots, d);
  }

#endif
//+------------------------------------------------------------------+
