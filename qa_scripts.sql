-- ===================================================
-- QA Scripts para SQL Server
-- ===================================================

-- 1. Revisar tablas sin registros
SELECT t.name AS TableName, i.rows AS RowCounts
FROM sys.tables t
INNER JOIN sys.sysindexes i ON t.object_id = i.id AND i.indid < 2
WHERE i.rows = 0
ORDER BY t.name;
GO

-- 2. Buscar registros duplicados (ejemplo: correos en tabla de usuarios)
SELECT Email, COUNT(*) AS Total
FROM Users
GROUP BY Email
HAVING COUNT(*) > 1;
GO

-- 3. Revisar columnas con valores nulos inesperados (ejemplo: usuarios sin email)
SELECT COUNT(*) AS NullEmails
FROM Users
WHERE Email IS NULL;
GO

-- 4. Chequear relaciones huérfanas (ejemplo: pedidos sin cliente asociado)
SELECT o.OrderID
FROM Orders o
LEFT JOIN Customers c ON o.CustomerID = c.CustomerID
WHERE c.CustomerID IS NULL;
GO

-- 5. Revisar índices fragmentados
SELECT 
    dbschemas.[name] AS SchemaName, 
    dbtables.[name] AS TableName, 
    dbindexes.[name] AS IndexName,
    indexstats.avg_fragmentation_in_percent
FROM sys.dm_db_index_physical_stats (DB_ID(), NULL, NULL, NULL, NULL) AS indexstats
INNER JOIN sys.tables dbtables ON dbtables.[object_id] = indexstats.[object_id]
INNER JOIN sys.schemas dbschemas ON dbtables.[schema_id] = dbschemas.[schema_id]
INNER JOIN sys.indexes AS dbindexes ON dbindexes.[object_id] = indexstats.[object_id]
    AND indexstats.index_id = dbindexes.index_id
WHERE indexstats.avg_fragmentation_in_percent > 20
ORDER BY indexstats.avg_fragmentation_in_percent DESC;
GO

-- 6. Verificar constraints deshabilitadas
SELECT name, type_desc, is_disabled
FROM sys.check_constraints
WHERE is_disabled = 1;
GO

-- 7. Monitorear queries más pesadas (últimas ejecutadas)
SELECT TOP 10
    qs.total_logical_reads AS LogicalReads,
    qs.execution_count,
    qs.total_worker_time AS TotalCPU,
    qs.total_elapsed_time / qs.execution_count AS AvgElapsedTime,
    SUBSTRING(qt.text, (qs.statement_start_offset/2)+1, 
        ((CASE qs.statement_end_offset
          WHEN -1 THEN DATALENGTH(qt.text)
          ELSE qs.statement_end_offset END
         - qs.statement_start_offset)/2) + 1) AS QueryText
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) qt
ORDER BY qs.total_logical_reads DESC;
GO

-- 8. Contar registros por tabla (overview)
SELECT 
    t.name AS TableName,
    SUM(p.rows) AS RowCounts
FROM sys.tables t
INNER JOIN sys.partitions p ON t.object_id = p.object_id
WHERE p.index_id IN (0,1)
GROUP BY t.name
ORDER BY RowCounts DESC;
GO
