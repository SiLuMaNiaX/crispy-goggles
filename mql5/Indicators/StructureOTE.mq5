//+------------------------------------------------------------------+
//| StructureOTE.mq5                                                  |
//| Structure Bias & OTE Setup: market structure on this and a higher |
//| timeframe, plus an OTE limit plan with confluence grade and lot   |
//| size. Tuned for XAUUSD; works on any symbol.                      |
//| Education only. Not financial advice.                             |
//+------------------------------------------------------------------+
#property copyright   "Structure Bias & OTE Setup"
#property version     "1.00"
#property description "Market structure (swings, BOS, CHoCH, protected level) on this and a higher timeframe,"
#property description "and an OTE limit plan: zone, entry, stop, target, R:R, confluence grade and lot size."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include <StructureOTE.mqh>

enum ENUM_PANEL_POS { PANEL_TL = 0, PANEL_TR = 1, PANEL_BL = 2, PANEL_BR = 3 }; // Top left / Top right / Bottom left / Bottom right
enum ENUM_RISK_MODE { RISK_PCT_BALANCE = 0, RISK_PCT_EQUITY = 1, RISK_FIXED = 2 };

input group "Market structure"
input int              InpSwingLen   = 5;                  // Swing length (bars each side)
input bool             InpByClose    = true;               // Break confirmed by close (false = wick)
input ENUM_TIMEFRAMES  InpHtf        = PERIOD_CURRENT;     // Higher timeframe (Current = auto)
input bool             InpShowSwings = true;               // Show swing points
input bool             InpShowBreaks = true;               // Show BOS / CHoCH
input bool             InpShowWeak   = true;               // Show weak CHoCH
input int              InpMaxBreaks  = 8;                  // Breaks kept on chart
input int              InpMaxBars    = 3000;               // Bars to calculate

input group "OTE setup"
input double           InpOteLo      = 0.62;               // OTE zone from
input double           InpOteHi      = 0.79;               // OTE zone to
input double           InpEntryFib   = 0.705;              // Limit entry at retracement
input double           InpStopBuf    = 0.10;               // Stop buffer beyond protected level (x ATR 14)
input ENUM_SOTE_TARGET InpTarget     = SOTE_TARGET_LEG;    // Target
input double           InpMinRR      = 1.5;                // Minimum R:R
input bool             InpNeedHtf    = true;               // Only set limits with the higher-timeframe trend
input double           InpFvgMin     = 0.10;               // Minimum FVG size (x ATR 14)
input int              InpProjBars   = 25;                 // Projection length (bars)

input group "Risk & position size"
input ENUM_RISK_MODE   InpRiskMode   = RISK_PCT_BALANCE;   // Risk based on
input double           InpRisk       = 1.0;                // Risk (% or account currency)
input double           InpMaxLots    = 0;                  // Max lots (0 = no cap)

input group "Display"
input ENUM_PANEL_POS   InpTrendPos   = PANEL_TL;           // Direction panel position
input ENUM_PANEL_POS   InpSetupPos   = PANEL_BL;           // Setup panel position
input int              InpFontSize   = 9;                  // Panel font size
input color            InpBull       = C'8,153,129';       // Bullish
input color            InpBear       = C'242,54,69';       // Bearish
input color            InpWarn       = C'255,152,0';       // Waiting
input color            InpNeutral    = C'120,123,134';     // Neutral
input color            InpText       = C'209,212,220';     // Panel text
input color            InpPanelBg    = C'19,23,34';        // Panel background
input color            InpRiskFill   = C'92,32,38';        // Risk box fill
input color            InpRewardFill = C'22,74,58';        // Reward box fill
input color            InpZoneFill   = C'64,40,46';        // OTE zone fill
input color            InpFvgFill    = C'48,50,58';        // FVG fill

input group "Alerts"
input bool             InpAlertPopup = true;               // Pop-up alerts
input bool             InpAlertPush  = false;              // Push notifications
input bool             InpAlertBreaks= true;               // Alert on BOS / CHoCH
input bool             InpAlertSetup = true;               // Alert on zone touch / fill / exit

#define PFX   "SOTE_"
#define PFX_H "SOTE_H_"
#define PFX_L "SOTE_L_"
#define PFX_P "SOTE_P_"

