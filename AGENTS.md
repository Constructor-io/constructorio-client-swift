# constructorio-client-swift: guide for agents

iOS SDK for the Constructor API, module `ConstructorAutocomplete`. Customers call one class, `ConstructorIO` (`AutocompleteClient/FW/Logic/Worker/ConstructorIO.swift`). It supports iOS 11 and has no third-party dependencies. `UserApplication/` is a demo app.

To add or change a request parameter, a method or an endpoint, start with the `sdk-add-feature` skill (`.claude/skills/sdk-add-feature/SKILL.md`), also when the request is a single sentence. It works from this guide. If you `cd` into its folder to read the files, do it in a subshell, `(cd … && cat …)`: otherwise every later command runs there, and a search of the code finds nothing. Skip the skill for a review, for one step of a change that is already under way, and for a fix that leaves the request as it is.

No workflow builds, tests or lints Swift on a pull request. The commands below are the only check there is, so run them and put their results in the pull request.

## Commands

`<out>` is a folder outside this repository. Take the device name from `xcrun simctl list devices available`.

**All tests except the live ones.** Up to a minute the first time, about 10 seconds after that.

```bash
xcodebuild test -workspace AutocompleteClient.xcworkspace -scheme ConstructorAutocomplete \
  -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath <out>/dd \
  -skip-testing:AutocompleteClientTests/ConstructorIOIntegrationTests \
  -skip-testing:AutocompleteClientTests/ConstructorIOQuizIntegrationTests \
  IPHONEOS_DEPLOYMENT_TARGET=15.0 > <out>/test.log 2>&1
grep -E '(^| )error: |\*\* TEST' <out>/test.log; grep Executed <out>/test.log | tail -1
```

- Read the number in `Executed N tests`. A test class that is misspelled, or whose file is not in the Xcode project, gives `TEST SUCCEEDED` with 0 tests. `with M failures` counts failed assertions: `grep -c '^Test Case .* failed' <out>/test.log` counts the tests.
- One class: replace the two `-skip-testing` lines with `-only-testing:AutocompleteClientTests/<Class>`.
- Xcode 27 refuses the project's iOS 11 target, so the command raises it to 15.0. That hides calls to APIs newer than iOS 11. The type check finds them.

**Type check against iOS 11.** One second. No output means it passed.

```bash
xcrun swiftc -typecheck -enable-batch-mode -j 8 -swift-version 5 -module-name ConstructorAutocomplete -D DEBUG \
  -target arm64-apple-ios11.0-simulator -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
  $(find AutocompleteClient -name '*.swift') 2>&1 | grep -E '(^| )error: '
```

**Lint.** `swiftlint lint --quiet <files you changed> 2>/dev/null`. Add no new warnings. `master` has old ones: list a file's with `git show origin/master:<file> | swiftlint lint --quiet --use-stdin 2>/dev/null`. That form cannot report `file_name`, so this warning on a file that already existed is an old one. Every file, new ones too, has one `file_header` warning, so no output means that SwiftLint did not run. The redirect hides the list of all rules, which two outdated names in `.swiftlint.yml` print on every run.

Do not run in the working tree:

- `pod install` and `pod update`. They rewrite the committed `Pods/`.
- `jazzy` without `--output <out>/docs`. It rewrites `docs/`.

## API families

| Methods of `ConstructorIO` | Family | A passing live test proves that the API accepts a field |
|---|---|---|
| `trackInputFocus`, `trackAutocompleteSelect`, `trackSearchSubmit`, `trackSearchResultClick` (the `GET` events) | `tracking` | No. These endpoints accept unknown parameters |
| Other `track*` | `tracking` | Yes, if the log shows `URL Response 204` for that call. A nil `error` is not enough. It proves only the name, not whether the field belongs in the query or in the body: the API takes `section` in both |
| `autocomplete`, `search`, `browse*` | `read` | Yes, if `error` is nil: these endpoints answer 400 to an unknown parameter |
| `recommendations` | `read` | No. This endpoint accepts unknown parameters |
| `getQuiz*` | `read` | Not established |

All tests except the live ones and `AutocompleteViewControllerTests` are stubbed and prove only what the SDK sends. That class has no stub: it sends real events with the test key on every run, also with the command above.

