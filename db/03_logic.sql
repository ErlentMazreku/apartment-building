USE ApartmentBuildingDB;
GO

-- =============================================
-- 1. VJEWAT (2 Views)
-- =============================================

-- View 1: Pasqyra e tarifave mujore dhe bilancit te mbetur per banese
CREATE OR ALTER VIEW dbo.vw_ApartmentFeeBalance
AS
SELECT
    mf.MonthlyFeeId,
    b.Name AS BuildingName,
    a.ApartmentCode,
    fc.CategoryName,
    mf.BillingMonth,
    mf.DueDate,
    mf.AmountDue,
    ISNULL(SUM(p.AmountPaid), 0.00) AS TotalPaid,
    mf.AmountDue - ISNULL(SUM(p.AmountPaid), 0.00) AS RemainingBalance,
    mf.Status
FROM dbo.MonthlyFees mf
INNER JOIN dbo.Apartments a ON mf.ApartmentId = a.ApartmentId
INNER JOIN dbo.Buildings b ON a.BuildingId = b.BuildingId
INNER JOIN dbo.FeeCategories fc ON mf.FeeCategoryId = fc.FeeCategoryId
LEFT JOIN dbo.Payments p ON mf.MonthlyFeeId = p.MonthlyFeeId
GROUP BY
    mf.MonthlyFeeId,
    b.Name,
    a.ApartmentCode,
    fc.CategoryName,
    mf.BillingMonth,
    mf.DueDate,
    mf.AmountDue,
    mf.Status;
GO

-- View 2: Banoret aktive dhe banesat aktuale ku banojne
CREATE OR ALTER VIEW dbo.vw_ActiveResidentsAndApartments
AS
SELECT
    r.ResidentId,
    r.FullName,
    r.Email,
    r.Phone,
    ar.RoleType,
    b.Name AS BuildingName,
    a.ApartmentCode
FROM dbo.Residents r
INNER JOIN dbo.ApartmentResidents ar ON r.ResidentId = ar.ResidentId
INNER JOIN dbo.Apartments a ON ar.ApartmentId = a.ApartmentId
INNER JOIN dbo.Buildings b ON a.BuildingId = b.BuildingId
WHERE r.IsActive = 1
  AND ar.MoveOutDate IS NULL;
GO

-- =============================================
-- 2. PROCEDURAT CRUD PER TABELEN KRYESORE (Residents)
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_CreateResident
    @FullName NVARCHAR(120),
    @Email    NVARCHAR(150),
    @Phone    NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Residents (FullName, Email, Phone)
    VALUES (@FullName, @Email, @Phone);

    SELECT SCOPE_IDENTITY() AS NewResidentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetResidentById
    @ResidentId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ResidentId, FullName, Email, Phone, IsActive, RegisteredAt
    FROM dbo.Residents
    WHERE ResidentId = @ResidentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_UpdateResident
    @ResidentId INT,
    @FullName   NVARCHAR(120),
    @Phone      NVARCHAR(30),
    @IsActive   BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Residents
    SET FullName = @FullName,
        Phone    = @Phone,
        IsActive = @IsActive
    WHERE ResidentId = @ResidentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_DeleteResident
    @ResidentId INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.Residents
    WHERE ResidentId = @ResidentId;
END;
GO

-- =============================================
-- 3. PROCEDURA E BIZNESIT ME TRANSAKSION & TRY...CATCH
-- =============================================

CREATE OR ALTER PROCEDURE dbo.usp_RecordPayment
    @MonthlyFeeId     INT,
    @PaidByResidentId INT,
    @AmountPaid       DECIMAL(10,2),
    @PaymentMethod    NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @AmountDue DECIMAL(10,2);
    DECLARE @AlreadyPaid DECIMAL(10,2);
    DECLARE @NewTotalPaid DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @AmountPaid <= 0
            THROW 50001, 'Shuma e pageses duhet te jete me e madhe se zero.', 1;

        SELECT @AmountDue = AmountDue
        FROM dbo.MonthlyFees
        WHERE MonthlyFeeId = @MonthlyFeeId;

        IF @AmountDue IS NULL
            THROW 50002, 'Tarifa mujore e specifikuar nuk ekziston.', 1;

        SELECT @AlreadyPaid = ISNULL(SUM(AmountPaid), 0.00)
        FROM dbo.Payments
        WHERE MonthlyFeeId = @MonthlyFeeId;

        SET @NewTotalPaid = @AlreadyPaid + @AmountPaid;

        IF @NewTotalPaid > @AmountDue
            THROW 50003, 'Pagesa tejkalon shumen e mbetur te tarifes mujore.', 1;

        INSERT INTO dbo.Payments (MonthlyFeeId, PaidByResidentId, AmountPaid, PaymentMethod)
        VALUES (@MonthlyFeeId, @PaidByResidentId, @AmountPaid, @PaymentMethod);

        UPDATE dbo.MonthlyFees
        SET Status = CASE
            WHEN @NewTotalPaid = @AmountDue THEN N'Paid'
            ELSE N'Partial'
        END
        WHERE MonthlyFeeId = @MonthlyFeeId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- =============================================
