#!/usr/bin/env python3
"""The worldExplorer rules that a machine can check.

The hooks in .claude/settings.json run them on every change Claude makes
(see hook.py). A developer can run them too:

    python3 .claude/hooks/rules.py            every file the rules cover
    python3 .claude/hooks/rules.py PATH...    those files

From the command line every finding of a blocking rule is reported. A hook
reports only the findings a change adds, so a finding that is already in a
file never stops an edit of that file.

Each rule decides "deny" (the change is refused and Claude is told why) or
"ask" (the developer is asked to allow it), and its text names the part of
CLAUDE.md it holds to. A rule that is wrong is fixed here, not worked around.
"""

import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

DENY = 'deny'
ASK = 'ask'


# MARK: - Where a rule applies

def paths(*patterns):
    return re.compile('|'.join('^(?:%s)' % pattern for pattern in patterns))


# A feature module: every module under Modules/ except the app's wiring.
FEATURE = r'Modules/(?!AppComposition/)[^/]+'

FEATURE_UI = paths(FEATURE + r'/Sources/UI/.*\.swift$')
FEATURE_VIEWS = paths(FEATURE + r'/Sources/UI/.*View\.swift$')
VIEW_MODELS = paths(FEATURE + r'/Sources/UI/.*ViewModel\.swift$')
VIEW_STATES = paths(FEATURE + r'/Sources/UI/.*ViewState(?:\+[^/]*)?\.swift$')
DOMAIN = paths(FEATURE + r'/Sources/Domain/.*\.swift$')
USE_CASES = paths(FEATURE + r'/Sources/Domain/UseCase/.*\.swift$')
DATA_AND_DI = paths(FEATURE + r'/Sources/(?:Data|DI)/.*\.swift$')
DTOS = paths(FEATURE + r'/Sources/Data/.*DTO\.swift$')
MODULE_SOURCES = paths(r'Modules/[^/]+/Sources/.*\.swift$')
MODULE_SWIFT = paths(r'Modules/[^/]+/(?:Sources|Tests)/.*\.swift$')
TESTS = paths(r'Modules/[^/]+/Tests/.*\.swift$')
# The containers: the app's, each feature's, and the one the tests share.
REGISTRATIONS = paths(r'Modules/[^/]+/Sources/DI/.*\.swift$', r'Modules/[^/]+/Tests/Support/TestDependencies\.swift$')
OUR_SWIFT = paths(r'Modules/[^/]+/(?:Sources|Tests)/.*\.swift$', r'worldExplorer/.*\.swift$')
CATALOGS = paths(r'Modules/[^/]+/Sources/UI/Resources/Localizable\.xcstrings$')
WORDS = paths(r'Modules/[^/]+/(?:Sources|Tests)/.*\.swift$', r'worldExplorer/.*\.swift$',
              r'Modules/[^/]+/Sources/UI/Resources/Localizable\.xcstrings$')
# The directories of the CLAUDE.md check for strings handed to the UI.
SHOWN_TEXT = paths(r'worldExplorer/App/.*\.swift$', r'Modules/AppComposition/Sources/.*\.swift$',
                   FEATURE + r'/Sources/UI/.*\.swift$')
APP_TARGET = paths(r'worldExplorer/.*\.swift$')
PACKAGES = paths(r'Packages/')
STYLEGUIDE = paths(r'Packages/StyleGuide/Sources/.*\.swift$')
STYLEGUIDE_PUBLIC = paths(r'Packages/StyleGuide/Sources/StyleGuide/(?:Components|Modifiers)/.*\.swift$')
FEATURE_MANIFESTS = paths(r'Modules/[^/]+/Package\.swift$')
# Everything that can be committed. docs/ and the tool folders stay out of git.
REPOSITORY = paths(r'(?!(?:docs|graphify-out|\.claude|\.superpowers|\.git)/|\.env$)')


# MARK: - Rules

class Rule(object):
    """One rule: where it applies, what breaks it, and why it holds.

    A rule is either a line pattern (with `unless`, a pattern that clears a
    line) or a `check` over the whole file that yields (line, key[, note]).
    """

    def __init__(self, id, decision, where, why, pattern=None, check=None, unless=None,
                 skip=None, code_only=False, before_previews=False, redact=False):
        self.id = id
        self.decision = decision
        self.where = where
        self.why = why
        self.pattern = re.compile(pattern) if isinstance(pattern, str) else pattern
        self.check = check
        self.unless = re.compile(unless) if isinstance(unless, str) else unless
        self.skip = re.compile(skip) if isinstance(skip, str) else skip
        self.code_only = code_only
        self.before_previews = before_previews
        self.redact = redact

    def covers(self, rel):
        return bool(self.where.search(rel)) and not (self.skip and self.skip.search(rel))

    def hits(self, rel, text, project):
        if self.check is not None:
            for found in self.check(rel, text, project):
                yield Hit(self, rel, *found)
            return
        if self.pattern is None:
            return
        lines = text.split('\n')
        if self.before_previews:
            lines = lines[:preview_start(lines)]
        for number, line in enumerate(lines, 1):
            if self.code_only and is_comment(line):
                continue
            if self.pattern.search(line) and not (self.unless and self.unless.search(line)):
                yield Hit(self, rel, number, line.strip())