CStructureOTE   g_eng;
CHtfTrack       g_htf;
SOteParams      g_par;
ENUM_TIMEFRAMES g_htfTf;
bool            g_htfValid  = false;
bool            g_htfLoaded = false;
int             g_htfTries  = 0;
int             g_lastDone  = -1;
string          g_breaks[];
int             g_objSeq    = 0;

//+------------------------------------------------------------------+
int OnInit()
  {
   if(InpSwingLen < 2 || InpOteLo >= InpOteHi || InpEntryFib <= 0 || InpEntryFib >= 1)
     {
      Print("StructureOTE: check the inputs (swing length >= 2, OTE from < to, entry between 0 and 1).");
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
   IndicatorSetString(INDICATOR_SHORTNAME, "Structure+OTE");
   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   ObjectsDeleteAll(0, PFX);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_CHART_CHANGE)
      ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Object helpers                                                    |
//+------------------------------------------------------------------+
void ObjRect(string name, datetime t1, double p1, datetime t2, double p2, color fill, color border)
  {
   ObjectCreate(0, name, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, name, OBJPROP_COLOR, fill);
   ObjectSetInteger(0, name, OBJPROP_FILL, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   if(border != clrNONE)
     {
      string b = name + "_b";
      ObjectCreate(0, b, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
      ObjectSetInteger(0, b, OBJPROP_COLOR, border);
      ObjectSetInteger(0, b, OBJPROP_FILL, false);
      ObjectSetInteger(0, b, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, b, OBJPROP_BACK, false);
      ObjectSetInteger(0, b, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, b, OBJPROP_HIDDEN, true);
     }
  }

void ObjLine(string name, datetime t1, double p1, datetime t2, double p2, color clr, ENUM_LINE_STYLE st, int width = 1)
  {
   ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_STYLE, st);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
  }

void ObjText(string name, datetime t, double p, string txt, color clr, ENUM_ANCHOR_POINT anchor, int size = 8)
  {
   ObjectCreate(0, name, OBJ_TEXT, 0, t, p);
   ObjectSetString(0, name, OBJPROP_TEXT, txt);
   ObjectSetString(0, name, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
  }

void ObjArrow(string name, datetime t, double p, bool down, color clr)
  {
   ObjectCreate(0, name, OBJ_ARROW, 0, t, p);
   ObjectSetInteger(0, name, OBJPROP_ARROWCODE, down ? 234 : 233);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, down ? ANCHOR_BOTTOM : ANCHOR_TOP);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
  }

string Px(double v)
  {
   return (v == SOTE_NA) ? "-" : DoubleToString(v, _Digits);
  }

//+------------------------------------------------------------------+
//| Panels (drawn in pixels from the top-left corner)                 |
//+------------------------------------------------------------------+
void PanelCell(string name, int x, int y, string txt, color clr)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
      ObjectSetString(0, name, OBJPROP_FONT, "Consolas");
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, InpFontSize);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetString(0, name, OBJPROP_TEXT, txt);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
  }

void PanelBg(string name, int x, int y, int w, int h)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpPanelBg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, C'42,46,57');
  }

//--- origin of a panel of size w x h for a corner choice
void PanelOrigin(ENUM_PANEL_POS pos, int w, int h, int &x, int &y)
  {
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int m = 10;
   x = (pos == PANEL_TR || pos == PANEL_BR) ? MathMax(m, cw - w - 60) : m;   // leave room for the price scale
   y = (pos == PANEL_BL || pos == PANEL_BR) ? MathMax(m, ch - h - 30) : m + 14;
  }

int RowH(void) { return (int)MathRound(InpFontSize * 1.9); }
int ChW(void)  { return (int)MathRound(InpFontSize * 0.82); }   // Consolas character width, approx

color TrendCol(int t) { return (t == 1) ? InpBull : (t == -1) ? InpBear : InpNeutral; }
string TrendTxt(int t) { return (t == 1) ? "▲ Up" : (t == -1) ? "▼ Down" : "-"; }

string PbTxt(double r)
  {
   if(r == SOTE_NA) return "-";
   if(r < 0)        return "New extreme";
   if(r < 0.5)      return "Waiting $$";
   if(r < InpOteLo) return "Approaching OTE";
   if(r <= InpOteHi)return "In OTE";
   if(r <= 1)       return "Deep";
   return "Broken";
  }

