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
    

