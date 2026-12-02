# =============================================================================
# Claude Asana Task Runner
# Finds Asana tasks with a trigger comment, lets Claude Code (headless) do the
# work on a new feature branch, pushes it for human review and moves the task
# to "Testing".
# =============================================================================

# --- Force UTF-8 everywhere --------------------------------------------------
# Claude Code prints UTF-8. Without this, PowerShell decodes its output with the
# console's legacy code page and characters like "—" or "ä" break.
# Must be set BEFORE any native command is started.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
$OutputEncoding           = [System.Text.Encoding]::UTF8

# --- Load .env file ----------------------------------------------------------
$envFile = Join-Path $PSScriptRoot ".env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match "^\s*([^#][^=]*)\s*=\s*(.*)\s*$") {
            [System.Environment]::SetEnvironmentVariable($matches[1].Trim(), $matches[2].Trim())
        }
    }
}

$ASANA_TOKEN          = [System.Environment]::GetEnvironmentVariable("ASANA_TOKEN")
$ASANA_PROJECT_ID     = [System.Environment]::GetEnvironmentVariable("ASANA_PROJECT_ID")
$ASANA_USER_ID        = [System.Environment]::GetEnvironmentVariable("ASANA_USER_ID")
$ASANA_USER_TASK_LIST = [System.Environment]::GetEnvironmentVariable("ASANA_USER_TASK_LIST")
$CLAUDE_PATH          = [System.Environment]::GetEnvironmentVariable("CLAUDE_PATH")

# --- Settings ----------------------------------------------------------------
$TRIGGER_KEYWORD = "@claude-do-this"
# Asana sections are found by name: they must contain $SECTION_PREFIX and one
# of the names below (e.g. "Sprint 12 – To Do").
$SECTION_PREFIX  = "Sprint"
$SECTION_TODO    = "To Do"
$SECTION_DOING   = "In Progress"
$SECTION_TESTING = "Testing"
# Claude may only use git, read, edit and search.
$ALLOWED_TOOLS   = "Bash(git*),Edit,Write,Read,Glob,Grep"

# --- Log file ----------------------------------------------------------------
$logFile = Join-Path $PSScriptRoot "claude-asana-task-runner.log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "[yyyy-MM-dd HH:mm]"
    $line = "$timestamp $Message"
    Write-Host $line
    [System.IO.File]::AppendAllText($logFile, $line + [Environment]::NewLine, [System.Text.UTF8Encoding]::new($false))
}

# --- Validate settings -------------------------------------------------------
foreach ($name in "ASANA_TOKEN", "ASANA_PROJECT_ID", "ASANA_USER_ID", "ASANA_USER_TASK_LIST", "CLAUDE_PATH") {
    $value = [System.Environment]::GetEnvironmentVariable($name)
    if (-not $value -or $value -like "YOUR_*") {
        Write-Log "ERROR: $name is not set in .env file"
        exit 1
    }
}

# --- Resolve CLAUDE_PATH -----------------------------------------------------
# CLAUDE_PATH can be a direct path to claude.exe, or the VS Code extensions
# folder. In the second case the newest installed Claude Code build is used,
# so the runner keeps working after automatic extension updates.
if (-not $CLAUDE_PATH.ToLower().EndsWith("claude.exe")) {
    $newest = Get-ChildItem $CLAUDE_PATH -Filter "anthropic.claude-code-*" -Directory -ErrorAction SilentlyContinue |
        ForEach-Object {
            $v = if ($_.Name -match "claude-code-(\d+\.\d+\.\d+)") { [version]$matches[1] } else { [version]"0.0.0" }
            [PSCustomObject]@{ Path = Join-Path $_.FullName "resources\native-binary\claude.exe"; Version = $v }
        } |
        Where-Object { Test-Path $_.Path } |
        Sort-Object Version -Descending |
        Select-Object -First 1
    if (-not $newest) {
        Write-Log "ERROR: No claude.exe found in the extensions folder: $CLAUDE_PATH"
        exit 1
    }
    $CLAUDE_PATH = $newest.Path
    Write-Log "Using Claude Code v$($newest.Version)"
}
if (-not (Test-Path $CLAUDE_PATH)) {
    Write-Log "ERROR: Claude Code not found at: $CLAUDE_PATH"
    exit 1
}