color PbCol(double r)
  {
   if(r == SOTE_NA)  return InpNeutral;
   if(r < InpOteLo)  return InpWarn;
   if(r <= InpOteHi) return InpBull;
   return InpBear;
  }

string ZoneTxt(double p, double e, double price, color &clr)
  {
   clr = InpNeutral;
   if(p == SOTE_NA || e == SOTE_NA || p == e)
      return "-";
   double lo = MathMin(p, e), hi = MathMax(p, e);
   double pct = (price - lo) / (hi - lo);
   if(pct > 1 || pct < 0)
      return "Outside";
   clr = (pct >= 0.5) ? InpBear : InpBull;
   return ((pct >= 0.5) ? "Premium " : "Discount ") + IntegerToString((int)MathRound(pct * 100)) + "%";
  }

//+------------------------------------------------------------------+
void DrawTrendPanel(double price)
  {
   int cols[5] = {6, 9, 12, 16, 14};          // characters per column
   int cw = ChW(), rh = RowH();
   int w = 0;
   for(int k = 0; k < 5; k++)
      w += cols[k] * cw;
   w += 16;
   int h = rh * 5 + 10;
   int x0, y0;
   PanelOrigin(InpTrendPos, w, h, x0, y0);
   PanelBg(PFX_P + "T_bg", x0, y0, w, h);
   int xs[5];
   xs[0] = x0 + 8;
   for(int k = 1; k < 5; k++)
      xs[k] = xs[k - 1] + cols[k - 1] * cw;

   int    hT = 0;
   double hP = SOTE_NA, hE = SOTE_NA;
   if(g_htfValid && g_htf.n > 0)
     {
      hT = g_htf.trendA[g_htf.n - 1];
      hP = g_htf.protA[g_htf.n - 1];
      hE = g_htf.extA[g_htf.n - 1];
     }
   double rC = CStructureOTE::Retrace(g_eng.trend, g_eng.prot, g_eng.ext, price);
   double rH = g_htfValid ? CStructureOTE::Retrace(hT, hP, hE, price) : SOTE_NA;
   string hdr[5] = {"TF", "Trend", "Protected", "Pullback", "Zone"};
   int y = y0 + 5;
   for(int k = 0; k < 5; k++)
      PanelCell(PFX_P + "T_h" + IntegerToString(k), xs[k], y, hdr[k], InpNeutral);
   color zc;
   string zt;
//--- this timeframe
   y += rh;
   PanelCell(PFX_P + "T_10", xs[0], y, SoteTfName(_Period), InpText);
   PanelCell(PFX_P + "T_11", xs[1], y, TrendTxt(g_eng.trend), TrendCol(g_eng.trend));
   PanelCell(PFX_P + "T_12", xs[2], y, Px(g_eng.prot), InpText);
   PanelCell(PFX_P + "T_13", xs[3], y, PbTxt(rC), PbCol(rC));
   zt = ZoneTxt(g_eng.prot, g_eng.ext, price, zc);
   PanelCell(PFX_P + "T_14", xs[4], y, zt, zc);
//--- higher timeframe
   y += rh;
   PanelCell(PFX_P + "T_20", xs[0], y, SoteTfName(g_htfTf), InpText);
   PanelCell(PFX_P + "T_21", xs[1], y, g_htfValid ? TrendTxt(hT) : "pick higher", TrendCol(g_htfValid ? hT : 0));
   PanelCell(PFX_P + "T_22", xs[2], y, g_htfValid ? Px(hP) : "-", InpText);
   PanelCell(PFX_P + "T_23", xs[3], y, PbTxt(rH), PbCol(rH));
   zt = g_htfValid ? ZoneTxt(hP, hE, price, zc) : "-";
   PanelCell(PFX_P + "T_24", xs[4], y, zt, g_htfValid ? zc : InpNeutral);
//--- bias
   int t = g_eng.trend;
   string dirWord  = (t == 1) ? "Bullish" : "Bearish";
   string zoneWord = (t == 1) ? "discount" : "premium";
   bool mixed = g_htfValid && hT != 0 && hT != t;
   string bias;
   if(t == 0)                         bias = "No structure yet - wait for a break";
   else if(mixed)                     bias = "Mixed - timeframes disagree, stand aside";
   else if(rC == SOTE_NA || rC < 0.5) bias = dirWord + " - wait for pullback to " + zoneWord;
   else if(rC < InpOteLo)             bias = dirWord + " - pullback under way, OTE next";
   else if(rC <= InpOteHi)            bias = dirWord + " - price is in the OTE zone";
   else if(rC <= 1)                   bias = dirWord + " - deep pullback, protected level close";
   else                               bias = dirWord + " - structure under test";
   color biasCol = (t == 0 || mixed) ? InpNeutral : (rC != SOTE_NA && rC >= InpOteLo && rC <= InpOteHi) ? TrendCol(t) : InpWarn;
   y += rh;
   PanelCell(PFX_P + "T_30", xs[0], y, "Bias", InpText);
   PanelCell(PFX_P + "T_31", xs[1], y, bias, biasCol);
//--- target: higher-TF leg extreme when both agree, otherwise this TF's
   double tgt = (g_htfValid && hT == t && t != 0) ? hE : g_eng.ext;
   string tTxt = "-";
   if(t != 0 && tgt != SOTE_NA && price > 0)
      tTxt = ((t == 1) ? "▲ " : "▼ ") + Px(tgt) + " · " + DoubleToString(MathAbs(tgt - price) / price * 100, 2) + "% away";
   y += rh;
   PanelCell(PFX_P + "T_40", xs[0], y, "Target", InpText);
   PanelCell(PFX_P + "T_41", xs[1], y, tTxt, TrendCol(t));
  }

