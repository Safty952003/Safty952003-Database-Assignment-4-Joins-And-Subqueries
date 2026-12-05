-- Task 01
SELECT
    c.Code AS CourseCode,
    UPPER(c.Title) AS CourseTitle,
    d.Name AS DepartmentName,
    c.CreditHours,
    c.Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON c.DepartmentId = d.Id
WHERE c.IsActive = 1
ORDER BY
    c.Price DESC,
    c.Code ASC;

       -- Task 02
SELECT
    d.Code AS DepartmentCode,
    d.Name AS DepartmentName,
    c.Code AS CourseCode,
    COALESCE(c.Title, 'No Courses Available') AS CourseName
FROM academic.Departments AS d
LEFT JOIN academic.Courses AS c
    ON c.DepartmentId = d.Id
    Where d.IsDeleted !=1 
ORDER BY
    d.Name ASC,
    c.Code ASC,
    c.Title ASC;
    

    -- Task 03
SELECT
    sp.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, ' ', u.LastName) AS FullName,
    u.Email AS Email,
    COALESCE(u.PhoneNumber, 'Not Provided') AS Phone,
    CAST(sp.AdmissionDate AS DATE) AS Admitted,
    DATEDIFF(DAY, CAST(sp.AdmissionDate AS DATE), CAST(SYSUTCDATETIME() AS DATE)) AS DaysSinceAdmission,
    sp.CurrentGpa AS GPA
FROM [identity].StudentProfiles AS sp
INNER JOIN [identity].Users AS u
    ON sp.UserId = u.Id

    Where u.IsDeleted = 0
ORDER BY
    CAST(sp.AdmissionDate AS DATE) DESC,
    sp.StudentNumber ASC;

    -- Task 04
SELECT
    c.Code AS Code,
    c.Title AS Course,
    c.CreditHours AS CreditHours,
    c.Price AS Price
FROM academic.Courses AS c
WHERE c.IsActive = 1
  AND NOT EXISTS (
      SELECT 1
      FROM content.CourseModules AS cm
      WHERE cm.CourseId = c.Id
  )
ORDER BY
    c.CreditHours DESC,
    c.Title ASC;

    -- Task 05
SELECT
    sp.StudentNumber AS StudentNo,
    i.InvoiceNumber AS Invoice,
    i.TotalAmount AS Total,
    i.PaidAmount AS Paid,
    (i.TotalAmount - i.PaidAmount) AS Remaining,
    FORMAT(i.DueAtUtc, 'yyyy-MM-dd HH:mm') AS DueUtc,
    DATEDIFF(DAY, CAST(SYSUTCDATETIME() AS DATE), CAST(i.DueAtUtc AS DATE)) AS DaysUntilDue
FROM finance.Invoices AS i
INNER JOIN [identity].StudentProfiles AS sp
    ON i.StudentId = sp.Id
WHERE i.Status IN (3, 6)
  AND i.TotalAmount > i.PaidAmount
ORDER BY
    (i.TotalAmount - i.PaidAmount) DESC,
    i.InvoiceNumber ASC;


    -- Task 06
SELECT
    i.InvoiceNumber AS Invoice,
    i.TotalAmount AS InvoiceTotal,
    COALESCE(p.Amount, 0.00) AS Payment,
    FORMAT(p.PaidAtUtc, 'yyyy-MM-dd HH:mm') AS PaidAtUtc,
    CASE
        WHEN p.Id IS NULL THEN 'No Qualifying Payment'
        ELSE 'Payment Recorded'
    END AS Status
FROM finance.Invoices AS i
LEFT JOIN finance.Payments AS p
    ON p.InvoiceId = i.Id
   AND p.Amount >= 500
ORDER BY
    i.InvoiceNumber ASC,
    p.PaidAtUtc ASC;

    -- Task 07
SELECT
    c.Title AS Course,
    CONCAT(c.Code, '-', s.SectionCode) AS Section,
    t.Name AS Term,
    s.Capacity AS Seats,
    DATEDIFF(DAY, t.StartDate, t.EndDate) AS TermLengthDays
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON s.CourseId = c.Id
INNER JOIN delivery.AcademicTerms AS t
    ON s.TermId = t.Id
WHERE c.IsActive = 1
ORDER BY
    t.StartDate DESC,
    CONCAT(c.Code, '-', s.SectionCode) ASC;

    -- Task 08
    SELECT 
    s.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, ' ', u.LastName) AS FullName,
    c.SectionCode AS Section,
    FORMAT(e.EnrolledAtUtc, 'yyyy-MM-dd HH:mm') AS EnrolledAtUtc,
    e.FinalScore AS FinalScore,
     COALESCE(e.FinalGrade,'Pending') AS Grade
    FROM delivery.Enrollments AS e
    INNER JOIN delivery.Sections AS c
    ON e.SectionId = c.Id
    INNER JOIN [identity].StudentProfiles AS s
    ON e.StudentId = s.Id
    INNER JOIN [identity].Users AS u
    ON s.UserId = u.Id

    ORDER BY 
    s.StudentNumber ASC,
    e.FinalScore DESC


    -- Task 09
