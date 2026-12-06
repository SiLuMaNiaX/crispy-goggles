# Structure Bias & OTE Setup (TradingView, Pine Script v6)

An original indicator that does "direction first, then the plan" on one chart:

| Part | What it shows |
|---|---|
| **Market structure** | Swing highs/lows, BOS, CHoCH, weak (internal) CHoCH, and the **protected level**, which is the swing that must hold for the trend to stay valid |
| **Direction table** | Trend, protected level, pullback status and premium/discount on the chart TF **and a higher TF**, a plain-words bias, and the next target |
| **OTE setup** | The 62–79% pullback zone of the current leg, a limit entry (0.705), a stop beyond the protected level, a target, and R:R. The plan follows the leg ("moves with each new low") until it fills |
| **Confluence grade** | Extra reasons inside the zone: `$$` resting liquidity, unfilled **FVG**, **OB**, previous day/week high or low. A = 3+, B = 2, C = 1, D = OTE only |
| **Position size** | Lots for the risk you choose (% of balance or fixed amount), in your account currency, with risk and reward amounts |

## Install
1. TradingView → **Pine Editor** → *Open → New blank indicator*.
2. Paste in all of `structure_ote.pine`, then click **Save** and **Add to chart**.
3. Settings → **Risk & position size**: enter your balance, account currency and risk. For CFDs/indices, set *Units per 1.00 lot* from your broker's contract spec (auto sets forex to 100,000, XAU to 100, XAG to 5,000, everything else to 1).

## How it decides
- **Swing**: a pivot with `Swing length` lower highs / higher lows on each side. A swing only appears `Swing length` bars after it forms.
- **BOS**: a close (or wick, if set) through the last swing in the trend's direction. The protected level becomes the opposite extreme of that leg.
- **CHoCH**: a close through the protected level. The trend flips, and the old leg extreme becomes the new protected level.
- **Weak CHoCH**: a close through an internal swing against the trend that leaves the protected level intact. It is a warning, and the trend does not change.
- **Higher TF**: taken from the last *closed* higher-TF bar, so it doesn't repaint. Auto mapping: 1m→15m, 5m/15m→1H, 1H→4H, 4H→1D, 1D→1W.
- **Setup states**: 🟡 limit set → 🟢 filled → ✅ target / 🔴 stopped. ⚪ *watch only* means the setup goes against the higher TF or its R:R is below the minimum.

## Alerts
Create an alert on the indicator with **Any alert() function call** for detailed messages. You can also pick one of these conditions: Bullish/Bearish BOS-CHoCH, *Price reached the OTE zone*, *OTE limit filled*, *Setup closed*.

## Notes
- Fill, target and stop tracking is a simple bar-by-bar check on the chart's own candles. It is not a backtest.
- The size calculation depends on correct contract size and on TradingView's currency conversion. Check the numbers against your broker before trading.
- This is for education and charting. It is not financial advice, and it is not affiliated with any educator or broker.