class Hit(object):
    """A finding: the rule, the file, the line, and the text that identifies it.

    Two findings are the same when rule and key match, whatever their line,
    so moving a line does not make it new.
    """

    def __init__(self, rule, rel, line, key, note=None):
        self.rule = rule
        self.rel = rel
        self.line = line
        self.key = key
        self.note = note

    def identity(self):
        return (self.rule.id, self.key)

    def shown(self):
        where = '%s:%d' % (self.rel, self.line) if self.line else self.rel
        if self.rule.redact:
            text = '(the value is not shown)'
        else:
            text = self.key if len(self.key) <= 140 else self.key[:137] + '...'
        note = '  <- %s' % self.note if self.note else ''
        return '  %s  %s%s' % (where, text, note)


# MARK: Checks over a whole file

IMPORT = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*import\s+'
                    r'(?:(?:typealias|struct|class|enum|protocol|let|var|func|actor)\s+)?(\w+)')


def check_target_imports(rel, text, project):
    target = project.target_for(rel)
    if target is None:
        return
    for number, line in enumerate(text.split('\n'), 1):
        match = IMPORT.match(line)
        if not match:
            continue
        module = match.group(1)
        if module in project.local_modules() and module != target.name and module not in target.deps:
            yield number, line.strip(), '`%s` is not a dependency of `%s`' % (module, target.name)


# A layer target is <Feature><Layer>; these are the layers it must never reach.
LAYER = re.compile(r'^([A-Z]\w*?)(Domain|Data|UI|DI)$')
NEVER_REACHES = {
    'Domain': ('Data', 'UI', 'DI'),
    'Data': ('UI', 'DI'),
    'UI': ('Data', 'DI'),
}
# The shared packages each layer uses today. Another one is the developer's call.
SHARED_PACKAGES_OF = {
    'Domain': {'DI', 'Logger'},
    'Data': {'Cache', 'Database', 'DI', 'Logger', 'Networking'},
    'UI': {'Coordinator', 'DI', 'Logger', 'MVVM', 'RemoteImage', 'StyleGuide'},
    'DI': {'Cache', 'Database', 'DI', 'Logger', 'Networking'},
}


def layer_of(name):
    match = LAYER.match(name)
    return match.group(2) if match else None


def check_manifest_layers(rel, text, project):
    for target in parse_manifest(text):
        if target.kind != 'target':
            continue
        layer = layer_of(target.name)
        for dep in sorted(target.deps):
            reached = layer_of(dep)
            if layer in NEVER_REACHES and reached in NEVER_REACHES[layer]:
                yield target.line, '%s -> %s' % (target.name, dep)
            elif target.name == 'AppComposition' and reached == 'Data':
                yield target.line, '%s -> %s' % (target.name, dep)


def check_manifest_packages(rel, text, project):
    shared = project.shared_modules()
    for target in parse_manifest(text):
        layer = layer_of(target.name)
        if target.kind != 'target' or layer not in SHARED_PACKAGES_OF:
            continue
        for dep in sorted(target.deps):
            if dep in shared and dep not in SHARED_PACKAGES_OF[layer]:
                yield target.line, '%s -> %s' % (target.name, dep)


INIT = re.compile(r'\binit\s*[?!]?\s*\(')
DEPENDENCY_PARAMETER = re.compile(r':\s*(?:any\s+|some\s+)?(?:\w*(?:UseCase|Repository|Provider|Monitoring)'
                                  r'|Cache|Logger|DIContainer)\b')


def check_init_dependencies(rel, text, project):
    for match in INIT.finditer(text):
        line_start = text.rfind('\n', 0, match.start()) + 1
        if is_comment(text[line_start:match.start() + 1]):
            continue
        end = closing(text, match.end() - 1)
        parameters = text[match.end():end]
        if DEPENDENCY_PARAMETER.search(parameters):
            yield line_of(text, match.start()), ' '.join((text[line_start:end + 1]).split())


VIEW_MODEL_CLASS = re.compile(r'^\s*(?:@\w+\s+|(?:public|internal|private|fileprivate|final|nonisolated)\s+)*'
                              r'class\s+(\w+ViewModel)\b', re.M)


def check_view_model_shape(rel, text, project):
    for match in VIEW_MODEL_CLASS.finditer(text):
        start = text.rfind('\n\n', 0, match.start())
        head = text[max(start, 0):match.end()]
        missing = [part for part in ('@MainActor', '@Observable', 'final') if part not in head]
        if missing:
            yield line_of(text, match.start()), match.group(1), 'missing ' + ', '.join(missing)


STORED_MEMBER = re.compile(r'^    (?:@\w+(?:\([^)]*\))?\s+)*(?:(?:private|fileprivate|internal|public)(?:\(set\))?\s+)*'
                           r'(?:var|let)\s+(\w+)')


def check_observation_ignored(rel, text, project):
    if '@Observable' not in text:
        return
    previous = ''
    for number, line in enumerate(text.split('\n'), 1):
        match = STORED_MEMBER.match(line)
        if (match and match.group(1) != 'state' and not line.rstrip().endswith('{')
                and '@ObservationIgnored' not in line and previous.strip() != '@ObservationIgnored'):
            yield number, line.strip()
        if line.strip():
            previous = line


SCREEN_VIEW = re.compile(r'struct\s+\w+View\s*<\s*\w+\s*:\s*ViewModel\b')
SCROLLING = re.compile(r'(?<![\w.])(?:List|ScrollView)\s*[({]')


