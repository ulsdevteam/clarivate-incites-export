using System.Collections.Generic;
using System.Linq;

namespace clarivate_incites_export;

class JobKeys
{
    private List<string> JobStrings { get; set; }

    public static JobKeys Build(IEnumerable<EmployeeData> employeeData)
    {
        var set = new HashSet<string>();
        foreach (var e in employeeData)
        {
            set.Add(e.JOB_TYPE + e.JOB_FAMILY + e.JOB_CLASS);
        }
        var keys = new JobKeys {JobStrings = [.. set] };
        return keys;
    }

    public string GetKey(EmployeeData e) => 
        JobStrings.IndexOf(e.JOB_TYPE + e.JOB_FAMILY + e.JOB_CLASS)
            .ToString()
            .PadLeft(JobStrings.Count.ToString().Length, '0');
}