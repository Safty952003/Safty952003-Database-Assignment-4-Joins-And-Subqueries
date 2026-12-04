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

   