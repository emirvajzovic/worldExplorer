#!/usr/bin/env python3
"""Claude Code hooks that hold Claude to the worldExplorer rules.

.claude/settings.json runs this with one of these events; the hook's input
arrives as JSON on stdin.

  pre-edit    Edit, Write: refuses a change that adds a finding of a blocking
              rule (rules.py), and asks the developer about one that needs
              their OK, such as a change under Packages/.
  pre-bash    Bash: refuses staging, committing, pushing and branch commands,
              and reading .env; asks before a build or a test run.
  pre-read    Read, Grep: refuses reading .env.
  turn-start  UserPromptSubmit: notes the files as they are when a turn begins.
  turn-stop   Stop: checks every file the turn changed, edits made through the
              shell included, and sends Claude back to fix what it added.

A hook that fails lets the change through and shows the error to the developer.
"""

import fnmatch
import json
import os
import re
import sys
import tempfile
import time

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import rules  # noqa: E402

REFUSED = ('The worldExplorer rules refused this change (.claude/hooks/rules.py, from CLAUDE.md). Change the '
           'code so that it follows the rule; do not reword it to slip past the check. If a rule is wrong for '
           'this case, stop and ask the developer.')
NEEDS_OK = "The worldExplorer rules ask for the developer's OK:"
TURN_BROKE_RULES = ('Files changed during this turn break the worldExplorer rules (.claude/hooks/rules.py). '
                    'Fix them before you hand over. If a rule is wrong for this case, say so to the developer '
                    'instead of working around it.')


# MARK: - Edit and Write

def pre_edit(payload):
    tool_input = payload.get('tool_input') or {}
    rel = rules.relative(tool_input.get('file_path'), payload.get('cwd'))
    if rel is None:
        return None
    path = os.path.join(rules.ROOT, rel)
    existed = os.path.isfile(path)
    before = rules.read_text(path) if existed else ''
    if before is None:
        return None
    after = apply_edit(payload.get('tool_name'), tool_input, before)
    if after is None:
        return None
    hits = rules.check_change(rel, before, after, existed, rules.Project())
    refused = [hit for hit in hits if hit.rule.decision == rules.DENY]
    if refused:
        return permission('deny', rules.report(refused, REFUSED))
    asked = [hit for hit in hits if hit.rule.decision == rules.ASK]
    if asked:
        return permission('ask', rules.report(asked, NEEDS_OK))
    return None


def apply_edit(tool, tool_input, text):
    """The file as it will be after the tool runs, or None when that is unclear."""
    if tool == 'Write':
        return tool_input.get('content', '')
    if tool == 'Edit':
        edits = [tool_input]
    elif tool == 'MultiEdit':
        edits = tool_input.get('edits') or []
    else:
        return None
    for edit in edits:
        old, new = edit.get('old_string', ''), edit.get('new_string', '')
        if old == '' and text == '':
            text = new
        elif old and old in text:
            text = text.replace(old, new) if edit.get('replace_all') else text.replace(old, new, 1)
        else:
            return None
    return text


# MARK: - Bash, Read and Grep

GIT = (r'(?:^|[;&|(`\n]|\$\()\s*(?:\w+=\S*\s+)*(?:command\s+|sudo\s+|xargs\s+(?:-\S+\s+)*)?'
       r'git\s+(?:(?:-C|-c)\s+\S+\s+|--\S+\s+)*')
GIT_WRITE = re.compile(
    GIT + r'(?:add|commit|push|pull|reset|checkout|switch|merge|rebase|cherry-pick|revert|rm|mv|restore|am'
          r'|clean|update-index|update-ref|filter-branch|stash(?!\s+(?:list|show)\b)|worktree(?!\s+list\b)'
          r'|(?:branch|tag)\s+(?!(?:-a|-r|-l|-v|-vv|--list|--all|--remotes|--show-current|--contains|--merged'
          r'|--no-merged|--points-at|--sort=\S+|--format=\S+)(?:[\s;&|)]|$))\S)', re.M)
BUILD = re.compile(
    r'(?:^|[;&|(\n])\s*(?:\w+=\S*\s+)*(?:xcodebuild\b(?![^;&|\n]*\s-(?:list|showsdks|showBuildSettings'
    r'|showdestinations|version|help)\b)|swift\s+(?:build|test|run)\b)', re.M)
ENV_FILE = re.compile(r'(?:^|[\s\'"=<>/(:])\.env(?=$|[\s\'";&|)>])')
# Commands that look at .env without showing what is in it.
NAMES_ONLY = {'ls', 'test', '[', '[[', 'stat', 'file'}
GIT_NAMES_ONLY = {'check-ignore', 'status', 'ls-files'}

NEVER_COMMIT = ('You never stage, commit, push or touch a branch: the developer reviews and commits each unit. '
                'In the hand-over, name the paths to stage one by one and suggest a plain imperative commit '
                'message. (CLAUDE.md, How work is done here)')
BUILD_IS_THEIRS = ('A build or a test run takes minutes and is the developer\'s call: run one only when they '
                   'asked for it. (CLAUDE.md, How work is done here)')