def check_one_scroll(rel, text, project):
    if not SCREEN_VIEW.search(text):
        return
    lines = text.split('\n')
    lines = lines[:preview_start(lines)]
    found = [number for number, line in enumerate(lines, 1)
             if not is_comment(line) and SCROLLING.search(line)]
    if len(found) > 1:
        yield found[1], 'a second List or ScrollView in the screen'


DTO_STRUCT = re.compile(r'^([ \t]*)((?:public\s+|internal\s+|private\s+|fileprivate\s+)?)struct\s+(\w+DTO)\b[^{]*\{', re.M)


def check_dtos(rel, text, project):
    for match in DTO_STRUCT.finditer(text):
        indent, access, name = match.group(1), match.group(2), match.group(3)
        if 'public' in access or 'private' in access:
            yield line_of(text, match.start()), match.group(0).strip(), 'a DTO is internal'
        end = closing(text, match.end() - 1)
        body = text[match.end():end]
        if re.search(r'\binit\s*\(\s*from\b', body):
            continue
        field = re.compile('^' + re.escape(indent + '    ') +
                           r'(?:(?:private|fileprivate|internal|public)\s+)?(?:let|var)\s+\w+\s*:\s*([^={]+?)\s*$')
        offset = match.end()
        for line in body.split('\n'):
            found = field.match(line)
            if found and not found.group(1).endswith('?'):
                yield line_of(text, offset), line.strip(), 'every field of a DTO is optional'
            offset += len(line) + 1


SUITE = re.compile(r'^\s*@Suite\b(.*)$', re.M)
REGISTERS = re.compile(r'\.register\w*\s*\(|TestDependencies\.\w+\s*\(')


def check_fresh_container(rel, text, project):
    code = '\n'.join(line for line in text.split('\n') if not is_comment(line))
    if not REGISTERS.search(code):
        return
    for match in SUITE.finditer(text):
        if 'freshContainer' not in match.group(1):
            yield line_of(text, match.start()), match.group(0).strip()


def check_one_suite(rel, text, project):
    suites = list(SUITE.finditer(text))
    if len(suites) > 1:
        yield line_of(text, suites[1].start()), 'a second @Suite in the file'


def check_oslog_next_to_logger(rel, text, project):
    if not re.search(r'^\s*import\s+Logger\b', text, re.M):
        return
    for match in re.finditer(r'^\s*import\s+(?:OSLog|os)\b.*$', text, re.M):
        yield line_of(text, match.start()), match.group(0).strip()


def check_catalog(rel, text, project):
    try:
        entries = json.loads(text).get('strings', {})
    except ValueError:
        yield 1, 'the catalog is not valid JSON'
        return
    for key, entry in entries.items():
        missing = []
        if entry.get('extractionState') != 'manual':
            missing.append('"extractionState" : "manual"')
        if not (entry.get('comment') or '').strip():
            missing.append('a comment for a translator')
        if (entry.get('localizations') or {}).get('en') is None:
            missing.append('an English value')
        if missing:
            position = text.find('"%s"' % key)
            yield line_of(text, max(position, 0)), key, 'needs ' + ', '.join(missing)


def check_secrets(rel, text, project):
    values = project.secrets()
    if not values:
        return
    for number, line in enumerate(text.split('\n'), 1):
        if any(value in line for value in values):
            yield number, line


# MARK: The rules

