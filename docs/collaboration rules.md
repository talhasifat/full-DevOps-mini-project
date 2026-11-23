1. At the end of the day, a PR will be merged to the main branch. Do not squash while merging.
2. PR is reviewed by another teammate.
3. Dont forget to update Redmine: status, time spent, evidence and Git references up to date.
4. Cloning first time? From you local git client add the client repo as 'upstream' remote. Dont push to it. `git remote add  upstream https://github.com/badhan-saha-bd/opsflow-order-management` followed by `git fetch upstream` followed by `git branch -a` to check. We will not push to this 'upstream' remote.
5. We will use ticket number from Redmine when creating PR, branch and commit(table below). Similarly, paste PR and commit links into the Redmine ticket.
6. Note that branch names will be short-lived, merged within the day.
   | Type | Pattern | Example |
   | --- | --- | --- |
   | **Branch** | `feature/RM-<ticket>-<name>` | `feature/RM-1234-trivy-gate` |
   | **Commit** | `refs #<ticket> <summary>` | `refs #1234 Add Trivy stage` |
   | **Pull request title** | `RM-<ticket> <title>` | `RM-1234 Trivy image scanning` |


7. Example Commit message: `refs #12 Add backend container image`