-- 4. PESË PYETJE RAPORTUESE (5 Report Queries)
-- =============================================

-- Raporti 1: Cilat banesa kane borxh te papaguar mbi 30 EUR ne total? (JOIN + GROUP BY + HAVING)
SELECT
    b.Name AS BuildingName,
    a.ApartmentCode,
    SUM(v.RemainingBalance) AS TotalDebt
FROM dbo.vw_ApartmentFeeBalance v
INNER JOIN dbo.Apartments a ON v.ApartmentCode = a.ApartmentCode AND v.BuildingName = (SELECT Name FROM dbo.Buildings WHERE BuildingId = a.BuildingId)
INNER JOIN dbo.Buildings b ON a.BuildingId = b.BuildingId
WHERE v.RemainingBalance > 0
GROUP BY b.Name, a.ApartmentCode
HAVING SUM(v.RemainingBalance) >= 30.00;

-- Raporti 2: Cilat banesa kane ose nuk kane kerkesa riparimi te hapura? (LEFT JOIN)
SELECT
    a.ApartmentCode,
    b.Name AS BuildingName,
    rr.Title AS OpenRepairTitle,
    rr.Priority
FROM dbo.Apartments a
INNER JOIN dbo.Buildings b ON a.BuildingId = b.BuildingId
LEFT JOIN dbo.RepairRequests rr
    ON a.ApartmentId = rr.ApartmentId AND rr.Status IN (N'Open', N'In Progress');

-- Raporti 3: Cilat banesa kane vleren e tarifes mujore me te larte se mesatarja e pergjithshme? (Subquery)
SELECT
    a.ApartmentCode,
    mf.BillingMonth,
    mf.AmountDue
FROM dbo.MonthlyFees mf
INNER JOIN dbo.Apartments a ON mf.ApartmentId = a.ApartmentId
WHERE mf.AmountDue > (
    SELECT AVG(AmountDue)
    FROM dbo.MonthlyFees
);

-- Raporti 4: Sa jane shpenzimet totale te paguara per secilen kategori tarife? (CTE)
WITH CategoryPayments AS (
    SELECT
        fc.CategoryName,
        SUM(p.AmountPaid) AS TotalCollected
    FROM dbo.Payments p
    INNER JOIN dbo.MonthlyFees mf ON p.MonthlyFeeId = mf.MonthlyFeeId
    INNER JOIN dbo.FeeCategories fc ON mf.FeeCategoryId = fc.FeeCategoryId
    GROUP BY fc.CategoryName
)
SELECT
    CategoryName,
    TotalCollected
FROM CategoryPayments
ORDER BY TotalCollected DESC;

-- Raporti 5: Si renditen banesat brenda seciles ndertese sipas siperfaqes? (Window Function)
SELECT
    b.Name AS BuildingName,
    a.ApartmentCode,
    a.AreaSqMeters,
    RANK() OVER (PARTITION BY b.BuildingId ORDER BY a.AreaSqMeters DESC) AS AreaRankInBuilding
FROM dbo.Apartments a
INNER JOIN dbo.Buildings b ON a.BuildingId = b.BuildingId;
GO

-- =============================================
-- 5. THIRRJED EXEC (Njera pritet te deshtoje siç duhet)
-- =============================================

-- Thirrje e suksesshme: paguan 20.00 EUR te mbetura per tarifen #3 (25.00 + 20.00 = 45.00 -> Paid)
EXEC dbo.usp_RecordPayment
    @MonthlyFeeId     = 3,
    @PaidByResidentId = 2,
    @AmountPaid       = 20.00,
    @PaymentMethod    = N'Bank Transfer';
GO

-- Thirrje qe pritet te deshtoje: tejkalon shumen e mbetur te tarifes #6 (e cila eshte 45.00 EUR)
EXEC dbo.usp_RecordPayment
    @MonthlyFeeId     = 6,
    @PaidByResidentId = 4,
    @AmountPaid       = 999.00,
    @PaymentMethod    = N'Cash';
GO