RULES = [
    # Layout: the layers and the targets.
    Rule('target-import', DENY, paths(r'Modules/.*\.swift$', r'worldExplorer/.*\.swift$', r'Packages/.*\.swift$'),
         'An import that does not resolve in its target means the code is in the wrong target: move the code, '
         'do not add the dependency. A shared package from Packages/ that the layer may use is added to the '
         "target's dependencies in Package.swift by the change that first imports it. (CLAUDE.md, Layout)",
         check=check_target_imports, skip=r'/Package\.swift$'),
    Rule('layer-framework', DENY, DOMAIN,
         'Domain is plain Swift: no SwiftUI, UIKit, SwiftData, Core Data or Network. (CLAUDE.md, Layout)',
         pattern=r'^\s*(?:@\w+\s+)*import\s+(?:SwiftUI|UIKit|SwiftData|CoreData|Network)\b'),
    Rule('layer-framework', DENY, DATA_AND_DI,
         'Data and DI draw nothing: no SwiftUI or UIKit. (CLAUDE.md, Layout)',
         pattern=r'^\s*(?:@\w+\s+)*import\s+(?:SwiftUI|UIKit)\b'),
    Rule('manifest-layers', DENY, FEATURE_MANIFESTS,
         'UI and Data depend on Domain and never on each other; Domain depends on no other layer; only the DI '
         'layer sees Domain and Data together, and AppComposition reaches Data only through it. '
         '(CLAUDE.md, Layout)',
         check=check_manifest_layers),
    Rule('manifest-packages', ASK, FEATURE_MANIFESTS,
         'A layer starts to use a shared package it has not used so far. Domain uses DI and Logger; Data and DI '
         'use Cache, Database, DI, Logger and Networking; UI uses Coordinator, DI, Logger, MVVM, RemoteImage '
         'and StyleGuide.',
         check=check_manifest_packages),

    # Rule 1: every action goes through a use case.
    Rule('ui-repository', DENY, FEATURE_UI,
         'Every action goes through a use case: a view model, a view or the coordinator never names a '
         'repository. (CLAUDE.md rule 1)',
         pattern=r'\w*Repository\b', code_only=True),
    Rule('use-case-one-action', DENY, USE_CASES,
         'One action per use case: its one method is `execute`; anything else in it is private. '
         '(CLAUDE.md rule 1)',
         pattern=r'^\s*(?:(?:public|internal|nonisolated)\s+)*func\s+(?!execute\b)\w+'),

    # Rule 2: a repository injects providers directly.
    Rule('service-store', DENY, MODULE_SOURCES,
         'A repository injects providers directly (any NetworkProvider, any DatabaseProvider, any Cache); '
         'there is no ...Service or ...Store protocol under it. (CLAUDE.md rule 2)',
         pattern=r'\bprotocol\s+\w+(?:Service|Store)\b', code_only=True),
    Rule('network-request', DENY, MODULE_SOURCES,
         'An endpoint is a case of the module\'s API enum (CountriesAPI), the one type that conforms to '
         'NetworkRequest. (CLAUDE.md rule 2)',
         pattern=r'[:,]\s*NetworkRequest\b', skip=r'API\.swift$', code_only=True),
    Rule('repository-actor', DENY, MODULE_SOURCES,
         'A repository is `public actor Standard<Noun>Repository`. (CLAUDE.md, The shape of each type)',
         pattern=r'\b(?:class|struct|enum)\s+Standard\w*Repository\b', code_only=True),

    # Rule 3: dependencies arrive through @Injected.
    Rule('init-dependency', DENY, MODULE_SOURCES,
         'Dependencies arrive through @Injected at every level: an initializer takes values, never a '
         'dependency. (CLAUDE.md rule 3)',
         check=check_init_dependencies),
    Rule('di-registration-key', DENY, MODULE_SWIFT,
         '@Injected finds a dependency by the type spelled at registration: register under the existential, '
         '`(any Foo).self`, never `StandardFoo.self`. (CLAUDE.md, Traps)',
         pattern=r'\.register\s*\(\s*as:\s*(?!\(any\s)(?:Standard\w+|\w*(?:UseCase|Repository|Provider|Monitoring)'
                 r'|Cache|Logger)\.self'),
    Rule('di-registration-override', DENY, REGISTRATIONS,
         'A registration in a container is one line, under the existential, with `override: true`. '
         '(CLAUDE.md, Adding a screen, step 5)',
         pattern=r'\.register\s*\(\s*as:', unless=r'override:\s*true'),

    # Rule 4: a view state holds presentation objects only.
    Rule('view-model-shape', DENY, VIEW_MODELS,
         'A view model is `@MainActor @Observable final class <Screen>ViewModel: ViewModel`. '
         '(CLAUDE.md, The shape of each type)',
         check=check_view_model_shape),
    Rule('view-model-observation', DENY, VIEW_MODELS,
         'Every stored property of a view model except `state` is @ObservationIgnored, written on the same '
         'line as in the files that exist. (CLAUDE.md, The shape of each type; Traps)',
         check=check_observation_ignored),
    Rule('view-model-did-set', DENY, FEATURE_UI,
         'The view model changes the state through one update... function per kind of change, called from '
         'trigger(_:): no didSet that rebuilds it. (CLAUDE.md rule 4)',
         pattern=r'\bdidSet\b', code_only=True),
    Rule('view-model-trigger', DENY, VIEW_MODELS,
         'trigger(_:) is synchronous; async work that may be given up lives in a stored Task. '
         '(CLAUDE.md, The shape of each type)',
         pattern=r'\bfunc\s+trigger\s*\([^)]*\)\s*(?:async|throws|rethrows)\b'),
    Rule('view-state-domain', DENY, VIEW_STATES,
         'A view state holds presentation objects only: no domain model, so no import of the Domain layer. '
         '(CLAUDE.md rule 4)',
         pattern=r'^\s*(?:@\w+\s+)*import\s+\w*Domain\b'),
    Rule('view-state-computed', DENY, VIEW_STATES,
         'A view state holds no computed property (an `id` for Identifiable aside): the view model works it '
         'out and stores the result. (CLAUDE.md rule 4)',
         pattern=r'^\s*(?:(?:public|private|fileprivate|internal)\s+)*var\s+(?!id\b)\w+\s*:[^={]*\{\s*$',
         skip=r'ViewState\+[^/]*\.swift$'),

    # Rule 5: feature views are assembled from StyleGuide.
    Rule('ui-style-tokens', DENY, FEATURE_UI,
         'No Color, Font, spacing or radius number, systemName:, onTapGesture or lineLimit in feature code: '
         'use the Palette, Typography, Spacing, CornerRadius and Icon tokens and the StyleGuide components; '
         'a tap is a Button. (CLAUDE.md rule 5 and its check)',
         pattern=r'\.font\(|\bFont\.|systemName:|systemImage:|\bColor[.(]|(foregroundStyle|tint)\(\.'
                 r'|cornerRadius: *[0-9]|spacing: *[1-9]|(padding|frame)\(([^)]*[ (:,])?[0-9]|\.lineLimit\('
                 r'|minimumScaleFactor|truncationMode|onTapGesture'),
    Rule('ui-raw-view', DENY, FEATURE_UI,
         'Feature views are assembled from StyleGuide: StyleLabel for text, an Icon token\'s `.image` for a '
         'symbol, RemoteImage inside StyleFlag for a picture, StyleStateView for an empty or failed screen, '
         'CornerRadiusShape for a rounded shape. (CLAUDE.md rule 5)',
         pattern=r'(?<![\w.])(?:Text|Label|Image|AsyncImage|ContentUnavailableView|RoundedRectangle'
                 r'|UnevenRoundedRectangle|Circle|Capsule|Ellipse)\s*\(',
         unless=r'\.contentShape\(', code_only=True),
    Rule('ui-missing-component', ASK, FEATURE_UI,
         'StyleGuide has no component for this control. A missing component is a question first: the '
         'developer decides whether one is added to StyleGuide. (CLAUDE.md rule 5)',
         pattern=r'(?<![\w.])(?:Toggle|Picker|Menu|Link|ShareLink|TextField|SecureField|TextEditor|Stepper'
                 r'|Slider|DatePicker|ColorPicker|Gauge|Divider|GroupBox|Form|DisclosureGroup|ControlGroup'
                 r'|Table|LabeledContent)\s*[({]',
         code_only=True),
    Rule('ui-new-component', ASK, FEATURE_UI,
         'A view in feature code that is not a screen is a component. Look in StyleGuide first '
         '(Packages/StyleGuide/Sources/StyleGuide/Components); a missing component is a question first. '
         '(CLAUDE.md rule 5)',
         pattern=r'^\s*(?:(?:public|private|fileprivate|internal)\s+)?struct\s+\w+\s*(?:<[^>]*>)?\s*:[^{]*\bView\b',
         unless=r'\bViewModel\b'),
    Rule('ui-navigation', DENY, FEATURE_UI,
         'A screen never creates a NavigationStack or another screen: its view model asks with a '
         'ViewModelEvent, and the route lives in Sources/UI/Coordinator (route, flow, view factory). '
         '(CLAUDE.md, Adding a screen, step 7)',
         pattern=r'\b(?:NavigationStack|NavigationSplitView|NavigationLink)\b'
                 r'|\.(?:sheet|fullScreenCover|popover|navigationDestination)\s*\(',
         skip=r'/Sources/UI/Coordinator/', code_only=True, before_previews=True),
    Rule('ui-one-scroll', DENY, FEATURE_VIEWS,
         'One List or ScrollView draws every state of a screen; a state with a scroll view of its own makes '
         'the large title jump. (CLAUDE.md, Traps)',
         check=check_one_scroll),

    # Rule 6: every string a person reads or hears is a catalog entry.
    Rule('ui-literal-text', DENY, SHOWN_TEXT,
         'Every string a person reads or hears is a catalog entry, resolved with String(localized: .key) in '
         'the view model or a mapper and handed to the view through the state. If a line that is not '
         'user-facing text trips this, name the constant. (CLAUDE.md rule 6 and its check)',
         pattern=r'\b(Text|Label|Button|Toggle|Section|Picker|Menu|Link|NavigationLink|LabeledContent|ProgressView'
                 r'|TextField|ContentUnavailableView|Image)\( *"|\.(navigationTitle|accessibilityLabel'
                 r'|accessibilityValue|accessibilityHint|alert|confirmationDialog|help|badge)\( *"'
                 r'|\b(title|subtitle|message|prompt|label|value|text|accessibilityLabel|action): *(\.init\( *)?"'
                 r'|\? *"[^"]|String\(localized: *"|LocalizedStringKey|NSLocalizedString'),
    Rule('view-resolves-string', DENY, FEATURE_VIEWS,
         'A view never resolves a string: the view model or a mapper resolves it and it reaches the view '
         'through the state. (CLAUDE.md rule 6)',
         pattern=r'String\(localized:|\bLocalizedStringResource\b|\bString\.LocalizationValue\b',
         code_only=True, before_previews=True),
    Rule('catalog-entry', DENY, CATALOGS,
         'A catalog entry has a hand-named key, "extractionState" : "manual", a comment for a translator and '
         'an English value; the file stays valid JSON. (CLAUDE.md rule 6)',
         check=check_catalog),

    # Rules 9 and 10: errors and logs.
    Rule('error-mapping', DENY, MODULE_SOURCES,
         'Network errors are translated once, in CountriesErrorMapper, where the repository meets the '
         'network; below a view model everything else throws CountriesError or CancellationError. '
         '(CLAUDE.md rule 9)',
         pattern=r'\b(?:URLError|NetworkError)\b', skip=r'ErrorMapper\.swift$', code_only=True),
    Rule('log-level', DENY, MODULE_SOURCES,
         'Logs are debug lines through the injected `any Logger`: logger.log(.debug, ...). (CLAUDE.md rule 10)',
         pattern=r'\blogger\.(?!log\(\s*\.debug\b)\w+\s*\(', code_only=True),
    Rule('log-content', DENY, MODULE_SOURCES,
         'A log line carries counts, sources and a failure\'s reason, never the text of a search, a key, a '
         'code or an event\'s payload. (CLAUDE.md rule 10)',
         pattern=r'\blogger\.\w+\(.*\\\(\s*(?:[\w.]+\.)?(?:searchText|query|text|term|key|apiKey|code|codes'
                 r'|name|payload|event|request|response|url)\s*\)',
         code_only=True),

    # The StyleGuide package (changing it needs the developer's OK as well).
    Rule('styleguide-prefix', DENY, STYLEGUIDE_PUBLIC,
         'Public StyleGuide components, and the enums that belong to them, carry the Style prefix. '
         '(CLAUDE.md rule 5)',
         pattern=r'^\s*public\s+(?:final\s+)?(?:struct|enum|class)\s+(?!Style)\w+'),
    Rule('styleguide-icon-token', DENY, STYLEGUIDE,
         'Icons are tokens: a component takes an `Icon`, never a symbol name; symbol names live only in '
         'Tokens/Icon.swift. (CLAUDE.md rule 5)',
         pattern=r'systemName:|systemImage:|(?i:\b\w*(?:icon|symbol|image)\w*\s*:\s*String\b)',
         skip=r'/Tokens/Icon\.swift$', code_only=True),

    # Tests.
    Rule('test-framework', DENY, TESTS,
         'Tests use Swift Testing. (CLAUDE.md, Tests)',
         pattern=r'^\s*(?:@testable\s+)?import\s+XCTest\b'),
    Rule('test-fresh-container', DENY, TESTS,
         '@Suite(.freshContainer) on every suite that registers anything. (CLAUDE.md, Tests)',
         check=check_fresh_container),
    Rule('test-one-suite', DENY, TESTS,
         'One suite per file. (CLAUDE.md, Tests)',
         check=check_one_suite),
    Rule('test-name', DENY, TESTS,
         "A test's name is a sentence about behavior in the domain's words, not test...(). (CLAUDE.md, Tests)",
         pattern=r'\bfunc\s+test[A-Z0-9_]\w*\s*\('),
    Rule('test-stub-use-case', DENY, TESTS,
         'There are no stub use cases: view-model tests run the real use cases over stub repositories; to '
         'test a failure, script the repository. (CLAUDE.md, Tests)',
         pattern=r'^\s*(?:(?:final|private|fileprivate|public|internal)\s+)*(?:class|struct|actor|enum|extension)'
                 r'\s+\w+[^{]*?:\s*[^{]*\b\w+UseCase\b',
         code_only=True),

    # Code style and traps.
    Rule('final-class', DENY, OUR_SWIFT,
         'Classes are final. (CLAUDE.md, Code style)',
         pattern=r'^\s*(?:@[\w.]+(?:\([^)]*\))?\s+|(?:public|internal|private|fileprivate|open|nonisolated|package)\s+)*'
                 r'class\s+[A-Z]',
         unless=r'\bfinal\b', code_only=True),
    Rule('existential-any', DENY, MODULE_SOURCES,
         'Existentials are spelled `any`. (CLAUDE.md, Code style)',
         pattern=r'(?:(?::|->)\s*|\[\s*)(?!any\b|some\b)(?!(?:Standard|Stub|Scripted|Mock|Fake|Spy|InMemory|Preview)'
                 r'[A-Z])(?:\w*(?:UseCase|Repository|Provider|Monitoring)|Cache)\b(?!\s*[.(])',
         unless=r'^\s*(?:@\w+(?:\([^)]*\))?\s+|(?:public|internal|private|fileprivate|final|open|indirect'
                r'|nonisolated)\s+)*(?:extension|actor|class|struct|enum|protocol)\b|<\s*\w+\s*:|\bwhere\b',
         code_only=True),
    Rule('logger-any', DENY, OUR_SWIFT,
         '`Logger` is spelled `any Logger`; without `any` it collides with os.Logger. (CLAUDE.md, Traps)',
         pattern=r'(?:(?::|->)\s*|\[\s*)Logger\b(?!\s*[.(])|(?<!any )\bLogger\.self',
         code_only=True),
    Rule('oslog-next-to-logger', DENY, OUR_SWIFT,
         '`import OSLog` next to `import Logger` makes `Logger` collide with os.Logger. (CLAUDE.md, Traps)',
         check=check_oslog_next_to_logger),
    Rule('dto-shape', DENY, DTOS,
         'A DTO is an internal `struct <Noun>DTO: Decodable, Sendable` with every field optional; '
         '`toDomain()` normalizes and returns nil for a record that cannot be used. '
         '(CLAUDE.md, The shape of each type)',
         check=check_dtos),
    Rule('todo', DENY, OUR_SWIFT,
         'No TODO: finish it, or say what is left in the hand-over. (CLAUDE.md, Code style)',
         pattern=r'\b(?:TODO|FIXME)\b'),
    Rule('file-header', DENY, OUR_SWIFT,
         'No file header. (CLAUDE.md, Code style)',
         pattern=r'^//\s+(?:[\w+-]+\.swift\s*$|Created by\b|Copyright\b)'),
    Rule('american-spelling', DENY, WORDS,
         'American spelling in identifiers, comments, catalog text and logs (favorite, color, behavior). '
         '(CLAUDE.md, Code style)',
         pattern=r'(?i)colour|favourite|behaviour|honour|neighbour|\bcentre|initialis|normalis|organis'
                 r'|recognis|serialis|licence|catalogue|\bgrey\b|\banalyse\b'),

    # What is handed to reviewers: no key and no personal path.
    Rule('secret-value', DENY, REPOSITORY,
         'The text holds a value from .env. The API key lives only in the git-ignored .env: never copy it into '
         'a source file, a test, a document or a commit message. (CLAUDE.md, How work is done here)',
         check=check_secrets, redact=True),
    Rule('personal-path', DENY, REPOSITORY,
         'The repository is handed to reviewers: no personal absolute path in it. Use a path relative to the '
         'repository root.',
         pattern=r'/Users/[\w.-]+/'),
]

