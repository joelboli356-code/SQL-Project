show tables;
select * from students;
select * from programs;
select * from courses;
select * from course_offerings;
select * from departments;
select * from enrollments;
select * from faculty;
select * from fee_payments;

-- Q1)Find the Top 10 students by CGPA(completed courses only)
SELECT
    s.student_id,
    s.full_name,
    ROUND(SUM(e.grade_points * c.credits) / SUM(c.credits), 2) AS CGPA
FROM students s
JOIN enrollments e
    ON s.student_id = e.student_id
JOIN course_offerings co
    ON e.offering_id = co.offering_id
JOIN courses c
    ON co.course_id = c.course_id
WHERE e.status = 'Completed'
GROUP BY s.student_id, s.full_name
ORDER BY CGPA DESC
LIMIT 10;

-- Q2)Compare average marks and pass rate by department.
SELECT
    d.department_name,
    ROUND(AVG(e.marks), 2) AS average_marks,
    ROUND(
        SUM(CASE WHEN e.grade <> 'F' THEN 1 ELSE 0 END) * 100.0
        / COUNT(e.grade),
        2
    ) AS pass_percentage
FROM departments d
JOIN courses c
    ON d.department_id = c.department_id
JOIN course_offerings co
    ON c.course_id = co.course_id
JOIN enrollments e
    ON co.offering_id = e.offering_id
WHERE e.status = 'Completed'
GROUP BY d.department_id, d.department_name
ORDER BY average_marks DESC;

/*
3. Find the 10 courses with the highest percentage of F grades among courses with at least 50 completed enrollments.
Use of Weighted Aggregation, HAVING
*/
select c.course_id, c.course_code, c.course_name, count(*) as completed, 
round(sum(e.grade = 'F') / count(*) * 100,1) as F_per
from courses c join course_offerings co 
on co.course_id = c.course_id
join enrollments e on e.offering_id = co.offering_id
where e.status = 'completed'
group by c.course_id, c.course_code, c.course_name
having count(*) >= 50
order by F_per desc
limit 10;

/*
4. Show each faculty member's number of offerings and total enrolled students, highest first.
Use of JOIN, Aggregation
*/
select * from enrollments;

select f.faculty_id, f.full_name, 
count(distinct co.offering_id) as offerings , count(e.enrollment_id) as enrolled_stds
from faculty f 
join course_offerings co on co.faculty_id = f.faculty_id
join enrollments e on e.offering_id = co.offering_id
where e.status != 'dropped'
group by f.faculty_id, f.full_name
order by enrolled_stds desc, offerings desc;

-- Q5  |  Count Active, Graduated and Dropped students for each program
SELECT * FROM STUDENTS;
SELECT * FROM PROGRAMS;

SELECT
    P.PROGRAM_ID,
    P.PROGRAM_NAME,
    COUNT(CASE WHEN STATUS = 'ACTIVE' THEN 1 END) AS Active_students,
    COUNT(CASE WHEN STATUS = 'GRADUATED' THEN 1 END) AS GRADUATED_students,
    COUNT(CASE WHEN STATUS = 'DROPPED' THEN 1 END) AS DROPPED_students
FROM PROGRAMS P
JOIN STUDENTS S
    ON P.PROGRAM_ID = S.PROGRAM_ID
GROUP BY P.PROGRAM_ID
ORDER BY P.PROGRAM_ID ASC;


-- Q.6. Find students with a perfect fee record.
SELECT * FROM FEE_PAYMENTS;

SELECT *
FROM FEE_PAYMENTS F
WHERE NOT EXISTS (
    SELECT 1
    FROM FEE_PAYMENTS FP
    WHERE F.STUDENT_ID = FP.STUDENT_ID
      AND FP.STATUS IN ('PENDING', 'PARTIAL')
);
 
 -- Q.7. Summarize fee collection per term: amount due, collected, outstanding, and collection %. 

SELECT Academic_Year, Semester,
    SUM(amount_due) AS Total_due_amount,
    SUM(CASE WHEN status IN ('paid', 'partial') THEN amount_paid ELSE 0 END) AS Total_amount_paid,
    SUM(CASE WHEN status IN ('pending', 'partial') THEN amount_due - amount_paid ELSE 0 END) AS Total_Outstanding,
    CONCAT(ROUND(
            SUM(CASE WHEN status IN ('paid', 'partial') THEN amount_paid ELSE 0 END) /
            SUM(amount_due) * 100,2),'%') AS collection_pct
FROM fee_payments
GROUP BY Academic_Year, Semester;