//+------------------------------------------------------------------+
double RiskMoney(void)
  {
   if(InpRiskMode == RISK_FIXED)
      return InpRisk;
   double base = (InpRiskMode == RISK_PCT_EQUITY) ? AccountInfoDouble(ACCOUNT_EQUITY) : AccountInfoDouble(ACCOUNT_BALANCE);
   return base * InpRisk / 100.0;
  }

void DrawSetupPanel(const SOteConf &cf)
  {
   int cw = ChW(), rh = RowH();
   int kw = 12 * cw, vw = 40 * cw;
   int w = kw + vw + 16, h = rh * 12 + 10;
   int x0, y0;
   PanelOrigin(InpSetupPos, w, h, x0, y0);
   PanelBg(PFX_P + "S_bg", x0, y0, w, h);

   int  s   = g_eng.sState;
   int  d   = g_eng.sDir;
   bool has = (s != SOTE_NONE && g_eng.sEntry != SOTE_NA);
   color sc = (d == -1) ? InpBear : (d == 1) ? InpBull : InpNeutral;
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);
   string extWord = (d == -1) ? "low" : "high";
   string statusTxt;
   color  statusCol = InpNeutral;
   switch(s)
     {
      case SOTE_LIMIT:  statusTxt = "● Limit set · moves with each new " + extWord; statusCol = InpWarn; break;
      case SOTE_FILLED: statusTxt = "● Filled " + IntegerToString(g_eng.lastBar - g_eng.fillBar) + " bars ago · in trade"; statusCol = InpBull; break;
      case SOTE_WON:    statusTxt = "● Target hit"; statusCol = InpBull; break;
      case SOTE_LOST:   statusTxt = "● Stopped out"; statusCol = InpBear; break;
      case SOTE_WATCH:  statusTxt = "○ Watch only · " + g_eng.sNote; break;
      default:          statusTxt = "○ Waiting for a break of structure"; break;
     }
   double stopDist = has ? MathAbs(g_eng.sEntry - g_eng.sStop) : 0;
   double lossLot  = has ? SoteLossPerLot(_Symbol, d, g_eng.sEntry, g_eng.sStop) : 0;
   double lots     = has ? SoteLots(_Symbol, RiskMoney(), lossLot, InpMaxLots) : 0;
   double risk     = lots * lossLot;
   double reward   = (has && stopDist > 0) ? risk * MathAbs(g_eng.sTarget - g_eng.sEntry) / stopDist : 0;
   double bal      = AccountInfoDouble(ACCOUNT_BALANCE);
   string stopTxt  = DoubleToString(stopDist, _Digits) + " ($ move)";
   string sizeTxt  = !has ? "-" : (lots > 0 ? DoubleToString(lots, 2) + " lots · stop " + stopTxt : "below min lot · stop " + stopTxt);

   string keys[12] = {"Setup", "Status", "Leg", "Entry", "Stop", "Target", "R:R", "Confluence", "Grade", "Size", "Risk", "Reward"};
   string vals[12];
   color  cols[12];
   vals[0]  = (s == SOTE_NONE) ? "No setup" : ((d == -1) ? "Sell" : "Buy") + " · OTE limit";           cols[0]  = sc;
   vals[1]  = statusTxt;                                                                                 cols[1]  = statusCol;
   vals[2]  = has ? Px(g_eng.sLegA) + " -> " + Px(g_eng.sLegB) : "-";                                  cols[2]  = InpText;
   vals[3]  = has ? Px(g_eng.sEntry) : "-";                                                             cols[3]  = InpText;
   vals[4]  = has ? Px(g_eng.sStop) : "-";                                                              cols[4]  = InpText;
   vals[5]  = has ? Px(g_eng.sTarget) : "-";                                                            cols[5]  = InpText;
   vals[6]  = has ? DoubleToString(g_eng.RR(), 1) + "R" : "-";                                          cols[6]  = InpText;
   vals[7]  = has ? cf.text : "-";                                                                       cols[7]  = sc;
   vals[8]  = has ? cf.grade + " · " + IntegerToString(cf.count) + (cf.count == 1 ? " confluence" : " confluences") : "-"; cols[8] = sc;
   vals[9]  = sizeTxt;                                                                                   cols[9]  = InpText;
   vals[10] = (has && lots > 0) ? DoubleToString(risk, 2) + " " + ccy + " (" + DoubleToString(bal > 0 ? risk / bal * 100 : 0, 2) + "%)" : "-"; cols[10] = InpBear;
   vals[11] = (has && lots > 0) ? DoubleToString(reward, 2) + " " + ccy : "-";                          cols[11] = InpBull;

   int y = y0 + 5;
   for(int k = 0; k < 12; k++)
     {
      PanelCell(PFX_P + "S_k" + IntegerToString(k), x0 + 8, y, keys[k], InpText);
      PanelCell(PFX_P + "S_v" + IntegerToString(k), x0 + 8 + kw, y, vals[k], cols[k]);
      y += rh;
     }
  }