NEVER_READ_ENV = ('The API key lives in the git-ignored .env and is never printed: do not read the file. '
                  'If something depends on it, ask the developer. (CLAUDE.md, How work is done here)')
NEVER_SEND_SECRET = ('The command holds a value from .env. Never put the API key into a command, a file or a '
                     'message. (CLAUDE.md, How work is done here)')


def pre_bash(payload):
    command = (payload.get('tool_input') or {}).get('command') or ''
    if GIT_WRITE.search(command):
        return permission('deny', NEVER_COMMIT)
    if reads_env(command):
        return permission('deny', NEVER_READ_ENV)
    if any(value in command for value in rules.Project().secrets()):
        return permission('deny', NEVER_SEND_SECRET)
    if BUILD.search(command):
        return permission('ask', BUILD_IS_THEIRS)
    return None


def reads_env(command):
    for segment in re.split(r'[;&|\n]+', command):
        if not ENV_FILE.search(segment):
            continue
        words = segment.replace('(', ' ').split()
        while words and re.match(r'^\w+=', words[0]):
            words.pop(0)
        if words and words[0] in ('sudo', 'command', 'builtin', 'exec', 'time', 'xargs'):
            words.pop(0)
        if not words:
            continue
        program = os.path.basename(words[0])
        if program in NAMES_ONLY:
            continue
        if program == 'git' and len(words) > 1 and words[1] in GIT_NAMES_ONLY:
            continue
        return True
    return False


def pre_read(payload):
    tool_input = payload.get('tool_input') or {}
    for key in ('file_path', 'path'):
        if os.path.basename((tool_input.get(key) or '').rstrip('/')) == '.env':
            return permission('deny', NEVER_READ_ENV)
    glob = os.path.basename(tool_input.get('glob') or '')
    if glob and fnmatch.fnmatchcase('.env', glob):
        return permission('deny', NEVER_READ_ENV)
    return None


# MARK: - The turn

def turn_start(payload):
    """Notes every file as it is now, for turn-stop to compare against."""
    folder = state_folder()
    forget_old_turns(folder)
    snapshot = rules.read_files(rules.repository_files())
    with open(state_path(payload), 'w') as handle:
        json.dump(snapshot, handle)
    return None


def turn_stop(payload):
    try:
        with open(state_path(payload)) as handle:
            snapshot = json.load(handle)
    except (OSError, ValueError):
        return None
    now = rules.read_files(rules.repository_files())
    changed = [rel for rel in sorted(now) if snapshot.get(rel) != now[rel]]
    if not changed:
        return None
    project = rules.Project()
    hits = []
    for rel in changed:
        hits.extend(rules.check_change(rel, snapshot.get(rel, ''), now[rel], rel in snapshot, project,
                                       decisions=(rules.DENY,)))
    if any(rel.endswith('.swift') or rel.endswith('.xcstrings') for rel in changed):
        hits.extend(rules.added(rules.catalog_findings(snapshot), rules.catalog_findings(now)))
    if not hits:
        return None
    if payload.get('stop_hook_active'):
        # Claude has already been sent back once this turn: tell the developer instead of looping.
        return {'systemMessage': 'worldExplorer rules: this turn left findings behind.\n' + rules.report(hits)}
    return {'decision': 'block', 'reason': rules.report(hits, TURN_BROKE_RULES)}


def state_folder():
    folder = os.path.join(tempfile.gettempdir(), 'worldexplorer-rules')
    if not os.path.isdir(folder):
        os.makedirs(folder)
    return folder


def state_path(payload):
    session = re.sub(r'[^\w.-]', '_', payload.get('session_id') or 'session')
    return os.path.join(state_folder(), session + '.json')


def forget_old_turns(folder, days=3):
    limit = time.time() - days * 86400
    for name in os.listdir(folder):
        path = os.path.join(folder, name)
        try:
            if os.path.getmtime(path) < limit:
                os.remove(path)
        except OSError:
            pass


# MARK: - Output

def permission(decision, reason):
    return {'hookSpecificOutput': {'hookEventName': 'PreToolUse', 'permissionDecision': decision,
                                   'permissionDecisionReason': reason}}


HANDLERS = {
    'pre-edit': pre_edit,
    'pre-bash': pre_bash,
    'pre-read': pre_read,
    'turn-start': turn_start,
    'turn-stop': turn_stop,
}


def main():
    event = sys.argv[1] if len(sys.argv) > 1 else ''
    if event not in HANDLERS:
        sys.stderr.write('hook.py: unknown event %r\n' % event)
        return 1
    try:
        result = HANDLERS[event](json.load(sys.stdin))
    except Exception as error:  # a broken hook must not block work; the developer sees why
        sys.stderr.write('worldExplorer rules hook (%s) failed: %s: %s\n' % (event, type(error).__name__, error))
        return 1
    if result:
        sys.stdout.write(json.dumps(result))
    return 0


if __name__ == '__main__':
    sys.exit(main())