# Rules about the change itself rather than its text.
PACKAGES_CHANGED = Rule(
    'packages-changed', ASK, PACKAGES,
    'Packages/ is used as it is: build on a package\'s existing API even when the feature code comes out less '
    'neat. A change here, a missing StyleGuide component or icon included, needs the developer\'s OK. '
    '(CLAUDE.md, Layout)')
APP_TARGET_FILE = Rule(
    'app-target-file', DENY, APP_TARGET,
    'Nothing is added to the app target: no feature code and no code that needs a test. Wiring goes in '
    'Modules/AppComposition, feature code in its module. (CLAUDE.md, Layout)')
CATALOG_UNUSED = Rule(
    'catalog-unused', DENY, CATALOGS,
    'Every catalog key is used by the code, as `.key`. Remove the entry or use it. (CLAUDE.md, Checks)')
CATALOG_MISSING = Rule(
    'catalog-missing', DENY, OUR_SWIFT,
    'String(localized: .key) names a key the catalog does not have: add the entry. (CLAUDE.md rule 6)')


# MARK: - Checking

def findings(rel, text, project, decisions=(DENY, ASK)):
    """Every finding of the rules in `decisions` in one file's text."""
    found = []
    for rule in RULES:
        if rule.decision in decisions and rule.covers(rel):
            found.extend(rule.hits(rel, text, project))
    return found