//+------------------------------------------------------------------+
//| Live drawings for the current leg and setup                       |
//+------------------------------------------------------------------+
void DrawLive(const datetime &time[], int last, const SOteConf &cf)
  {
   ObjectsDeleteAll(0, PFX_L);
   int    ps   = PeriodSeconds();
   datetime tEnd = time[last] + (datetime)(InpProjBars * ps);
   int t = g_eng.trend;
   if(t != 0 && g_eng.prot != SOTE_NA && g_eng.protBar >= 0)
     {
      color tc = TrendCol(t);
      ObjLine(PFX_L + "prot", time[g_eng.protBar], g_eng.prot, tEnd, g_eng.prot, tc, STYLE_SOLID);
      ObjText(PFX_L + "protT", time[g_eng.protBar], g_eng.prot, (t == -1) ? "Protected High" : "Protected Low", tc,
              (t == -1) ? ANCHOR_LOWER : ANCHOR_UPPER, 8);
      if(g_eng.extBar >= 0)
         ObjLine(PFX_L + "leg", time[g_eng.protBar], g_eng.prot, time[g_eng.extBar], g_eng.ext, InpNeutral, STYLE_DOT);
     }
   int s = g_eng.sState;
   if(s == SOTE_NONE || g_eng.sEntry == SOTE_NA || g_eng.sLegBar < 0)
      return;
   int d = g_eng.sDir;
   color sc = (d == -1) ? InpBear : InpBull;
   datetime x1 = (s == SOTE_LIMIT || s == SOTE_WATCH || g_eng.fillBar < 0) ? time[last] + (datetime)(3 * ps) : time[g_eng.fillBar];
   datetime xa = x1 + (datetime)(InpProjBars * ps);
   datetime xb = time[last] + (datetime)(3 * ps);
   datetime x2 = (xa > xb) ? xa : xb;
   double zLo = g_eng.ZoneLo(), zHi = g_eng.ZoneHi();
   ObjRect(PFX_L + "zone", time[g_eng.sLegBar], zHi, x1, zLo, InpZoneFill, sc);
   ObjText(PFX_L + "zoneT", x1, zLo, "OTE ", sc, ANCHOR_RIGHT_LOWER, 8);
   if(s != SOTE_WATCH)
     {
      ObjRect(PFX_L + "risk", x1, g_eng.sEntry, x2, g_eng.sStop, InpRiskFill, clrNONE);
      ObjRect(PFX_L + "rew", x1, g_eng.sEntry, x2, g_eng.sTarget, InpRewardFill, clrNONE);
     }
   ObjLine(PFX_L + "stop", x1, g_eng.sStop, x2, g_eng.sStop, InpBear, STYLE_DASH);
   ObjLine(PFX_L + "entry", x1, g_eng.sEntry, x2, g_eng.sEntry, sc, STYLE_DASH);
   ObjLine(PFX_L + "tgt", x1, g_eng.sTarget, x2, g_eng.sTarget, InpBull, STYLE_DASH);
   double lossLot = SoteLossPerLot(_Symbol, d, g_eng.sEntry, g_eng.sStop);
   double lots    = SoteLots(_Symbol, RiskMoney(), lossLot, InpMaxLots);
   string lotTxt  = (lots > 0) ? " · " + DoubleToString(lots, 2) + " lots" : "";
   ObjText(PFX_L + "stopT", x2, g_eng.sStop, " Stop " + Px(g_eng.sStop), InpBear, ANCHOR_LEFT, 8);
   ObjText(PFX_L + "entryT", x2, g_eng.sEntry, " " + ((d == -1) ? "Sell" : "Buy") + " limit " + Px(g_eng.sEntry) + lotTxt, sc, ANCHOR_LEFT, 8);
   ObjText(PFX_L + "tgtT", x2, g_eng.sTarget, " Target " + Px(g_eng.sTarget) + " · " + DoubleToString(g_eng.RR(), 1) + "R", InpBull, ANCHOR_LEFT, 8);
   if(cf.hasFvg && cf.fBar >= 0)
     {
      ObjRect(PFX_L + "fvg", time[cf.fBar], cf.fTop, x1, cf.fBot, InpFvgFill, InpNeutral);
      ObjText(PFX_L + "fvgT", x1, cf.fBot, "FVG ", InpNeutral, ANCHOR_RIGHT_LOWER, 8);
     }
   if(cf.hasOb && cf.oBar >= 0)
     {
      ObjRect(PFX_L + "ob", time[cf.oBar], cf.oTop, x1, cf.oBot, clrNONE, sc);
      ObjText(PFX_L + "obT", time[cf.oBar], cf.oTop, "OB", sc, ANCHOR_LEFT_LOWER, 8);
     }
   if(cf.hasLiq && cf.lB >= 0)
     {
      ObjLine(PFX_L + "liq", time[cf.lB], cf.lP, x1, cf.lP, sc, STYLE_DOT);
      ObjText(PFX_L + "liqT", time[cf.lB], cf.lP, "$$", sc, (d == -1) ? ANCHOR_LOWER : ANCHOR_UPPER, 8);
     }
  }

