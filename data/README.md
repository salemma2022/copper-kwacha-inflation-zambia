# Data

`zambia_copper_fx_cpi_monthly_2000_2024.csv` holds monthly data from January 2000 to December 2024 (300 rows).

| Column       | Description                                              |
|--------------|----------------------------------------------------------|
| `month`      | Month as `YYYY-MM`                                       |
| `copper_usd_per_tonne` | Copper spot price (USD/tonne)                  |
| `zmw_per_usd` | ZMW per USD (period average, rebasing-adjusted)         |
| `cpi_2010_100` | Headline CPI (2010 = 100)                              |
| `ln_copper`  | Log of the copper spot price (USD/tonne)                 |
| `ln_fx`      | Log of the ZMW/USD exchange rate (period average)        |
| `ln_cpi`     | Log of headline CPI (2010 = 100)                         |
| `dln_copper` | Monthly copper return, % (100 × Δ ln_copper)             |
| `dln_fx`     | Monthly exchange-rate change, % (100 × Δ ln_fx)          |
| `infl_m`     | Monthly inflation, % (100 × Δ ln_cpi)                    |
| `infl_yoy`   | Year-on-year inflation, % (from 2001-01)                 |

## Sources

- **Copper price:** World Bank Commodity Price Data (the "Pink Sheet"), monthly
- **Exchange rate:** Bank of Zambia, official ZMW/USD rate, adjusted for the 2013 rebasing
- **CPI:** Zambia Statistics Agency (ZamStats), *The Monthly*