def added(before, after):
    """The findings in `after` that `before` did not have."""
    remaining = {}
    for hit in before:
        remaining[hit.identity()] = remaining.get(hit.identity(), 0) + 1
    new = []
    for hit in after:
        if remaining.get(hit.identity(), 0) > 0:
            remaining[hit.identity()] -= 1
        else:
            new.append(hit)
    return new


def check_change(rel, before, after, existed, project, decisions=(DENY, ASK)):
    """The findings that changing a file from `before` to `after` adds."""
    new = added(findings(rel, before, project, decisions), findings(rel, after, project, decisions))
    if ASK in decisions and before != after and PACKAGES.search(rel):
        new.append(Hit(PACKAGES_CHANGED, rel, 0, 'a change under Packages/'))
    if not existed and APP_TARGET.search(rel):
        new.append(Hit(APP_TARGET_FILE, rel, 0, 'a new file in the app target'))
    return new


LOCALIZED_KEY = re.compile(r'String\(localized:\s*\.(\w+)')


def catalog_findings(texts):
    """Catalog keys no code uses, and keys the code uses that no catalog has.

    `texts` maps the repository's files to their text.
    """
    keys = {}
    for rel, text in texts.items():
        if CATALOGS.search(rel):
            try:
                for key in json.loads(text).get('strings', {}):
                    keys[key] = rel
            except ValueError:
                pass
    if not keys:
        return []
    swift = dict((rel, text) for rel, text in texts.items() if OUR_SWIFT.search(rel))
    corpus = '\n'.join(swift.values())
    found = []
    for key in sorted(keys):
        if not re.search(r'\.%s\b' % re.escape(key), corpus):
            found.append(Hit(CATALOG_UNUSED, keys[key], 0, key))
    for rel in sorted(swift):
        for match in LOCALIZED_KEY.finditer(swift[rel]):
            if match.group(1) not in keys:
                found.append(Hit(CATALOG_MISSING, rel, line_of(swift[rel], match.start()), match.group(1)))
    return found