//+------------------------------------------------------------------+
//| History drawings made as each bar is processed                    |
//+------------------------------------------------------------------+
void DrawHistory(const datetime &time[], int i)
  {
   if(InpShowSwings && g_eng.newSH)
      ObjArrow(PFX_H + "sh" + IntegerToString(g_eng.shBar), time[g_eng.shBar], g_eng.sh, true, InpBear);
   if(InpShowSwings && g_eng.newSL)
      ObjArrow(PFX_H + "sl" + IntegerToString(g_eng.slBar), time[g_eng.slBar], g_eng.sl, false, InpBull);

   int ev = g_eng.ev;
   if(!InpShowBreaks || ev == 0 || g_eng.evLvl == SOTE_NA || g_eng.evFrom < 0)
      return;
   int a = MathAbs(ev);
   if(a == 3 && !InpShowWeak)
      return;
   string txt = (a == 1) ? "BOS" : (a == 2) ? "CHoCH" : "Weak CHoCH";
   color  c   = (ev > 0) ? InpBull : InpBear;
   if(a == 3)
      c = InpNeutral;
   string base = PFX_H + "brk" + IntegerToString(++g_objSeq);
   ObjLine(base, time[g_eng.evFrom], g_eng.evLvl, time[i], g_eng.evLvl, c, (a == 3) ? STYLE_DOT : STYLE_SOLID);
   int mid = (g_eng.evFrom + i) / 2;
   ObjText(base + "_t", time[mid], g_eng.evLvl, txt, c, (ev > 0) ? ANCHOR_LOWER : ANCHOR_UPPER, 8);
   SotePush(g_breaks, base);
   while(ArraySize(g_breaks) > InpMaxBreaks)
     {
      ObjectDelete(0, g_breaks[0]);
      ObjectDelete(0, g_breaks[0] + "_t");
      ArrayRemove(g_breaks, 0, 1);
     }
  }

