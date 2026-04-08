# Morning Brief Skill

Generate a comprehensive morning briefing by pulling data from connected integrations.

## Trigger

User invokes `/morning-brief` or asks for a "morning brief" or "daily summary".

## Data Sources

Pull information from these connected tools:

### 1. Email (Microsoft 365 / Outlook)
- Fetch emails from the last 24 hours
- Highlight:
  - Alert notifications (Azure, Datadog, etc.)
  - Support case updates
  - PR/code review notifications
  - Jira updates

### 2. Jira (Atlassian)
- Fetch user's active/in-progress tickets
- Show: Key, Summary, Status, Priority
- Focus on tickets assigned to the user

### 3. Azure Alerts (if available)
- Check for resolved vs active alerts
- Highlight any critical/Sev1-2 alerts

### 4. Calendar (Microsoft 365)
- Today's meetings (optional, if requested)

## Output Format

```
## Good Morning, {Name}!

### Recent Emails (Last 24 Hours)
| Time | Subject | From |
|------|---------|------|
| ... | ... | ... |

### Your Active Jira Tickets
| Key | Summary | Status | Priority |
|-----|---------|--------|----------|
| ... | ... | ... | ... |

### Key Highlights
1. [Notable item 1]
2. [Notable item 2]
3. [Notable item 3]

### Today's Focus Suggestion
[AI-generated suggestion based on tickets and alerts]
```

## Instructions

1. Query Microsoft 365 for recent emails (last 24 hours)
2. Query Atlassian Jira for user's active tickets
3. Identify patterns:
   - Resolved alerts (good news)
   - Active support cases
   - Completed PRs/code reviews
4. Generate a focus suggestion based on current workload
5. Format output as a clean, scannable brief

## Example Invocation

User: `/morning-brief`
or
User: "Give me my morning brief"
or
User: "What's my daily summary?"