def report(hits, header=''):
    """The findings grouped by rule, each rule's reason given once."""
    groups = {}
    for hit in hits:
        groups.setdefault(hit.rule.id, []).append(hit)
    lines = [header] if header else []
    for group in groups.values():
        lines.append('')
        lines.append('[%s] %s' % (group[0].rule.id, group[0].rule.why))
        for hit in group[:12]:
            lines.append(hit.shown())
        if len(group) > 12:
            lines.append('  ... and %d more' % (len(group) - 12))
    return '\n'.join(lines).strip('\n')


# MARK: - The project

class Target(object):
    def __init__(self, kind, name, deps, path, line):
        self.kind = kind
        self.name = name
        self.deps = deps
        self.path = path
        self.line = line


TARGET_DECLARATION = re.compile(r'\.(target|testTarget|executableTarget|macro|plugin)\s*\(')


def parse_manifest(text):
    """The targets of a Package.swift: name, dependencies and source folder."""
    targets = []
    position = 0
    while True:
        match = TARGET_DECLARATION.search(text, position)
        if not match:
            return targets
        end = closing(text, match.end() - 1)
        body = text[match.end():end]
        position = end + 1
        name = re.search(r'\bname:\s*"([^"]+)"', body)
        if not name:
            continue
        deps = set()
        listed = re.search(r'\bdependencies:\s*\[', body)
        if listed:
            inner = body[listed.end():closing(body, listed.end() - 1)]
            deps.update(re.findall(r'(?:^|,)\s*"([^"]+)"', inner, re.M))
            deps.update(re.findall(r'\.(?:product|target|byName)\s*\(\s*name:\s*"([^"]+)"', inner))
        folder = re.search(r'\bpath:\s*"([^"]+)"', body)
        kind = match.group(1)
        default = ('Tests/' if kind == 'testTarget' else 'Sources/') + name.group(1)
        targets.append(Target(kind, name.group(1), deps, (folder.group(1) if folder else default).rstrip('/'),
                              line_of(text, match.start())))


