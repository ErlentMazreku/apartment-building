USE master;
GO

IF DB_ID(N'ApartmentBuildingDB') IS NOT NULL
BEGIN
    ALTER DATABASE ApartmentBuildingDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ApartmentBuildingDB;
END
GO

CREATE DATABASE ApartmentBuildingDB;
GO

USE ApartmentBuildingDB;
GO

-- 1. Ndertesat
CREATE TABLE dbo.Buildings (
    BuildingId     INT IDENTITY(1,1) NOT NULL,
    Name           NVARCHAR(120)     NOT NULL,
    Address        NVARCHAR(200)     NOT NULL,
    TotalFloors    INT               NOT NULL,
    IsActive       BIT               NOT NULL CONSTRAINT DF_Buildings_IsActive DEFAULT (1),
    CONSTRAINT PK_Buildings PRIMARY KEY (BuildingId),
    CONSTRAINT UQ_Buildings_Name_Address UNIQUE (Name, Address),
    CONSTRAINT CK_Buildings_TotalFloors CHECK (TotalFloors > 0)
);
GO

-- 2. Banesat
CREATE TABLE dbo.Apartments (
    ApartmentId    INT IDENTITY(1,1) NOT NULL,
    BuildingId     INT               NOT NULL,
    ApartmentCode  NVARCHAR(20)      NOT NULL,
    FloorNumber    INT               NOT NULL,
    AreaSqMeters   DECIMAL(6,2)      NOT NULL,
    IsOccupied     BIT               NOT NULL CONSTRAINT DF_Apartments_IsOccupied DEFAULT (0),
    CONSTRAINT PK_Apartments PRIMARY KEY (ApartmentId),
    CONSTRAINT FK_Apartments_Buildings FOREIGN KEY (BuildingId) REFERENCES dbo.Buildings(BuildingId),
    CONSTRAINT UQ_Apartments_Building_Code UNIQUE (BuildingId, ApartmentCode),
    CONSTRAINT CK_Apartments_FloorNumber CHECK (FloorNumber >= 0),
    CONSTRAINT CK_Apartments_AreaSqMeters CHECK (AreaSqMeters > 10.00)
);
GO

-- 3. Banoret
CREATE TABLE dbo.Residents (
    ResidentId     INT IDENTITY(1,1) NOT NULL,
    FullName       NVARCHAR(120)     NOT NULL,
    Email          NVARCHAR(150)     NOT NULL,
    Phone          NVARCHAR(30)      NOT NULL,
    IsActive       BIT               NOT NULL CONSTRAINT DF_Residents_IsActive DEFAULT (1),
    RegisteredAt   DATE              NOT NULL CONSTRAINT DF_Residents_RegisteredAt DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Residents PRIMARY KEY (ResidentId),
    CONSTRAINT UQ_Residents_Email UNIQUE (Email)
);
GO

-- 4. Tabela lidhese Many-to-Many (Banesa <-> Banore)
CREATE TABLE dbo.ApartmentResidents (
    ApartmentId    INT               NOT NULL,
    ResidentId     INT               NOT NULL,
    RoleType       NVARCHAR(20)      NOT NULL, -- 'Owner', 'Tenant'
    MoveInDate     DATE              NOT NULL,
    MoveOutDate    DATE              NULL,
    CONSTRAINT PK_ApartmentResidents PRIMARY KEY (ApartmentId, ResidentId, MoveInDate),
    CONSTRAINT FK_ApartmentResidents_Apartments FOREIGN KEY (ApartmentId) REFERENCES dbo.Apartments(ApartmentId),
    CONSTRAINT FK_ApartmentResidents_Residents FOREIGN KEY (ResidentId) REFERENCES dbo.Residents(ResidentId),
    CONSTRAINT CK_ApartmentResidents_RoleType CHECK (RoleType IN (N'Owner', N'Tenant')),
    CONSTRAINT CK_ApartmentResidents_Dates CHECK (MoveOutDate IS NULL OR MoveOutDate >= MoveInDate)
);
GO

-- 5. Tabela Lookup per kategorite e tarifave
CREATE TABLE dbo.FeeCategories (
    FeeCategoryId  INT IDENTITY(1,1) NOT NULL,
    CategoryName   NVARCHAR(80)      NOT NULL,
    DefaultAmount  DECIMAL(10,2)     NOT NULL,
    CONSTRAINT PK_FeeCategories PRIMARY KEY (FeeCategoryId),
    CONSTRAINT UQ_FeeCategories_Name UNIQUE (CategoryName),
    CONSTRAINT CK_FeeCategories_DefaultAmount CHECK (DefaultAmount > 0)
);
GO