SELECT
    c.Title AS Course,
    m.Title AS Module,
    l.Title AS Lesson,
    COALESCE(l.EstimatedMinutes, 0) AS Minutes,
    CASE
        WHEN m.Id IS NULL THEN 'Module Missing'
        WHEN l.Id IS NULL THEN 'Lesson Missing'
        WHEN l.IsPublished = 0 THEN 'Draft'
        ELSE 'Ready'
    END AS Status
FROM academic.Courses AS c
LEFT JOIN content.CourseModules AS m
    ON m.CourseId = c.Id
LEFT JOIN content.Lessons AS l
    ON l.ModuleId = m.Id
ORDER BY
    c.Title ASC,
    m.SortOrder ASC,
    l.SortOrder ASC;

    -- Task 10
SELECT
    ip.EmployeeNumber AS EmployeeNo,
    CONCAT(u.FirstName, ' ', u.LastName) AS Instructor,
    ip.AcademicTitle AS Title,
    c.Title AS Course,
    s.SectionCode AS Section,
    DATEDIFF(MONTH, ip.HireDate, CAST(SYSUTCDATETIME() AS DATE)) AS MonthsOfService,
    CASE
        WHEN si.IsPrimary = 1 THEN 'Lead Instructor'
        WHEN si.IsPrimary = 0 THEN 'Supporting Instructor'
    END AS Responsibility
FROM [identity].InstructorProfiles AS ip
INNER JOIN [identity].Users AS u
    ON ip.UserId = u.Id
LEFT JOIN delivery.SectionInstructors AS si
    ON si.InstructorId = ip.Id
LEFT JOIN delivery.Sections AS s
    ON si.SectionId = s.Id
LEFT JOIN academic.Courses AS c
    ON s.CourseId = c.Id
ORDER BY
    ip.HireDate ASC,
    CONCAT(u.FirstName, ' ', u.LastName) ASC;

    -- Task 11
SELECT
    sp.StudentNumber AS StudentNo,
    CONCAT(u.FirstName, ' ', u.LastName) AS Name,
    c.Code AS Code,
    c.Title AS Course,
    s.SectionCode AS Section,
    c.PassingScore AS PassMark,
    e.FinalScore AS Score,
    e.FinalScore - c.PassingScore AS Difference,
    CASE
        WHEN e.FinalScore IS NULL THEN 'Pending'
        WHEN e.FinalScore >= c.PassingScore THEN 'Passed'
        ELSE 'Failed'
    END AS Result
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON e.SectionId = s.Id
INNER JOIN academic.Courses AS c
    ON s.CourseId = c.Id
INNER JOIN [identity].StudentProfiles AS sp
    ON e.StudentId = sp.Id
INNER JOIN [identity].Users AS u
    ON sp.UserId = u.Id
ORDER BY
    c.Title ASC,
    e.FinalScore DESC;

   -- Task 12
SELECT
    c.Title AS Course,
    s.SectionCode AS Section,
    s.Capacity AS Capacity,
    COUNT(e.Id) AS [Seats Taken],
    s.Capacity - COUNT(e.Id) AS [Seats Left],
    CAST(
        COUNT(e.Id) * 100.0 / NULLIF(s.Capacity, 0)
        AS DECIMAL(10, 2)
    ) AS [Occupancy %]
FROM delivery.Sections AS s
INNER JOIN academic.Courses AS c
    ON s.CourseId = c.Id
LEFT JOIN delivery.Enrollments AS e
    ON e.SectionId = s.Id
    AND e.EnrollmentStatusId IN (2, 4)
WHERE c.IsActive = 1
GROUP BY
    s.Id,
    c.Title,
    s.SectionCode,
    s.Capacity
HAVING COUNT(e.Id) >= 20
ORDER BY
    [Occupancy %] DESC,
    Section ASC;



  -- Task 13
SELECT
    c.Code AS Code,
    c.Title AS Course,
    COUNT(e.FinalScore) AS Graded,
    CAST(MAX(e.FinalScore) AS DECIMAL(5, 2)) AS Highest,
    CAST(MIN(e.FinalScore) AS DECIMAL(5, 2)) AS Lowest,
    CAST(AVG(CAST(e.FinalScore AS DECIMAL(10, 4))) AS DECIMAL(5, 2)) AS Average,
    SUM(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 ELSE 0 END) AS Passed,
    SUM(CASE WHEN e.FinalScore < c.PassingScore THEN 1 ELSE 0 END) AS Failed
