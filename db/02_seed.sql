USE ApartmentBuildingDB;
GO

-- Ndertesat
INSERT INTO dbo.Buildings (Name, Address, TotalFloors, IsActive)
VALUES
    (N'Rezidenca Adriatik A', N'Via del Mare 14, Bibione', 6, 1),
    (N'Rezidenca Adriatik B', N'Via del Mare 18, Bibione', 5, 1),
    (N'Kompleksi Qendra',     N'Rruga Nena Tereze 42',   4, 1);

-- Banesat (10 banesa)
INSERT INTO dbo.Apartments (BuildingId, ApartmentCode, FloorNumber, AreaSqMeters, IsOccupied)
VALUES
    (1, N'A-101', 1, 65.00, 1),
    (1, N'A-102', 1, 80.50, 1),
    (1, N'A-201', 2, 72.00, 1),
    (1, N'A-301', 3, 95.00, 1),
    (1, N'A-401', 4, 55.00, 0),
    (2, N'B-101', 1, 68.00, 1),
    (2, N'B-201', 2, 85.00, 1),
    (2, N'B-301', 3, 60.00, 1),
    (3, N'C-101', 1, 75.00, 1),
    (3, N'C-201', 2, 90.00, 1);

-- Banoret (10 banore, perfshire 1 banor joaktiv)
INSERT INTO dbo.Residents (FullName, Email, Phone, IsActive, RegisteredAt)
VALUES
    (N'Elena Rossi',      N'elena.rossi@example.com',      N'+39 0431 550101', 1, '2025-01-10'),
    (N'Marco Conti',      N'marco.conti@example.com',      N'+39 0431 550102', 1, '2025-02-15'),
    (N'Arta Krasniqi',    N'arta.krasniqi@example.com',    N'+383 44 200103', 1, '2025-03-01'),
    (N'Driton Berisha',   N'driton.berisha@example.com',   N'+383 44 200104', 1, '2025-03-20'),
    (N'Giulia Bianchi',   N'giulia.bianchi@example.com',   N'+39 0431 550105', 1, '2025-04-05'),
    (N'Besnik Gashi',     N'besnik.gashi@example.com',     N'+383 49 300106', 1, '2025-05-12'),
    (N'Sara Ferretti',    N'sara.ferretti@example.com',    N'+39 0431 550107', 0, '2025-06-01'), -- Edge case: banore joaktive
    (N'Luan Morina',      N'luan.morina@example.com',      N'+383 44 200108', 1, '2025-07-18'),
    (N'Chiara Lombardi',  N'chiara.lombardi@example.com',  N'+39 0431 550109', 1, '2025-08-22'),
    (N'Valon Hoxha',      N'valon.hoxha@example.com',      N'+383 49 300110', 1, '2025-09-30');

-- Lidhjet Banesa <-> Banore (Many-to-Many)
INSERT INTO dbo.ApartmentResidents (ApartmentId, ResidentId, RoleType, MoveInDate, MoveOutDate)
VALUES
    (1,  1, N'Owner',  '2025-01-15', NULL),
    (2,  2, N'Owner',  '2025-02-20', NULL),
    (3,  3, N'Tenant', '2025-03-05', NULL),
    (4,  4, N'Owner',  '2025-04-01', NULL),
    (6,  5, N'Owner',  '2025-04-10', NULL),
    (7,  6, N'Tenant', '2025-05-15', NULL),
    (8,  7, N'Tenant', '2025-06-05', '2026-02-28'), -- Ish-banore joaktive
    (9,  8, N'Owner',  '2025-07-20', NULL),
    (9,  9, N'Tenant', '2025-09-01', NULL),         -- Dy banore ne te njejten banese
    (10, 10, N'Owner',  '2025-10-01', NULL);

-- Kategorite e tarifave (Lookup - 4 rreshta)
INSERT INTO dbo.FeeCategories (CategoryName, DefaultAmount)
VALUES
    (N'Maintenance', 45.00),
    (N'Elevator',    20.00),
    (N'Cleaning',    25.00),
    (N'Heating',     70.00);

-- Tarifat mujore (10 rreshta, perfshire tarifa te vonuara dhe te papaguara)
INSERT INTO dbo.MonthlyFees (ApartmentId, FeeCategoryId, BillingMonth, DueDate, AmountDue, Status)
VALUES
    (1, 1, '2026-10-01', '2026-10-20', 45.00, N'Paid'),
    (1, 2, '2026-10-01', '2026-10-20', 20.00, N'Paid'),
    (2, 1, '2026-10-01', '2026-10-20', 45.00, N'Partial'),
    (3, 1, '2026-08-01', '2026-08-20', 45.00, N'Unpaid'),  -- Edge case: e vonuar (overdue)
    (3, 3, '2026-09-01', '2026-09-20', 25.00, N'Unpaid'),  -- Edge case: e vonuar (overdue)
    (4, 1, '2026-10-01', '2026-10-20', 45.00, N'Unpaid'),
    (6, 4, '2026-10-01', '2026-10-25', 70.00, N'Paid'),
    (7, 1, '2026-10-01', '2026-10-20', 45.00, N'Unpaid'),
    (9, 1, '2026-10-01', '2026-10-20', 45.00, N'Paid'),
    (10,4, '2026-10-01', '2026-10-25', 70.00, N'Unpaid');

-- Pagesat
INSERT INTO dbo.Payments (MonthlyFeeId, PaidByResidentId, AmountPaid, PaymentDate, PaymentMethod)
VALUES
    (1, 1, 45.00, '2026-10-12', N'Bank Transfer'),
    (2, 1, 20.00, '2026-10-12', N'Bank Transfer'),
    (3, 2, 25.00, '2026-10-15', N'Cash'),
    (7, 5, 70.00, '2026-10-18', N'Card'),
    (9, 8, 45.00, '2026-10-14', N'Bank Transfer');

-- Kerkesat per riparime
INSERT INTO dbo.RepairRequests (ApartmentId, ReportedById, Title, Priority, Status, CreatedAt)
VALUES
    (1,  1,  N'Rrjedhje uji ne lavamanin e kuzhines', N'High',   N'Open',        '2026-11-02'),
    (3,  3,  N'Ndricimi ne korridorin e katit te dyte', N'Medium', N'In Progress', '2026-11-05'),
    (6,  5,  N'Rregullim i termostatit qendror',       N'High',   N'Open',        '2026-11-10'),
    (9,  9,  N'Zevendesim i dorezes se deres hyrese',  N'Low',    N'Resolved',    '2026-10-28'),
    (10, 10, N'Kontroll i izolim te dritares',         N'Medium', N'Open',        '2026-11-15');
GO