//+------------------------------------------------------------------+
void Notify(string msg)
  {
   string full = _Symbol + " " + SoteTfName(_Period) + ": " + msg;
   if(InpAlertPopup)
      Alert(full);
   if(InpAlertPush)
      SendNotification(full);
  }

void AlertsForBar(void)
  {
   int ev = g_eng.ev;
   string side = (g_eng.sDir == -1) ? "sell" : "buy";
   if(InpAlertBreaks && (MathAbs(ev) == 1 || MathAbs(ev) == 2))
      Notify(((ev > 0) ? "bullish " : "bearish ") + ((MathAbs(ev) == 1) ? "BOS" : "CHoCH") + " at " + Px(g_eng.evLvl));
   if(!InpAlertSetup)
      return;
   if(g_eng.touchZone)
      Notify("price reached the " + side + " OTE zone " + Px(g_eng.ZoneLo()) + " - " + Px(g_eng.ZoneHi()));
   if(g_eng.justFilled)
      Notify(side + " limit reached at " + Px(g_eng.sEntry) + ", stop " + Px(g_eng.sStop) + ", target " + Px(g_eng.sTarget));
   if(g_eng.justWon)
      Notify("OTE setup hit its target " + Px(g_eng.sTarget));
   if(g_eng.justLost)
      Notify("OTE setup stopped out at " + Px(g_eng.sStop));
   if(g_eng.justFlip)
      Notify("structure flipped while the setup was filled");
  }

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   ArraySetAsSeries(time, false);
   ArraySetAsSeries(open, false);
   ArraySetAsSeries(high, false);
   ArraySetAsSeries(low, false);
   ArraySetAsSeries(close, false);
   if(rates_total < InpSwingLen * 2 + 20)
      return 0;

   int lastClosed = rates_total - 2;
   bool full = (prev_calculated == 0 || g_lastDone < 0 || g_lastDone > lastClosed);

//--- the higher-timeframe track is rebuilt on every new chart bar
   if(full || lastClosed != g_lastDone)
     {
      bool ok = g_htfValid && g_htf.Build(_Symbol, g_htfTf, 1500, g_par);
      if(g_htfValid && !ok && g_htfTries < 20)
        {
         g_htfTries++;
         return 0;                      // higher-TF history still loading; try again next tick
        }
      if(ok && !g_htfLoaded)
        {
         g_htfLoaded = true;
         full = true;
        }
     }

   if(full)
     {
      ObjectsDeleteAll(0, PFX_H);
      ObjectsDeleteAll(0, PFX_L);
      ArrayFree(g_breaks);
      g_eng.Reset();
      g_lastDone = MathMax(-1, lastClosed - InpMaxBars);
     }

   bool htfUsable = g_htfValid && g_htf.n > 0;
   bool processed = (lastClosed > g_lastDone);
   int  ps = PeriodSeconds();
   for(int i = g_lastDone + 1; i <= lastClosed; i++)
     {
      int ht = htfUsable ? g_htf.TrendAt(time[i] + (datetime)ps) : 0;
      g_eng.Step(open, high, low, close, i, ht, htfUsable);
      DrawHistory(time, i);
      if(!full && i == lastClosed)
         AlertsForBar();
     }
   g_lastDone = lastClosed;

//--- confluence, live drawings and panels
   string keyName = (PeriodSeconds() >= 86400) ? "PW" : "PD";
   ENUM_TIMEFRAMES keyTf = (PeriodSeconds() >= 86400) ? PERIOD_W1 : PERIOD_D1;
   double kHi = iHigh(_Symbol, keyTf, 1);
   double kLo = iLow(_Symbol, keyTf, 1);
   SOteConf cf;
   g_eng.Confluence(open, high, low, close, kHi, kLo, keyName, cf);
   if(processed)
      DrawLive(time, rates_total - 1, cf);
   double price = close[rates_total - 1];
   DrawTrendPanel(price);
   DrawSetupPanel(cf);
   ChartRedraw();
   return rates_total;
  }
//+------------------------------------------------------------------+