Take a field's wire name, its limits and whether it goes in the query or the body from the API's own document. For read methods that is the [public reference](https://docs.constructor.com/reference). For tracking methods it is a file in a private repository:

```bash
gh api repos/Constructor-io/autocomplete/contents/behavioral_action_service/openapi_specs/behavioral-actions.json \
  -H 'Accept: application/vnd.github.raw' > <out>/behavioral-actions.json
```

Before you write code for a tracking method, find its endpoint in that file and, on that endpoint, every field you are going to add, also when the task gives the names and the values. The four `GET` events are under `/v1/` there: do not check them against the `v2` events with similar names. If the endpoint or a field is not there, or you cannot read the file, stop and ask. The stubbed tests would pass all the same, and a live test is no substitute: it proves only the name.

One undeclared field or bad value makes a `v2/behavioral_action` endpoint reject the whole event. The fields that every event shares are accepted: `beacon`, and the query parameters, which the SDK repeats in the body.

## Change recipes

| Change | Recipe | Worked example |
|---|---|---|
| Add a parameter to a tracking method | Below | #305 (`threadID` and `source`) |
| Add a tracking method | Below | #305 (`trackAgentButtonClick`), #290 (events that take a request struct) |
| Add a parameter to a read method | Below | #239 (`variationID` on `CIORecommendationsQuery`) |
| Read a new response field | Below | #284 (`totalNumResultsPerSection`) |
| Anything else | None yet: ask | |

`gh pr diff <number>` shows an example. Paths below are relative to `AutocompleteClient/` or `AutocompleteClientTests/`.

### Add a parameter to a tracking method

1. `FW/Logic/Request/CIOTrack<Event>Data.swift`: a property, an `init` parameter that defaults to `nil`, and the wire field, written only when there is a value. Where to write it:
   - `trackProductInsightsAgent*`: in the struct's `eventFields()`, or in `CIOTrackProductInsightsAgentData` when all of these events take it. That protocol sends the `POST` and builds the rest. An `httpBody` or `decorateRequest` in the struct would replace the shared one.
   - Other structs with an `httpMethod`: they are `POST`, so in `httpBody`.
   - Other structs without one: they are `GET`, so always in `decorateRequest`, even when the API's document lists the field under the body. `URLSession` refuses a `GET` with a body, and the event is never sent.
2. `ConstructorIO.swift`: the parameter on the public method, passed on to the struct, with a line in the doc comment and in its usage example. For `trackProductInsightsAgent*` it goes on the public `CIOTrack<Event>Request` struct. `trackPurchase` has two overloads, each with its own `init` in the struct: change both. The two `trackMediaImpression*` methods share one struct.
3. Builder test: the field is there with its value, and absent when the value is missing or empty.
4. Worker test: call the public method and check the captured body, or the URL of a `GET` event. The `init` default is `nil`, so a method that forgets to pass the value on still compiles and passes every other test.
5. `README.md`, section 12: add the parameter if the method's example shows its optional ones.

### Add a tracking method

1. Take the shape of its family. `trackAgent*` methods have plain arguments and an internal `CIOTrack<Event>Data`. `trackProductInsightsAgent*` methods take one public `CIOTrack<Event>Request`, and their data struct conforms to `CIOTrackProductInsightsAgentData`. For an event of neither family, ask.
2. `Constants/Constants.swift`: `struct Track<Event>` with the URL format, beside its siblings.
3. The data struct. For `trackProductInsightsAgent*` it has only its properties, the URL and `eventFields()`, and the protocol does the rest. For `trackAgent*` it is a `POST`:
   - Put `section` in the query, with `requestBuilder.set(autocompleteSection: self.sectionName)` in `decorateRequest`. The older `trackAgent*` structs write it into the body. Leave them, and do not copy that.
   - End with `dict["beacon"] = true` and the merge of `baseParams`. Nothing else adds them.
4. The public method, after its siblings, with the section fallback from Conventions.
5. Register every new file, the test files too.
6. Tests as for a parameter; only optional arguments are absent when empty. Also test: only the required arguments, section from the config, 400, 500, no connectivity, and one live test in `ConstructorIOIntegrationTests`.
7. `README.md`, section 12: an example call with a one-line comment, beside its siblings.

### Register a new Swift file

`AutocompleteClient.xcodeproj/project.pbxproj` lists every file by hand, in four lines. SwiftPM and CocoaPods find files by path, so only the Xcode build misses one.

1. Print the four lines of a sibling: `grep -n <sibling>.swift AutocompleteClient.xcodeproj/project.pbxproj`.
2. Copy them with your file name and two new IDs of 24 uppercase hex digits. The first two sections are sorted by ID. In the other two, put your line beside the sibling's.
3. For a public type, add its name under `custom_categories` in `.jazzy.yaml`. If no `include` pattern there matches its file, add one, or the type is missing from the published docs.
4. Done when `plutil -lint AutocompleteClient.xcodeproj/project.pbxproj` says OK and your new test class runs more than 0 tests.

### Add a parameter to a read method

1. `Constants/Constants.swift`: the wire name, beside its siblings.
2. `FW/Logic/Request/CIO<Kind>Query.swift`: a documented property, an `init` parameter that defaults to `nil`, and a line in `decorateRequest`. If the request builder has no setter for it, add one in `FW/Logic/Request/Builder/RequestBuilder+QueryItems.swift`.
3. `FW/Logic/Request/Builder/CIO<Kind>QueryBuilder.swift`: a property, a documented `set<Name>` method and the argument in `build()`. Quizzes have no query builder: skip this step. `getQuizNextQuestion` and `getQuizResults` share `CIOQuizQuery`, so a new parameter reaches both.
4. Two worker tests: one with the query made by its `init`, one with the query made by `CIO<Kind>QueryBuilder` and `set<Name>`. The `init` default is `nil`, so a `build()` that forgets the value still compiles and passes every other test. `CIOSearchQuery` and the browse queries have no builder test file and need none, because the stub checks the whole URL. For the others, extend the builder test too.

### Read a new response field

1. The type in `FW/Logic/Result/`: a documented property.
2. Read it where its siblings are read: in the type's `init?(json:)`, or in the parser in `FW/API/Parser/` for a field at the top level of the response JSON. Use `as?`, so that a missing or malformed field gives `nil` or an empty collection. A `guard`, as some siblings have, drops the whole object from the results. `CIOResultData` also removes the keys it reads from its public `metadata`. Leave your key in: apps may already read it from there.
3. A parser test with the field present and absent, on a JSON fixture in `Resources/`. A new fixture is registered in the project as well.

## Conventions

- **Names.** `ID` in capitals: `itemID` is sent as `item_id`. The section argument is `sectionName`.
- **Fixed lists of values.** When the API accepts only certain values, the parameter is a public `String` enum, like `CIOProductInsightsAgentFeedbackLabel`, sent as its `rawValue`. A new enum gets its own file, registered as described above, `.jazzy.yaml` included. An enum itself in the body crashes the app, and `try?` does not catch it. Free text stays a `String` with the usual values in the doc comment, like `source` on `trackAgentSubmit`.
- **Missing values.** A new optional field is absent from the request when its value is `nil` or empty: a string, a list or a dictionary. Many older fields and the shared setters of `RequestBuilder` check only for `nil`. Leave them, since a change would alter what existing callers send, and check for an empty value in the event's own struct.
- **Bad values.** The SDK passes them on, an empty required string too. Say in the doc comment what the API accepts. One exception: a list longer than the API allows is cut to the limit, as in `CIOTrackProductInsightsAgentAnswerViewData`, and the doc comment says so. A tracking call never stops the customer's app: no `assert`, `precondition` or `throw`.
- **Compatibility.** Existing calls keep compiling and keep sending the same request. A new parameter goes on the existing method, defaults to `nil` and sits right before `completionHandler`, or last in the `init` of a request struct. One exception is intended and already decided, so it is no reason to stop: a method that gains `sectionName` or `analyticsTags` starts to send the default section or the config's tags on existing calls. Say so in the pull request.
- **Section.** A tracking method resolves `sectionName ?? self.config.defaultItemSectionName ?? Constants.Track.defaultItemSectionName`. Two methods must not get a section while they send a `GET`: the API rejects every `trackSearchSubmit` event that has a `section`, even a valid one, and ignores it on `trackInputFocus`. #291 moves `trackSearchSubmit` to an endpoint that takes it.
- **Analytics tags.** `mergeAnalyticsTags` in `ConstructorIO.swift` merges the call's tags over the config's, as the `trackProductInsightsAgent*` methods show. #285 adds tags to existing methods.
- **Versions in the README.** Where a subsection names the version that supports a method or a parameter, write the next minor version for yours, and say in the pull request that a maintainer should confirm it.
- **Docs.** Every public symbol has a doc comment. The published docs leave out the ones without.
- **File header.** Copy a sibling's.

## Tests

No key or environment variable is needed. Every test outside the live classes passes on `master`.

- **Builder tests**, `FW/Logic/Request/*RequestBuilder*.swift`: URL, method and body of the request, without a network. Some older file names lack `Tests`, so look for an existing file first, and take the class name for `-only-testing` from inside it.
- **Worker tests**, `FW/Logic/Worker/ConstructorIO*Tests.swift`: the public method against a stub. The stub sees only the URL. To check a body, capture the request and read `ohhttpStubs_httpBody`, as `ConstructorIOTrackProductInsightsAgentFocusTests` does.
- **A stub matches only the whole URL**, with the query parameters in alphabetical order. When it does not match, the request goes to the real API and the test fails after 1.5 seconds. So get the builder test to pass before you run the worker test.
- **Failing first.** Swift does not compile a call to an unknown method or argument, and then no test runs. So first add the types, the method and its parameters, with `section` in the URL but without the other wire fields, register the test files, and see the tests fail because the fields are missing. Then write the fields.
- **Live tests**, `ConstructorIOIntegrationTests` and `ConstructorIOQuizIntegrationTests`: the real API with the shared test key in the file. They can time out. Every run sends real events, so run only the ones you added, once.
- **Another host.** To use a local server, set `baseURL` on `ConstructorIOConfig`, `baseQuizURL` for `getQuiz*` and `baseMediaURL` for `trackMediaImpression*`. One that is not set still goes to the real API.

## Generated and off-limits

| Path | Why |
|---|---|
| `docs/` | Generated at release, and published as the documentation site |
| `AutocompleteClient/Info.plist`, `ConstructorAutocomplete.podspec` | Hold the version, which is set at release |
| `Pods/`, `Podfile.lock` | Committed dependencies of the tests and the demo app |
| `AutocompleteClientTests/FW/Logic/Worker/SearchTests.swift` | In no target, so it never runs. The real one is `ConstructorIOSearchTests.swift` |
| `.claude/skills/sdk-add-feature/` | An exact copy of the folder in `constructorio-client-javascript`. Change it there, then delete this folder and copy it again from that repository's freshly fetched `origin/master` |

## Pull requests

- **Branch and title:** `cdx-123-<summary>` and `[CDX-123] <summary>`. A second pull request for the same ticket: `cdx-123-2-<summary>` and `[CDX-123-2]`. The first one's branch is then not an earlier attempt: leave it alone. Without a ticket: `nocdx-<summary>` and `[NOCDX]`.
- **Base:** `master`, squash merge only. Two open pull requests collect stories on branches of their own: #291 (tracking on v2) and #304 (debug mode). A story that belongs to one of them starts from its branch and targets it. Without a sign that it does, use `master` and say so in the pull request. The title becomes the line in the release notes and the commit on `master`. A pull request with a single commit gets that commit's title there instead, so give both the same text.
- **Updating a branch:** merge `master` into it. No rebase and no force-push.
- **Review:** one approval, requested automatically from the mobile admins team when the pull request opens. A push dismisses it, a merge of `master` too, and it is not requested again. So collect fixes into one push, then request the review again. Automated review skips drafts.
- **Public text:** the repository is public. Name no customer, link no chat or internal document, quote no private source.

## Releases

A maintainer releases after the merge: a "Version Bump" commit with the regenerated `docs/`, then a `vX.Y.Z` tag, which is also the SwiftPM release. A feature pull request changes none of that.