# The app target is an Xcode target, not a package: it imports the wiring and
# the container it starts.
APP_TARGET_IMPORTS = {'AppComposition', 'DI'}


class Project(object):
    """What the rules need to know about the repository, read when first asked."""

    def __init__(self, root=ROOT):
        self.root = root
        self._packages = None
        self._secrets = None

    def packages(self):
        if self._packages is None:
            self._packages = []
            for parent in ('Modules', 'Packages'):
                folder = os.path.join(self.root, parent)
                for name in sorted(os.listdir(folder)) if os.path.isdir(folder) else []:
                    manifest = read_text(os.path.join(folder, name, 'Package.swift'))
                    if manifest is not None:
                        products = set(re.findall(r'\.library\s*\(\s*name:\s*"([^"]+)"', manifest))
                        self._packages.append((parent + '/' + name, parse_manifest(manifest), products))
        return self._packages

    def local_modules(self):
        modules = set()
        for _, targets, products in self.packages():
            modules.update(target.name for target in targets)
            modules.update(products)
        return modules

    def shared_modules(self):
        modules = set()
        for folder, targets, products in self.packages():
            if folder.startswith('Packages/'):
                modules.update(target.name for target in targets)
                modules.update(products)
        return modules

    def target_for(self, rel):
        if rel.startswith('worldExplorer/'):
            return Target('target', 'worldExplorer', APP_TARGET_IMPORTS, 'worldExplorer', 0)
        for folder, targets, _ in self.packages():
            if rel.startswith(folder + '/'):
                inside = rel[len(folder) + 1:]
                best = None
                for target in targets:
                    if inside.startswith(target.path + '/') and (best is None or len(target.path) > len(best.path)):
                        best = target
                return best
        return None

    def secrets(self):
        """The values in .env long enough to be a key. They are compared, never shown."""
        if self._secrets is None:
            self._secrets = []
            text = read_text(os.path.join(self.root, '.env')) or ''
            for line in text.split('\n'):
                match = re.match(r'^\s*(?:export\s+)?[A-Za-z_]\w*\s*=\s*(.*?)\s*$', line)
                if match and len(match.group(1)) >= 8:
                    self._secrets.append(match.group(1))
        return self._secrets


# MARK: - Helpers

PREVIEW = re.compile(r'^\s*(?:#if\s+DEBUG\b|#Preview\b)')


def preview_start(lines):
    """Where a view's previews begin: everything after is for Xcode's canvas."""
    for index, line in enumerate(lines):
        if PREVIEW.match(line):
            return index
    return len(lines)


def is_comment(line):
    stripped = line.lstrip()
    return stripped.startswith('//') or stripped.startswith('/*') or stripped.startswith('*')


def line_of(text, position):
    return text.count('\n', 0, position) + 1


PAIRS = {'(': ')', '[': ']', '{': '}'}


def closing(text, start):
    """The index of the bracket that closes the one at `start`, past strings and comments."""
    opener, closer = text[start], PAIRS[text[start]]
    depth, index, length = 0, start, len(text)
    while index < length:
        if text.startswith('"""', index):
            end = text.find('"""', index + 3)
            index = length if end < 0 else end + 3
            continue
        character = text[index]
        if character == '"':
            index += 1
            while index < length and text[index] not in '"\n':
                index += 2 if text[index] == '\\' else 1
            index += 1
            continue
        if text.startswith('//', index):
            end = text.find('\n', index)
            index = length if end < 0 else end
            continue
        if character == opener:
            depth += 1
        elif character == closer:
            depth -= 1
            if depth == 0:
                return index
        index += 1
    return length


def read_text(path, limit=1024 * 1024):
    try:
        if os.path.getsize(path) > limit:
            return None
        with open(path, 'rb') as handle:
            return handle.read().decode('utf-8')
    except (OSError, UnicodeDecodeError):
        return None


def relative(path, cwd=None):
    """The path relative to the repository root, or None for a file outside it."""
    if not path:
        return None
    if not os.path.isabs(path):
        path = os.path.join(cwd or os.getcwd(), path)
    real, root = os.path.realpath(path), os.path.realpath(ROOT)
    if not real.startswith(root + os.sep):
        return None
    return os.path.relpath(real, root).replace(os.sep, '/')


def repository_files():
    """The files git would commit or could add, minus docs/ and the tool folders."""
    listed = subprocess.run(['git', 'ls-files', '-co', '--exclude-standard', '-z'],
                            cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    names = listed.stdout.decode('utf-8', 'replace').split('\0')
    return [name for name in names if name and REPOSITORY.search(name)]


def read_files(rels):
    texts = {}
    for rel in rels:
        text = read_text(os.path.join(ROOT, rel))
        if text is not None:
            texts[rel] = text
    return texts


def main(arguments):
    project = Project()
    rels = [relative(argument) for argument in arguments] if arguments else repository_files()
    texts = read_files(rel for rel in rels if rel)
    hits = []
    for rel in sorted(texts):
        hits.extend(findings(rel, texts[rel], project, decisions=(DENY,)))
    if not arguments:
        hits.extend(catalog_findings(texts))
    if hits:
        print(report(hits))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
