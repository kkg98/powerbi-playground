# Power Query: Investment Transactions Data Cleaning

## Overview

This project demonstrates data cleaning techniques in Power Query (M language) applied to a simulated investment transaction dataset. It was built to practice common real-world data quality problems in a finance context.

The dataset (`investment_transactions_dirty.csv`) contains 30 rows of intentionally dirty transaction data — the kind of raw export you would realistically receive from a portfolio management or trading system.

---

## The Dataset

**File:** `investment_transactions_dirty.csv`  
**Theme:** Investment transaction log — trades across equities, fixed income, and FX  
**Columns:** Transaction_ID, Trade_Date, Client_Name, Asset_Class, Region, Instrument, Quantity, Price, Fee, Settlement_Date, Status, Currency, Notes

---

## Data Quality Problems

| Column | Problem | Example |
|---|---|---|
| `Client_Name` | Leading / trailing whitespace | `" Goldman Sarah "` |
| `Asset_Class` | Inconsistent casing + redundant prefix | `"CLASS: FIXED INCOME"`, `"class: equity"` |
| `Region` | Redundant prefix on every row | `"Region: EMEA"` |
| `Fee` | Fee waivers stored as `"-"` instead of null | `"-"` |
| `Price` | Numeric value stored as text with currency suffix and thousand separators | `"1,234.50 USD"` |
| `Trade_Date` | Two mixed date formats | `"2024-01-15"` and `"16/01/2024"` |
| `Settlement_Date` | Relative duration strings instead of dates | `"3d"`, `"2w"`, `"10d"` |

---

## Cleaning Steps

### Step 1 — Type only the clean columns
Rather than letting Power BI auto-detect all types on load (which can silently misparse dirty columns), only the genuinely clean columns are typed immediately. Dirty columns are left as text until they are cleaned.

### Step 2 — Trim `Client_Name`
Leading and trailing whitespace is removed using `Text.Trim`. Without this, the same client appears as multiple distinct values in any grouping or relationship.

```
Table.TransformColumns(#"Changed Type",{{"Client_Name", Text.Trim, type text}})
```

### Step 3 — Normalize `Asset_Class` and `Region`
`Asset_Class` had three problems: inconsistent casing (`"Equity"`, `"equity"`, `"EQUITY"`), a redundant `"Class: "` prefix, and a side effect where normalizing casing with `Text.Proper` turned `"FX"` into `"Fx"`.

Fix order matters here — `Text.Proper` is applied first, then the prefix is stripped, then `"Fx"` is corrected back to `"FX"`. Doing it in a different order would require handling all three casing variants of the prefix separately.

`Region` had only the prefix problem — `"Region: "` is stripped with a simple `ReplaceText`.

### Step 4 — Handle fee waivers in `Fee`
The value `"-"` was used to indicate a waived fee. This is replaced with `null` rather than `0` — a fee of zero and a fee that does not apply are different things. Using `null` means the row is correctly excluded from aggregations like average fee or total fees.

`Replacer.ReplaceValue` is used (not `Replacer.ReplaceText`) because the match needs to be exact — a whole-cell match, not a substring match.

### Step 5 — Split and clean `Price`
Price was stored as text combining the numeric value, a thousand separator, and a currency code: `"1,234.50 USD"`. 

Rather than simply stripping the currency code and losing that information, the column is duplicated first to create a separate `Price_Currency` column. Then `Text.BeforeDelimiter` and `Text.AfterDelimiter` split on the space to separate the number from the currency code cleanly. The thousand separator comma is removed before the split.

This preserves the currency denomination per trade, which matters because the dataset contains transactions in USD, EUR, JPY, CHF, and several other currencies.

### Step 6 — Fix mixed date formats in `Trade_Date`
The column contained two formats mixed together: ISO (`"2024-01-15"`) and European (`"16/01/2024"`). Applying a single type cast would error on one format or the other.

For this specific dataset, the `en-GB` locale handles both correctly — ISO format is unambiguous under any locale, and `en-GB` parses `dd/MM/yyyy` correctly. This is a simpler and more readable solution than a conditional `if Text.Contains(_, "/")` approach, which would be needed if the two formats were genuinely ambiguous (e.g. US `MM/dd/yyyy` mixed with UK `dd/MM/yyyy`).

```
Table.TransformColumnTypes(#"Changed Type2", {{"Trade_Date", type date}}, "en-GB")
```

### Step 7 — Reconstruct `Settlement_Date` from relative duration strings
This is the most involved step. Settlement dates were stored as relative duration strings — `"3d"` means 3 days after the trade date, `"2w"` means 2 weeks after.

The approach:

1. **Split** the string into number and unit using `SplitTextByCharacterTransition` — this correctly handles multi-digit numbers like `"10d"` where a character-position approach (`Text.Start`) would fail
2. **Map** the unit letter to a day multiplier: `"d"` → `1`, `"w"` → `7`
3. **Type** the multiplier column as `duration` — Power Query interprets a bare number as days
4. **Multiply** number × unit duration to get the total duration
5. **Add** to `Trade_Date` to get the actual settlement date
6. **Remove** all helper columns

```
// Split "10d" → "10", "d"
Table.SplitColumn(..., Splitter.SplitTextByCharacterTransition({"0".."9"}, 
    (c) => not List.Contains({"0".."9"}, c)), {"Settlement_Date.1", "Settlement_Date.2"})

// Add duration to trade date
Table.AddColumn(..., "Settlement Date", each [Trade_Date] + [Settlement Duration])
```

---

## Key Techniques Demonstrated

- Deliberate type assignment — typing columns only after cleaning, not on load
- `Text.Trim` for whitespace cleanup
- `Text.Proper` for casing normalization, with awareness of its side effects
- `Replacer.ReplaceValue` vs `Replacer.ReplaceText` — exact match vs substring match
- Null vs zero — representing missing data correctly for clean aggregations
- `Text.BeforeDelimiter` / `Text.AfterDelimiter` for structured text splitting
- Locale-aware date parsing with `en-GB`
- `SplitTextByCharacterTransition` for splitting mixed alphanumeric strings
- Duration arithmetic — computing dates from relative offsets

---

## Files

| File | Description |
|---|---|
| `investment_transactions_dirty.csv` | Source data with all quality problems intact |
| `cleaning_query.pq` | Full commented Power Query M script |

---

## Notes

The dataset is simulated and created specifically to practice these cleaning techniques. All transactions, client names, and prices are fictional. The file is intentionally dirty — each quality problem was designed to demonstrate a specific cleaning pattern in Power Query.

This repo serves as a personal reference for M code patterns I use regularly.
