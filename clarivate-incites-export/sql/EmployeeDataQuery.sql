select EMPLID,
       EMPLOYEE_NBR,
       USERNAME,
       LAST_NAME,
       FIRST_NAME,
       EMAIL_ADDR,
       DEPARTMENT_CD,
       DEPARTMENT_DESCR,
       RESPONSIBILITY_CENTER_CD,
       RESPONSIBILITY_CENTER_DESCR,
       FACULTY_TENURE_STATUS,
       JOB_TYPE,
       JOB_FAMILY,
       JOB_CLASS,
       BUILDING_NAME,
       BUILDING_ROOM

from (select emplid,
             employee_nbr,
             username,
             last_name,
             first_name,
             email_addr,
             last_day_worked_dt,
             job_type,
             job_family,
             job_class,
             building_name,
             building_room,
             full_part_time,
             assignment_status,
             department_cd,
             ebs_department_descr                          as department_descr,
             department_subdivision_descr,
             responsibility_center_cd,
             ebs_responsibility_center_descr               as responsibility_center_descr,
             faculty_emeritus_flg,
             faculty_tenure_status,
             rank() OVER (PARTITION BY emplid
                ORDER BY full_dt DESC) ranker
      from (
            -- Active employees: current_flg ensures one row per employee, full_dt set to CURRENT_DATE for ranking
            select emp.emplid,
                   CURRENT_DATE                            as full_dt,
                   emp.employee_nbr,
                   emp.username,
                   emp.last_name,
                   emp.first_name,
                   emp.email_addr,
                   emp.job_type,
                   emp.job_family,
                   emp.job_class,
                   emp.building_name,
                   emp.building_room,
                   emp.full_part_time,
                   emp.assignment_status,
                   dep.department_cd,
                   dep.ebs_department_descr,
                   dep.department_subdivision_descr,
                   dep.responsibility_center_cd,
                   dep.ebs_responsibility_center_descr,
                   emp.faculty_emeritus_flg,
                   emp.faculty_tenure_status,
                   emp.termination_dt                      as last_day_worked_dt

            from PROD_DB.HR.EMPLOYEE emp
                     join PROD_DB.PITT_MD.DEPARTMENT dep on emp.department_cd = dep.department_cd
            where emp.snapshot_type = 'C'
              and dep.is_current = 1
              and emp.job_type in ('Academic', 'Faculty', 'Post Doctoral')

            UNION

            -- Historical snapshot: employees who were active as of 2019-12-31
            select emp.emplid,
                   DATE '2019-12-31'                       as full_dt,
                   emp.employee_nbr,
                   emp.username,
                   emp.last_name,
                   emp.first_name,
                   emp.email_addr,
                   emp.job_type,
                   emp.job_family,
                   emp.job_class,
                   emp.building_name,
                   emp.building_room,
                   emp.full_part_time,
                   emp.assignment_status,
                   dep.department_cd,
                   dep.ebs_department_descr,
                   dep.department_subdivision_descr,
                   dep.responsibility_center_cd,
                   dep.ebs_responsibility_center_descr,
                   emp.faculty_emeritus_flg,
                   emp.faculty_tenure_status,
                   emp.termination_dt                      as last_day_worked_dt

            from PROD_DB.HR.EMPLOYEE emp
                     join PROD_DB.PITT_MD.DEPARTMENT dep on emp.department_cd = dep.department_cd
            where dep.is_current = 1
              and emp.job_type in ('Academic', 'Faculty', 'Post Doctoral')
              and (emp.termination_dt is null or emp.termination_dt >= '2019-12-31')
      ) u
) x
where ranker = 1
  and (
    -- SSoE
    /*
    -- Filtered by Excluded (12) (
        Faculty (Job Type) + Adjunct Assistant (Job Family),
        Faculty (Job Type) + Adjunct Associate (Job Family),
        Faculty (Job Type) + Visiting Research (Job Family),
        Faculty (Job Type) + Adjunct Research (Job Family),
        Faculty (Job Type) + Adjunct Research Assistant (Job Family),
        Faculty (Job Type) + Adjunct (Job Family),
        Faculty (Job Type) + Lecturer (Job Family),
        Faculty (Job Type) + Lecturer (Job Family),
        Faculty (Job Type) + Scholar (Job Family),
        Faculty (Job Type) + Instructor (Job Family),
        Post Doctoral (Job Type),
        Academic (Job Type)
        ), ASSIGNMENT_STATUS (is Terminated between July 2019 and June 2020 or Active), RESPONSIBILITY_CENTER_DESCR (is Swanson School of Engineering)
    */
        (RESPONSIBILITY_CENTER_CD = 23
            and JOB_TYPE = 'Faculty'
            and (assignment_status not in ('Terminated (Paid)', 'Terminated (Unpaid)') or
                 (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE(CONCAT('01 JUL ', EXTRACT(YEAR FROM DATEADD(month, -6, CURRENT_DATE)) - 3), 'DD MON YYYY')))
            and JOB_FAMILY not in
                ('Adjunct Assistant', 'Adjunct Associate', 'Visiting Research', 'Adjunct Research',
                 'Adjunct Research Assistant',
                 'Adjunct', 'Lecturer', 'Scholar', 'Instructor'))
        or
        -- Dental Medicine
        (RESPONSIBILITY_CENTER_CD = 31
            and (assignment_status not in ('Terminated (Paid)', 'Terminated (Unpaid)') or
                 (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE('01 JUL 2008', 'DD MON YYYY'))))
        or
        -- Pharmacy
        /* Excluded (13) (
            Post Doctoral (Job Type),
            Academic (Job Type),
            Faculty (Job Type) + Lecturer (Job Family),
            Faculty (Job Type) + Scholar (Job Family),
            Faculty (Job Type) + Professor (Job Family) + Adjunct Assistant (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Adjunct (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Adjunct Associate (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Research Assistant (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Clinical Assistant (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Clinical Associate (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Distinguished Service (Job Class),
            Faculty (Job Type) + Professor (Job Family) + Research Associate (Job Class),
            Faculty (Job Type) + Instructor (Job Family)),
            ASSIGNMENT_STATUS (is not Terminated before July 2016),
            EMPLOYEE_FULL_PART_TIME_DESCR (is Fulltime-Regular, Fulltime-Temporary, or Parttime-Regular),
            EMERITUS_STATUS (is NO or YES),
            DEPARTMENT_DESCR (is Pharmacy),
            RESPONSIBILITY_CENTER_DESCR (is Dental Medicine, GSPH, Medicine, Nursing, Pharmacy, SHRS, SVC Health Sciences, or UPMC Hillman Cancer Center)
        */
        (RESPONSIBILITY_CENTER_CD = 33
            and JOB_TYPE = 'Faculty'
            and JOB_FAMILY not in ('Lecturer', 'Scholar', 'Instructor')
            and not (JOB_FAMILY = 'Professor' and JOB_CLASS in (
                                                                'Adjunct Assistant', 'Adjunct', 'Adjunct Associate',
                                                                'Research Assistant', 'Clinical Assistant',
                                                                'Clinical Associate', 'Distinguished Service',
                                                                'Research Associate'))
            and (assignment_status not in ('Terminated (Paid)', 'Terminated (Unpaid)') or
                 (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE(CONCAT('01 JUL ', EXTRACT(YEAR FROM DATEADD(month, -6, CURRENT_DATE)) - 6), 'DD MON YYYY')))
            and full_part_time in ('Fulltime-Regular', 'Fulltime-Temporary', 'Parttime-Regular')
            )
        or
        -- SHRS
        /*Excluded (13)
        Faculty (JOB_TYPE) + Lecturer (JOB_FAMILY),
        Faculty (JOB_TYPE) + Instructor (JOB_FAMILY) + Adjunct Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Instructor (JOB_FAMILY) + Adjunct Clinical (JOB_CLASS),
        Faculty (JOB_TYPE) + Instructor (JOB_FAMILY),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Adjunct Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Adjunct (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Research Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Adjunct Clinical Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Adjunct Research Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Adjunct Associate (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Clinical Assistant (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Distinguished (JOB_CLASS),
        Faculty (JOB_TYPE) + Professor (JOB_FAMILY) + Visiting (JOB_CLASS)
        ASSIGNMENT_STATUS is Active, Terminated between July 2016 and June 2019, Terminated between July 2019 and June 2020, or Terminated since July 2020
        EMPLOYEE_FULL_PART_TIME_DESCR is Parttime-Temporary, Parttime-Regular, or Fulltime-Regular
        DEPARTMENT_DESCR is SHRS
        RESPONSIBILITY_CENTER_DESCR is Dental Medicine, GSPH, Medicine, Nursing, Pharmacy, SHRS, SVC Health Sciences, or UPMC Hillman Cancer Center"

        */
        (RESPONSIBILITY_CENTER_CD = 39
            and not (JOB_TYPE = 'Faculty' and JOB_FAMILY in ('Lecturer', 'Instructor'))
            and not (JOB_TYPE = 'Faculty' and JOB_FAMILY = 'Professor' and JOB_CLASS in (
                                                                                         'Adjunct Assistant', 'Adjunct',
                                                                                         'Research Assistant',
                                                                                         'Adjunct Clinical Assistant',
                                                                                         'Adjunct Research Assistant',
                                                                                         'Adjunct Associate',
                                                                                         'Clinical Assistant',
                                                                                         'Distinguished', 'Visiting'))
            and (assignment_status not in ('Terminated (Paid)', 'Terminated (Unpaid)') or
                 (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE(CONCAT('01 JUL ', EXTRACT(YEAR FROM DATEADD(month, -6, CURRENT_DATE)) - 6), 'DD MON YYYY')))
            and full_part_time in ('Parttime-Temporary', 'Parttime-Regular', 'Fulltime-Regular')
            )
        or
        -- Katz
        (RESPONSIBILITY_CENTER_CD = 21
            and assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment')
            and full_part_time in ('Fulltime-Regular', 'Fulltime-Temporary')
            )
        or
        -- Medicine
        (RESPONSIBILITY_CENTER_CD = 35
            and JOB_TYPE = 'Faculty'
            and not (JOB_FAMILY = 'Scholar')
            and not (JOB_FAMILY = 'Professor' and JOB_CLASS in
                ('Visiting', 'Visiting Associate', 'Visiting Assistant',
                'Visiting Research Assistant', 'Visiting Research Associate'))
            and not (JOB_FAMILY = 'Instructor' and JOB_CLASS in
                ('Visiting', 'Visiting Research'))
            and full_part_time in ('Fulltime-Regular', 'Parttime-Regular')
            and (assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment') or
                 (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE(CONCAT('01 JUL ', EXTRACT(YEAR FROM DATEADD(month, -6, CURRENT_DATE)) - 3), 'DD MON YYYY')))
            )
        or
        -- SCI
        (RESPONSIBILITY_CENTER_CD = 94
            and JOB_TYPE = 'Faculty'
            and full_part_time = 'Fulltime-Regular'
            and assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment')
            )
        or
        -- Social Work
        (RESPONSIBILITY_CENTER_CD = 26
            and assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment')
            and (FACULTY_EMERITUS_FLG is null or FACULTY_EMERITUS_FLG = 'NO')
            and full_part_time = 'Fulltime-Regular'
            and FACULTY_TENURE_STATUS in ('Tenure Stream', 'Tenured')
            )
        or
        -- Nursing
        (RESPONSIBILITY_CENTER_CD = 32
            and JOB_TYPE = 'Faculty'
            and JOB_FAMILY not in (
                                   'Lecturer', 'Scholar', 'Adjunct Assistant', 'Adjunct', 'Adjunct Associate',
                                   'Research Assistant',
                                   'Clinical Assistant', 'Clinical Associate', 'Distinguished Service',
                                   'Research Associate', 'Instructor')
            and full_part_time not in ('Parttime-Temporary', 'Volunteer')
            and (assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment') or
                (assignment_status in ('Terminated (Paid)', 'Terminated (Unpaid)') and last_day_worked_dt >= TO_DATE(CONCAT('01 JUL ', EXTRACT(YEAR FROM DATEADD(month, -6, CURRENT_DATE)) - 5), 'DD MON YYYY')))
            )
        or
        -- GSPH
        (RESPONSIBILITY_CENTER_CD = 34
            and assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment'))
        or
        /* No response, default criteria:
        Chancellor
        Kenneth P. Dietrich School of Arts & Sciences
        Education
        Law
        GSPIA
        SVC Health Sciences
        UCIS
        LRDC
        UCSUR
        SVC Research
        SVC and Provost
        UPMC Hillman Cancer Center
        */
        (RESPONSIBILITY_CENTER_CD in ('01', '03', '06', '10', '22', '24', '25', '30', '51', '55', '78', '81')
            and JOB_TYPE = 'Faculty'
            and assignment_status not in ('Inactive Assignment', 'Terminated (Paid)', 'Terminated (Unpaid)', 'Volunteer (Unpaid)', 'Pitt Inactive Assignment')
            and full_part_time = 'Fulltime-Regular'
            )
    )