# --- Asana API ---------------------------------------------------------------
$ASANA_API = "https://app.asana.com/api/1.0"
$headers = @{
    Authorization  = "Bearer $ASANA_TOKEN"
    "Content-Type" = "application/json"
}

# --- Parse trigger comment ---------------------------------------------------
# Expected comment:
#   @claude-do-this
#   project: <project name>
#   repos: <repos to work in, e.g. frontend, mobile>
#   prompt: <what to change>
# Returns the parsed values, or $null if the comment is not a valid trigger.
function Parse-Comment {
    param([string]$Text)

    if ($Text -notmatch [regex]::Escape($TRIGGER_KEYWORD)) { return $null }

    $project = if ($Text -match "project:\s*(.+)")   { $matches[1].Trim() } else { $null }
    $repos   = if ($Text -match "repos:\s*(.+)")     { $matches[1].Trim() } else { $null }
    $prompt  = if ($Text -match "prompt:\s*([\s\S]+)") { $matches[1].Trim() } else { $null }

    if (-not $project -or -not $repos -or -not $prompt) { return $null }

    return @{ project = $project; repos = $repos; prompt = $prompt }
}

# --- Find the sprint sections ------------------------------------------------
function Get-SprintSections {
    $url = "$ASANA_API/projects/$ASANA_PROJECT_ID/sections?opt_fields=gid,name"
    try {
        $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Get
    } catch {
        Write-Log "ERROR: Failed to load sections: $_"
        return $null
    }

    $result = @{}
    foreach ($pair in @(@("todo", $SECTION_TODO), @("doing", $SECTION_DOING), @("testing", $SECTION_TESTING))) {
        $section = $response.data |
            Where-Object { $_.name -match $SECTION_PREFIX -and $_.name -match $pair[1] } |
            Select-Object -First 1
        if (-not $section) {
            Write-Log "ERROR: Could not find the '$SECTION_PREFIX ... $($pair[1])' section"
            return $null
        }
        Write-Log "  Section found: $($section.name)"
        $result[$pair[0]] = $section.gid
    }
    return $result
}

# --- Move task to the Testing section ----------------------------------------
function Move-TaskToTesting {
    param([string]$TaskGid, [string]$TestingSectionGid)

    $url  = "$ASANA_API/sections/$TestingSectionGid/addTask"
    $body = @{ data = @{ task = $TaskGid } } | ConvertTo-Json -Compress

    try {
        Invoke-RestMethod -Uri $url -Headers $headers -Method Post -Body $body | Out-Null
        Write-Log "  Task moved to Testing"
    } catch {
        Write-Log "WARNING: Could not move task to Testing: $_"
    }
}

# --- Find tasks with a trigger comment ---------------------------------------
# Only MY open tasks in "To Do" / "In Progress", and only MY comments count.
# If there are several trigger comments, the last one wins.
function Get-TriggerTasks {
    param([string]$TodoGid, [string]$DoingGid)

    Write-Log "Searching for tasks with '$TRIGGER_KEYWORD'..."

    $url = "$ASANA_API/user_task_lists/$ASANA_USER_TASK_LIST/tasks?opt_fields=gid,name,completed,memberships.section.gid"
    try {
        $response = Invoke-RestMethod -Uri $url -Headers $headers -Method Get
    } catch {
        Write-Log "ERROR: Failed to connect to the Asana API: $_"
        return @()
    }

    $found = @()
    foreach ($task in $response.data) {
        if ($task.completed) { continue }

        $inSection = $task.memberships | Where-Object { $_.section.gid -eq $TodoGid -or $_.section.gid -eq $DoingGid }
        if (-not $inSection) { continue }

        $storiesUrl = "$ASANA_API/tasks/$($task.gid)/stories?opt_fields=type,text,created_by.gid"
        try {
            $stories = Invoke-RestMethod -Uri $storiesUrl -Headers $headers -Method Get
        } catch {
            Write-Log "WARNING: Could not load comments for task $($task.gid)"
            continue
        }

        $lastParsed = $null
        foreach ($story in $stories.data) {
            if ($story.type -eq "comment" -and $story.created_by.gid -eq $ASANA_USER_ID) {
                $parsed = Parse-Comment -Text $story.text
                if ($parsed) { $lastParsed = $parsed }   # last one wins
            }
        }

        if ($lastParsed) {
            $found += @{
                task_gid  = $task.gid
                task_name = $task.name
                project   = $lastParsed.project
                repos     = $lastParsed.repos
                prompt    = $lastParsed.prompt
            }
        }
    }
    return ,$found
}

