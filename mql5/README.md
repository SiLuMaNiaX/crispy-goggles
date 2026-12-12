# Structure Bias & OTE Setup for MetaTrader 5 (XAUUSD)

This is the MetaTrader 5 version of `tradingview/structure_ote.pine`. It has three files, and the indicator and the EA share the same engine:

| File | Copy to | What it does |
|---|---|---|
| `Include/StructureOTE.mqh` | `MQL5/Include/` | Engine: swings, BOS, CHoCH, protected level, higher-TF track, OTE plan, confluence, lot size |
| `Indicators/StructureOTE.mq5` | `MQL5/Indicators/` | Draws the structure and the OTE zone, the stop/entry/target boxes, the **direction panel** and the **setup panel**, plus alerts |
| `Experts/StructureOTE_EA.mq5` | `MQL5/Experts/` | Places, moves and cancels the OTE **limit order** on XAUUSD, sized from your risk. One trade at a time |

## Install
1. In MT5, choose **File → Open Data Folder**, then copy each file into the folder shown above.
2. Open **MetaEditor** (F4), open the two `.mq5` files and press **Compile** (F7) on each.
3. **Indicator:** drag *StructureOTE* onto an XAUUSD chart. M15, H1 or H4 work well. The higher TF is picked automatically: M15→H1, H1→H4, H4→D1.
4. **EA:** drag *StructureOTE_EA* onto an XAUUSD chart and tick *Allow Algo Trading*. **Run it in the Strategy Tester and on a demo account first.**

## How the EA trades
On each new bar it re-reads the last `History bars` closed bars and gets the engine's current plan:

- **Limit set** (direction agrees with the higher TF, R:R ≥ minimum, grade ≥ minimum): it places a **SELL LIMIT / BUY LIMIT** at the 0.705 pullback. The stop goes beyond the protected level plus 0.1 × ATR, and the target at the leg extreme. While the order waits, it **follows the leg**, so each new low or high moves the order.
- **Plan gone** (CHoCH, watch-only state, grade drops, daily loss hit, outside the session): it deletes the order.
- **Position open:** it moves the stop to entry at `Break-even R` (default 1R), and closes on a CHoCH against the position (on by default). It trades each leg once.

### Gold-specific defaults
- Stop distances are in **price** (USD on XAUUSD), so they work whether your broker quotes gold with 2 or 3 digits:
  - `Min stop` 3.0: no oversized lots on tiny stops.
  - `Max stop` 40.0.
  - `Max spread` 0.60: no orders are placed or moved while the spread is wider than this.
- Lot size comes from MT5's own `OrderCalcProfit` for the entry→stop move. That is correct for your broker's contract size (usually 100 oz per lot) and your account currency. It always rounds **down** to the volume step, and it skips the trade if even the minimum lot would risk more than you chose.
- `Risk` defaults to 0.5% per trade, with `Max lots` 2.0 and `Daily loss` 3%.
- `Session` runs from 01:00 to 22:00 server time, which avoids the daily rollover hour when gold spreads widen.

## Testing it properly
- In the Strategy Tester, use **Every tick based on real ticks** with your broker's XAUUSD and real spread. Bar-only modes make limit fills look better than they are.
- Test several years and both timeframes you'd trade. Then re-test with nearby settings (swing length 4–6, entry 0.66–0.75). If the result only works at one value, it is curve-fitted.
- Fewer than about 30 trades proves nothing either way.
- Then run it on demo for a few weeks and compare its fills with the tester.

## Differences from the TradingView version
- Everything is calculated on **closed bars** only, so the indicator and the EA don't repaint. Swings still appear `Swing length` bars after they form.
- The panels use plain text rows, and colours are inputs. The defaults suit a dark chart.
- The EA remembers "already traded this leg" only while it runs. If you restart it in the middle of a leg, it may take that leg again.
- Pending orders are sent as GTC (good till cancelled). If your broker refuses GTC for gold, the log shows why the order failed.

This is for education. It is not financial advice and it is not affiliated with any educator or broker. Trading gold on margin can lose more than you expect.
