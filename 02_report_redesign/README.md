# Report Redesign: Check the Data, Then Cut the Clutter

## Overview

This project takes a first-draft Power BI page from a training course and rebuilds it as a one-page report. The goal was to answer one question: **what has to be left out so that the main point becomes visible?**

Before building anything, the source data was checked. That check found two problems that would have made the finished report tell the wrong story.

**Data:** Microsoft AdventureWorks sample (fictional bike retailer), internet sales, July 2001 to June 2004, amounts in USD.
**Model:** star schema with one fact table and four dimensions, built and loaded from Excel via Power Query.
**Files:** `MediaAffairs_Demo.pbix` (report), `measures.dax`, `InternetSales_USD.pq`, `clean_theme.json`

---

## The Data Model

| Table | Role | Rows | Key |
|---|---|---|---|
| `InternetSales_USD` | Fact | 60,398 order lines (27,659 orders) | SaleDateKey, ProductKey, SalesTerritoryKey, CurrencyKey |
| `DateTime` | Dimension (marked as date table) | 1,282 days | DateKey |
| `Products` | Dimension | 606 | ProductKey |
| `SalesTerritory` | Dimension | 11 territories, 6 countries | SalesTerritoryKey |
| `Currency` | Dimension (hidden) | 105 | CurrencyKey |

All relationships are one-to-many from dimension to fact, single filter direction. Measures live in a separate `_Measures` table.

---

## Step 1: Check the Data Before Building

### Problem 1: A test order that does not belong to the business
Order `SO99999` is dated 25 December 2004, has a round unit price of exactly 5,000 USD, and points to `ProductKey 1001`, which does not exist in the product table. In any product visual it shows up as a `(Blank)` category.

**Fix:** removed in Power Query, not hidden in a visual filter. The step is visible in the query and documented:

```
#"Filtered Rows" = Table.SelectRows(#"Renamed Columns", each ([SalesOrderNumber] <> "SO99999"))
```

Result: total sales 26,059,867 USD to 26,054,827 USD, orders 27,660 to 27,659.

Note: the "Does Not Equal" text filter was used instead of unticking the value in the column dropdown. The dropdown only loads 1,000 of the 27,660 order numbers, and a filter built from an incomplete list can keep the wrong rows.

### Problem 2: The data stops in June 2004
June 2004 has around 1.8M USD in sales. July 2004 has around 51K USD. Plotted unfiltered, the monthly line looks like a collapse in sales:

![Unfiltered monthly sales](./datenende_ungefiltert.png)

That drop is not a business event. The extract simply ends. **Fix:** the monthly chart is filtered to months before July 2004, and the subtitle states the period covered.

### Also noted
`UnitPriceDiscountPct` and `DiscountAmount_USD` are typed as whole numbers in the query. In this dataset every discount is 0, so nothing is lost, but with real data a 2% discount would be rounded to 0. It should be a decimal type.

---

## Step 2: Before

![Before](./vorher.png)

What is wrong with the first draft:

- **The pie chart measures nothing.** It counts `SalesTerritoryCountry` per year. Every year has the same 11 territory rows, so every slice is 25%. The chart looks finished and carries no information.
- **Time as a pie.** Years are a sequence. A sequence is read as a line, not as slices.
- **Titles describe fields, not findings.** "Sum of SalesAmount_USD by SalesTerritoryCountry" tells the reader what was dragged into the visual, not what to take away.
- **Every bar has the same colour**, so nothing stands out.

---

## Step 3: After

![After](./nachher.png)

What changed and why:

| Change | Reason |
|---|---|
| Headline states the finding: "Die USA bringen mehr als ein Drittel des Umsatzes, die Top 10 sind ausschließlich Mountain-200 und Road-150" | The reader gets the point before looking at any chart |
| Three KPI cards: Umsatz, Bestellungen, Ø Bestellwert | Three numbers give the scale. More would compete for attention |
| Pie chart removed, monthly sales shown as a line | Time is read as a line |
| Country bars sorted, only the largest highlighted, everything else grey | The eye looks for colour first. One colour, one message |
| Axes, axis titles and gridlines removed where values are labelled on the bars | The reader does not have to look twice |
| Top 10 products only, not all 158 products with sales | Leaving out the long tail makes the pattern visible |
| No slicers | This page answers one question. Filters would invite a different one |

---

## Measures

See [`measures.dax`](./measures.dax). The one worth explaining:

```
Anteil am Gesamt = DIVIDE ( [Umsatz], CALCULATE ( [Umsatz], ALL ( SalesTerritory ) ) )
```

`CALCULATE` with `ALL ( SalesTerritory )` removes the country filter for the denominator, so each country's sales are divided by the total across all countries. This is the logic behind any "share of total" figure, for example "the US accounts for 36% of sales".

---

## Key Takeaways

1. **Check the data first.** Both problems here would have produced a convincing but wrong chart.
2. **Fix data problems at the source (Power Query), not in the visual.** A visual-level filter only fixes one chart. A query step fixes the model and leaves a visible trail.
3. **A finished-looking chart is not the same as a correct one.** The 25% pie chart is the proof.
4. **Design is mostly subtraction.** Most of the improvement came from removing things.

---

## Tools

Power BI Desktop (April 2026), Power Query (M), DAX. Data checks were cross-validated in Python (pandas) against the source Excel file.