FROM academic.Courses AS c
INNER JOIN delivery.Sections AS s
    ON s.CourseId = c.Id
INNER JOIN delivery.Enrollments AS e
    ON e.SectionId = s.Id
WHERE c.IsActive = 1
  AND e.FinalScore IS NOT NULL
GROUP BY
    c.Id,
    c.Code,
    c.Title
HAVING COUNT(e.FinalScore) >= 10
   AND AVG(CAST(e.FinalScore AS DECIMAL(10, 4))) >= 85
ORDER BY
    Average DESC,
    c.Code ASC;

    -- Task 14
SELECT
    YEAR(e.EnrolledAtUtc) AS [Year],
    MONTH(e.EnrolledAtUtc) AS [Month #],
    DATENAME(MONTH, e.EnrolledAtUtc) AS [Month],
    COUNT(*) AS Enrollments,
    COUNT(DISTINCT e.StudentId) AS Students,
    COUNT(DISTINCT s.CourseId) AS Courses
FROM delivery.Enrollments AS e
INNER JOIN delivery.Sections AS s
    ON e.SectionId = s.Id
WHERE e.EnrolledAtUtc >= DATETIMEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1, 0, 0, 0, 0)
  AND e.EnrolledAtUtc <  DATETIMEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1, 0, 0, 0, 0)
GROUP BY
    YEAR(e.EnrolledAtUtc),
    MONTH(e.EnrolledAtUtc),
    DATENAME(MONTH, e.EnrolledAtUtc)
HAVING COUNT(*) >= 20
ORDER BY
    [Year] ASC,
    [Month #] ASC;

    -- Task 15
SELECT
    Code,
    Title,
    Price
FROM academic.Courses
WHERE IsActive = 1
  AND Price > (
      SELECT AVG(CAST(Price AS DECIMAL(18, 4)))
      FROM academic.Courses
      WHERE IsActive = 1
  )
ORDER BY
    Price DESC,
    Code ASC;

    -- Task 16
SELECT
    Code,
    Title AS Course,
    CreditHours AS [Credit Hours],
    Price
FROM academic.Courses
WHERE IsActive = 1
  AND CreditHours >= (
      SELECT MIN(CreditHours)
      FROM (
          SELECT DISTINCT TOP (2)
              CreditHours
          FROM academic.Courses
          WHERE IsActive = 1
          ORDER BY
              CreditHours DESC
      ) AS TopCreditLevels
  )
ORDER BY
    [Credit Hours] DESC,
    Price DESC,
    Code ASC;


    -- Task 17
SELECT
    Code,
    Title AS Course,
    CreditHours AS [Credit Hours],
    Price
FROM academic.Courses
WHERE IsActive = 1
  AND Price = (
      SELECT MAX(Price)
      FROM academic.Courses
      WHERE IsActive = 1
        AND Price < (
            SELECT MAX(Price)
            FROM academic.Courses
            WHERE IsActive = 1
        )
  )
ORDER BY
    [Credit Hours] DESC,
    Course ASC,
    Code ASC;


    -- Task 18
SELECT
    d.Name AS Department,
    c.Code,
    c.Title,
    c.Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON c.DepartmentId = d.Id
WHERE c.IsActive = 1
  AND c.Price = (
      SELECT MAX(c2.Price)
      FROM academic.Courses AS c2
      WHERE c2.DepartmentId = c.DepartmentId
        AND c2.IsActive = 1
  )
ORDER BY
    Department ASC,
    c.Title ASC,
    c.Code ASC;

    -- Task 19
SELECT
    d.Name AS Department,
    COUNT(*) AS [Graded Courses],
    CAST(AVG(ca.CourseAvg) AS DECIMAL(5, 2)) AS [Department Average]
FROM (
    SELECT
        c.Id AS CourseId,
        c.DepartmentId,
        AVG(CAST(e.FinalScore AS DECIMAL(10, 4))) AS CourseAvg
    FROM academic.Courses AS c
    INNER JOIN delivery.Sections AS s
        ON s.CourseId = c.Id
    INNER JOIN delivery.Enrollments AS e
        ON e.SectionId = s.Id
    WHERE e.FinalScore IS NOT NULL
    GROUP BY
        c.Id,
        c.DepartmentId
) AS ca
INNER JOIN academic.Departments AS d
    ON ca.DepartmentId = d.Id
GROUP BY
    d.Id,
    d.Name
ORDER BY
    [Department Average] DESC,
    Department ASC;

    -- Task 20

    SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT DISTINCT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

SELECT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (SELECT 1 FROM delivery.Enrollments AS e WHERE e.StudentId = s.Id)
ORDER BY s.StudentNumber, s.Id;