# --- Run Claude Code (headless) ----------------------------------------------
function Run-Claude {
    param([hashtable]$Task)

    $fullPrompt = "You are running in automated mode. Do not ask questions interactively.`n`n" +
                  "Asana task: '$($Task.task_name)'`n" +
                  "Project: $($Task.project)`n" +
                  "Repos: $($Task.repos)`n`n" +
                  "Instructions:`n" +
                  "1. Read the 'agent-scope' skill to learn your boundaries and obey them for the whole run.`n" +
                  "2. Run /auto-start`n" +
                  "3. Make the following changes, staying strictly within the agent-scope boundaries and only in the listed repos: $($Task.prompt)`n" +
                  "4. Run /auto-end to commit and push all changes."

    Write-Log "Running Claude for task $($Task.task_gid)"
    Write-Log "  Project: $($Task.project) | Repos: $($Task.repos)"

    try {
        # The prompt goes through a UTF-8 file, so special characters survive.
        $promptFile = Join-Path $PSScriptRoot "prompt_temp.txt"
        [System.IO.File]::WriteAllText($promptFile, $fullPrompt, [System.Text.UTF8Encoding]::new($false))
        $result = Get-Content $promptFile -Encoding UTF8 -Raw |
            & $CLAUDE_PATH --print --dangerously-skip-permissions --allowedTools $ALLOWED_TOOLS 2>&1
        $exitCode = $LASTEXITCODE
        Remove-Item $promptFile -ErrorAction SilentlyContinue

        $resultText = $result -join "`n"
        $failed = $resultText -match "AUTOMATION_FAILED"

        if ($exitCode -eq 0 -and -not $failed) {
            Write-Log "SUCCESS: task $($Task.task_gid)"
            Write-Log "  Claude output: $resultText"
            return $true
        }
        Write-Log "FAILED: task $($Task.task_gid)"
        Write-Log "  $resultText"
        return $false
    } catch {
        Write-Log "ERROR: Claude Code could not be started: $_"
        return $false
    }
}

# --- Main --------------------------------------------------------------------
Write-Log "============================================================"
Write-Log "Starting Claude Asana Task Runner"

# Only one run at a time.
$lockFile = Join-Path $PSScriptRoot "running.lock"
if (Test-Path $lockFile) {
    Write-Log "ERROR: Another run is already in progress. Exiting."
    exit 1
}
New-Item $lockFile | Out-Null

try {
    $sections = Get-SprintSections
    if (-not $sections) {
        Write-Log "ERROR: Could not load the sprint sections. Exiting."
        exit 1
    }

    $tasks = Get-TriggerTasks -TodoGid $sections.todo -DoingGid $sections.doing
    if (-not $tasks -or $tasks.Count -eq 0) {
        Write-Log "No tasks found with the trigger keyword."
        exit 0
    }
    Write-Log "Found tasks: $($tasks.Count)"

    $successCount = 0
    foreach ($task in $tasks) {
        if (Run-Claude -Task $task) { $successCount++ }
        # Moved in both cases: a person checks every task in Testing — the
        # finished branch, or Claude's explanation why it stopped.
        Move-TaskToTesting -TaskGid $task.task_gid -TestingSectionGid $sections.testing
    }

    Write-Log "Completed: $successCount/$($tasks.Count)"
} finally {
    Remove-Item $lockFile -ErrorAction SilentlyContinue
    Write-Log "============================================================"
}