-- 6. Tarifat mujore per banese
CREATE TABLE dbo.MonthlyFees (
    MonthlyFeeId   INT IDENTITY(1,1) NOT NULL,
    ApartmentId    INT               NOT NULL,
    FeeCategoryId  INT               NOT NULL,
    BillingMonth   DATE              NOT NULL, -- p.sh. '2026-10-01'
    DueDate        DATE              NOT NULL,
    AmountDue      DECIMAL(10,2)     NOT NULL,
    Status         NVARCHAR(20)      NOT NULL CONSTRAINT DF_MonthlyFees_Status DEFAULT (N'Unpaid'),
    CONSTRAINT PK_MonthlyFees PRIMARY KEY (MonthlyFeeId),
    CONSTRAINT FK_MonthlyFees_Apartments FOREIGN KEY (ApartmentId) REFERENCES dbo.Apartments(ApartmentId),
    CONSTRAINT FK_MonthlyFees_FeeCategories FOREIGN KEY (FeeCategoryId) REFERENCES dbo.FeeCategories(FeeCategoryId),
    CONSTRAINT UQ_MonthlyFees_Apt_Cat_Month UNIQUE (ApartmentId, FeeCategoryId, BillingMonth),
    CONSTRAINT CK_MonthlyFees_AmountDue CHECK (AmountDue > 0),
    CONSTRAINT CK_MonthlyFees_DueDate CHECK (DueDate >= BillingMonth),
    CONSTRAINT CK_MonthlyFees_Status CHECK (Status IN (N'Unpaid', N'Partial', N'Paid'))
);
GO

-- 7. Pagesat
CREATE TABLE dbo.Payments (
    PaymentId      INT IDENTITY(1,1) NOT NULL,
    MonthlyFeeId   INT               NOT NULL,
    PaidByResidentId INT             NULL,
    AmountPaid     DECIMAL(10,2)     NOT NULL,
    PaymentDate    DATE              NOT NULL CONSTRAINT DF_Payments_PaymentDate DEFAULT (CAST(GETDATE() AS DATE)),
    PaymentMethod  NVARCHAR(30)      NOT NULL,
    CONSTRAINT PK_Payments PRIMARY KEY (PaymentId),
    CONSTRAINT FK_Payments_MonthlyFees FOREIGN KEY (MonthlyFeeId) REFERENCES dbo.MonthlyFees(MonthlyFeeId),
    CONSTRAINT FK_Payments_Residents FOREIGN KEY (PaidByResidentId) REFERENCES dbo.Residents(ResidentId),
    CONSTRAINT CK_Payments_AmountPaid CHECK (AmountPaid > 0),
    CONSTRAINT CK_Payments_Method CHECK (PaymentMethod IN (N'Bank Transfer', N'Cash', N'Card'))
);
GO

-- 8. Kerkesat per riparime
CREATE TABLE dbo.RepairRequests (
    RepairRequestId INT IDENTITY(1,1) NOT NULL,
    ApartmentId     INT               NOT NULL,
    ReportedById    INT               NOT NULL,
    Title           NVARCHAR(150)     NOT NULL,
    Priority        NVARCHAR(20)      NOT NULL CONSTRAINT DF_RepairRequests_Priority DEFAULT (N'Medium'),
    Status          NVARCHAR(20)      NOT NULL CONSTRAINT DF_RepairRequests_Status DEFAULT (N'Open'),
    CreatedAt       DATE              NOT NULL CONSTRAINT DF_RepairRequests_CreatedAt DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_RepairRequests PRIMARY KEY (RepairRequestId),
    CONSTRAINT FK_RepairRequests_Apartments FOREIGN KEY (ApartmentId) REFERENCES dbo.Apartments(ApartmentId),
    CONSTRAINT FK_RepairRequests_Residents FOREIGN KEY (ReportedById) REFERENCES dbo.Residents(ResidentId),
    CONSTRAINT CK_RepairRequests_Priority CHECK (Priority IN (N'Low', N'Medium', N'High')),
    CONSTRAINT CK_RepairRequests_Status CHECK (Status IN (N'Open', N'In Progress', N'Resolved'))
);
GO