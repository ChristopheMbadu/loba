# Resume unfinished games and clarify matching

Local changes, 2026-11-21. No store build or deployment.

## Cause and behavior

Completed scores and learner progress were saved, but lesson sessions and puzzle boards existed only in view memory. Reopening regenerated the exercises/grid. iOS also rebuilt the lesson on every appearance.

Lessons/practice now save the exercise queue, current question, grading status, retries, streak within the session, selected/typed/tile answers, matched pairs, and shuffled meaning order. Word hunt saves the exact grid, entries, found words, and hints. Open the same activity on the same device to resume. This does not automatically reopen the activity at app launch or sync unfinished activities between devices.

Drafts are scoped by learner email (or guest), learning language, and activity. They are cleared on completion, sign-out/account deletion, and progress reset. Completed/corrupt drafts are rejected. Completed XP/progress continue using the existing account sync.

Matching now labels both columns, gives a word-then-meaning instruction, shows selection/check/error symbols and the pair count, and keeps the chosen word after an incorrect meaning. All pairs must be matched before Continue. Removed delayed matching callbacks that could clear a newer selection or submit after leaving. Pronunciation stops when advancing or closing a lesson.

## Verification

- Swift checkpoint tests passed: persisted serialization, retries and graded-answer state, unfinished answers, partial matching order, exact puzzle/hints, invalid/completed data, account/language/activity keys.
- All iOS app Swift sources passed type-checking against the simulator SDK. Apple's compiler helpers ran within the existing execution sandbox with the compiler's nested subprocess sandbox disabled. No installation or simulator run.
- All Android Kotlin/Compose app sources compiled using cached dependencies.
- Android JUnit: 11 tests passed, including four new checkpoint tests and the existing core suite.
- Both working trees passed whitespace checks.

## Device checks still required

1. Match two pairs, save and leave, then reopen the same lesson. Check pairs and meaning order remain unchanged.
2. Force-close the app after a typed answer or word-bank selection; reopen the same activity and check it resumes.
3. Leave after a wrong answer; resume the feedback screen with the same heart count and retry queue. Continue and finish; check the reward is awarded once.
4. Find two puzzle words and use a hint; close/relaunch. Confirm the same letters, found words, and hint/star cost.
5. Switch learning language, sign out, or reset progress and check drafts remain isolated or cleared as appropriate.
6. Review matching with French/English, long text, VoiceOver/TalkBack, large text, and a small phone.
