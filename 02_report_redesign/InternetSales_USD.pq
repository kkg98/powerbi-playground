// Power Query (M) for the fact table InternetSales_USD
// Last step removes the test order SO99999 (non-existent ProductKey 1001, dated 25 Dec 2004)
let
    Source = Excel.Workbook(File.Contents("C:\PowerBI\databaza2.xlsx"), null, true),
    InternetSales_USD_Sheet = Source{[Item="InternetSales_USD",Kind="Sheet"]}[Data],
    #"Promoted Headers" = Table.PromoteHeaders(InternetSales_USD_Sheet, [PromoteAllScalars=true]),
    #"Changed Type" = Table.TransformColumnTypes(#"Promoted Headers",{{"ProductKey", Int64.Type}, {"SaleDateKey", type date}, {"CustomerKey", Int64.Type}, {"PromotionKey", Int64.Type}, {"CurrencyKey", Int64.Type}, {"SalesTerritoryKey", Int64.Type}, {"SalesOrderNumber", type text}, {"SalesOrderLineNumber", Int64.Type}, {"OrderQuantity", Int64.Type}, {"UnitPrice_USD", type number}, {"ExtendedAmount_USD", type number}, {"UnitPriceDiscountPct", Int64.Type}, {"DiscountAmount_USD", Int64.Type}, {"ProductStandardCost_USD", type number}, {"TotalProductCost_USD", type number}, {"SalesAmount_USD", type number}, {"TaxAmt_USD", type number}, {"Freight_USD", type number}}),
    #"Renamed Columns" = Table.RenameColumns(#"Changed Type",{{"SalesAmount_USD", "SalesAmount_USD"}}),
    #"Filtered Rows" = Table.SelectRows(#"Renamed Columns", each ([SalesOrderNumber] <> "SO99999"))
in
    #"Filtered Rows"