-- Question 8
-- Find the most popular electives taken by students from other departments. 

select * from students;
desc students;

select * from enrollments;
desc enrollments;


select c.course_code, c.course_name, cd.department_name offering_department,
count(e.enrollment_id) elective_enrollments
from enrollments e
join course_offerings co on e.offering_id = co.offering_id
join courses c on co.course_id = c.course_id
join departments cd on c.department_id = cd.department_id
join students s on e.student_id = s.student_id
join programs p on s.program_id = p.program_id
where p.department_id <> c.department_id
group by c.course_id, c.course_code, c.course_name, cd.department_name
order by elective_enrollments desc
limit 10;

-- Question 9
-- Identify faculty who did not teach any offering in 2025-26. 

select * from faculty;

select f.faculty_id, f.full_name, f.designation, d.department_name
from faculty f
join departments d on f.department_id = d.department_id
left join course_offerings co on f.faculty_id = co.faculty_id 
and co.academic_year = '2025-26'
where co.offering_id is null
order by f.faculty_id;

-- Question 10
-- Check whether attendance affects results: average marks by attendance band.

select * from enrollments;

select 
case
when attendance_pct >= 90 then '90% and above'
when attendance_pct >= 75 then '75% - 89%'
when attendance_pct >= 60 then '60% - 74%'
	else 'Below 60%'
    end as attendance_band,
    count(*) as completed_enrollments,
    round(avg(marks), 2) as avg_marks,
    round(sum(case when grade <> 'F' then 1 else 0 end) * 100.0 / count(*), 2) as pass_rate_pct
from enrollments
where status = 'Completed' and attendance_pct is not null
group by attendance_band
order by avg_marks desc;

-- -------BONUS QUESTIONS----------

-- Q1)Use a window function (RANK) to find the top student in each program by CGPA.
WITH student_cgpa AS (
    SELECT
        s.student_id,
        s.full_name,
        s.program_id,
        ROUND(SUM(e.grade_points * c.credits) / SUM(c.credits), 2) AS CGPA
    FROM students s
    JOIN enrollments e
        ON s.student_id = e.student_id
    JOIN course_offerings co
        ON e.offering_id = co.offering_id
    JOIN courses c
        ON co.course_id = c.course_id
    WHERE e.status = 'Completed'
    GROUP BY s.student_id, s.full_name, s.program_id
)

SELECT
    student_id,
    full_name,
    program_id,
    CGPA,
    RANK() OVER (
        PARTITION BY program_id
        ORDER BY CGPA DESC
    ) AS student_rank
FROM student_cgpa;


-- Q2)Find students whose CGPA is above their program's average CGPA.
WITH student_cgpa AS (
    SELECT
        s.student_id,
        s.full_name,
        s.program_id,
        SUM(e.grade_points * c.credits) / SUM(c.credits) AS CGPA
    FROM students s
    JOIN enrollments e
        ON s.student_id = e.student_id
    JOIN course_offerings co
        ON e.offering_id = co.offering_id
    JOIN courses c
        ON co.course_id = c.course_id
    WHERE e.status = 'Completed'
    GROUP BY s.student_id, s.full_name, s.program_id
),
program_avg AS (
    SELECT
        program_id,
        AVG(CGPA) AS avg_cgpa
    FROM student_cgpa
    GROUP BY program_id
)
SELECT
    sc.student_id,
    sc.full_name,
    p.program_name,
    ROUND(sc.CGPA, 2) AS CGPA,
    ROUND(pa.avg_cgpa, 2) AS program_avg_cgpa
FROM student_cgpa sc
JOIN program_avg pa
    ON sc.program_id = pa.program_id
JOIN programs p
    ON sc.program_id = p.program_id
WHERE sc.CGPA > pa.avg_cgpa
ORDER BY p.program_name, sc.CGPA DESC;

/*
3. Calculate each term's average CGPA to see whether results are improving over time.
*/
select co.academic_year, co.semester, avg(e.grade_points) as avg_gpa
from enrollments e join course_offerings co on co.offering_id = e.offering_id
where e.status = 'completed'
group by co.academic_year, co.semester
order by co.academic_year, co.semester;

/*
4. Find offerings that are more than 90% full compared to max_capacity.
*/
select co.offering_id, co.max_capacity, count(e.enrollment_id) as enrolled
from course_offerings co natural join enrollments e
where e.status != 'dropped'
group by co.offering_id, co.max_capacity
having count(e.enrollment_id) > 0.9 * co.max_capacity;



